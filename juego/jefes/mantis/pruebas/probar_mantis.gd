extends SceneTree
## La mantis en su arena, sin ataques: gira, recibe golpes, no traba a la araña, cambia de fase y se la vence.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/mantis/pruebas/probar_mantis.gd

var fallas := 0
var golpes := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_mantis.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	var arana: Arana = e.get_node("Arana")
	arana.controlada = false
	var mantis: Mantis = e.get_node("Mantis")
	var modelo := mantis.modelo
	var lugar := mantis.position
	mantis.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)
	_ver("arranca en la fase 1, con brazos y sin hoces", modelo._brazos[0].visible and not modelo._hoces.visible)
	for fase in 2:
		for i in 8:
			var d := Vector2.from_angle(TAU * i / 8.0)
			arana.colocar(lugar + Vector3(d.x, 0, d.y) * 7.0)
			arana.direccion = -d
			await _esperar(1.1)  # más, y la rodea resbalando: el cuerpo es finito
			arana.direccion = Vector2.ZERO
			await _esperar(0.9)
			_ver("no se le mete adentro ni se le trepa", not arana.pegada and arana.global_position.y < 0.2, arana.global_position - lugar)
			var a := mantis.to_local(arana.global_position)
			_ver("la mira de frente", absf(atan2(a.x, a.z)) < 0.55, atan2(a.x, a.z))
			golpes = 0
			mantis.vida.actual = mantis.vida.maxima if fase == 0 else 150.0
			arana.katana.atacar()
			await _esperar(1.0)
			_ver("el corte le pega desde %d°, fase %d" % [i * 45, fase + 1], golpes == 1, golpes)
		if fase == 0:
			mantis.vida.actual = 201.0
			mantis.vida.recibir(Golpe.new(10.0))
			_ver("a media vida pierde los brazos", mantis.fase == 2 and not modelo._brazos[0].visible)
			mantis.vida.recibir(Golpe.new(50.0))
			_ver("mientras cambia no le entra nada", mantis.vida.actual == 191.0, mantis.vida.actual)
			await _esperar(2.5)
			_ver("le salen las hoces y crece", modelo._hoces.visible and is_equal_approx(modelo.scale.x, 1.25), modelo.scale)
			_ver("con los ojos rojos", modelo._ojos.material_override.albedo_color == ModeloMantis.OJOS_ROJOS)
	_ver("no le hizo daño a la araña", arana.vida.actual == arana.vida.maxima, arana.vida.actual)
	_ver("no se movió del lugar", mantis.position.is_equal_approx(lugar), mantis.position)
	mantis.vida.recibir(Golpe.new(999.0))
	await _esperar(2.0)
	_ver("vencida, se le apagan las hoces", not modelo._hoces.visible)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
