extends SceneTree
## El sapo: recibe golpes de todos lados, se fija con la cámara y no traba a la araña. Y su terrario:
## nadie se escapa y la telaraña engancha en las paredes, los salientes, la rama y el torii.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_sapo.gd

var fallas := 0
var golpes := 0
var arana: Arana


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	arana = e.get_node("Arana")
	arana.controlada = false
	var sapo: Sapo = e.get_node("Sapo")
	sapo.ataca = false  # las ondas se prueban en jefes/sapo/pruebas/probar_ataques_sapo.gd
	var cam: CamaraArana = e.get_node("CamaraArana")
	sapo.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)

	# caminando de frente hasta que el cuerpo la frena, y pegándole, desde ocho lados
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0)
		arana.colocar(sapo.global_position + Vector3(d.x, 0, d.y) * 12.5)
		arana.direccion = -d
		await _esperar(2.0)
		arana.direccion = Vector2.ZERO
		_ver("no se le mete adentro ni se le trepa", not arana.pegada and arana.global_position.y < 0.2, arana.global_position)
		golpes = 0
		arana.katana.atacar()
		await _esperar(1.0)
		_ver("el corte le pega desde %d°" % (i * 45), golpes == 1, golpes)
	_ver("pierde vida", sapo.vida.actual < sapo.vida.maxima, sapo.vida.actual)

	# cae encima: resbala hasta el piso
	var resbala := true
	for x: float in [-4.5, -2.2, 0.0, 2.2, 4.5]:
		for z: float in [-4.5, -2.2, 0.0, 2.2, 4.5]:
			arana.colocar(sapo.global_position + Vector3(x, 10.0, z))
			arana.en_aire = true
			await _esperar(2.5)
			if arana.en_aire or arana.global_position.y > 0.2:
				resbala = false
				print("  trabada cayendo en ", Vector2(x, z), ": ", arana.global_position)
	_ver("si le cae encima, resbala al piso", resbala)

	# fijar
	arana.colocar(Vector3(0, 0, -13))
	cam.fijar(cam._mas_cercano())
	await _esperar(1.0)
	_ver("la cámara lo fija", cam.fijado == sapo and arana.fijado == sapo)
	_ver("la marca queda a la altura de la panza", absf(cam._marca.global_position.y - 3.9) < 0.1)

	# nadie se escapa
	var adentro := true
	arana.corriendo = true
	for i in 12:  # las últimas cuatro, derecho a trepar las rocas de las esquinas
		var esquina := Vector2(1 if i % 2 else -1, 1 if i % 4 > 1 else -1)
		arana.colocar(Vector3(0, 0, -5) if i < 8 else Vector3(36 * esquina.x, 0, 22 * esquina.y))
		arana.direccion = Vector2.from_angle(TAU * i / 8.0 + 0.2) if i < 8 else esquina.normalized()
		await _esperar(9.0)
		if not Terrario.INTERIOR.grow(0.1).has_point(arana.global_position):
			adentro = false
			print("  araña en ", arana.global_position)
	arana.direccion = Vector2.ZERO
	_ver("la araña no se escapa del terrario", adentro)

	# telaraña a paredes, techo, viga del torii y rama
	for c: Array in [[Vector3(48, 9, 1), Vector3(33, 0, 1)], [Vector3(-48, 9, 0), Vector3(-34, 0, 0)], [Vector3(-10, 9, -32), Vector3(-10, 0, -20)],
			[Vector3(0, 12, 32), Vector3(3, 0, 26)], [Vector3(10, 16, 3), Vector3(10, 0, 1)], [Vector3(4, 9.8, 23.5), Vector3(11, 0, 15)], [Vector3(-40, 5.5, -24), Vector3(-33, 0, -17)]]:
		arana.colocar(c[1])
		await _esperar(0.6)
		arana.tirar_telarana(c[0])
		var cerca := INF
		for i in 300:
			await physics_frame
			cerca = minf(cerca, arana.global_position.distance_to(c[0]))
		_ver("engancha en %s" % c[0], cerca < 3.2, "%.1f" % cerca)
		arana.soltarse()
		await _esperar(2.0)
		_ver("  y no queda trabada", not arana.en_aire, arana.global_position)

	# a cada saliente se sube
	for grupo: String in ["Izquierda", "Derecha", "Frente", "Fondo"]:
		for s: CSGBox3D in e.get_node("Terrario/Modelo/Salientes" + grupo).get_children():
			var techo := s.global_position.y + s.size.y / 2.0
			var afuera: Vector3 = {"Izquierda": Vector3.LEFT, "Derecha": Vector3.RIGHT, "Frente": Vector3.BACK, "Fondo": Vector3.FORWARD}[grupo]
			var pared := s.global_position + afuera * 1.4
			pared.y = 3.65 if techo < 3.0 else techo + 3.5
			var salida := s.global_position - afuera * 7.0
			if String(s.name).ends_with("Alto"):  # de frente lo tapa la rama: se le tira desde el costado
				salida += Vector3.BACK * 6.0 if absf(afuera.x) > 0.5 else Vector3.LEFT * 6.0 * signf(s.position.x)
			salida.y = 0.0
			arana.colocar(salida)
			await _esperar(0.6)
			arana.tirar_telarana(pared)
			await _esperar(2.0)
			if arana.pegada:
				arana.soltarse()
				await _esperar(1.5)
			_ver("sube a %s/%s" % [grupo, s.name], not arana.en_aire and absf(arana.global_position.y - techo) < 0.3, arana.global_position)

	# vencido
	cam.fijar(sapo)
	sapo.vida.recibir(Golpe.new(9999.0, 1.0, null))
	await _esperar(0.3)
	_ver("vencido ya no se puede fijar", cam.fijado == null and cam._mas_cercano() == null)
	_ver("y avisa que ganaste", e.cartel.visible and "SAPO" in e.cartel.text, e.cartel.text.get_slice("\n", 0))
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
