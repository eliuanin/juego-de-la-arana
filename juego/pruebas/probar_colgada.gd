extends SceneTree
## Pelear colgada de la pared y del techo: dos cortes sin soltarse, parry, dash por la superficie, que un golpe la tire, y que
## soltándose primero el ataque salga en caída.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_colgada.gd

var fallas := 0
var arana: Arana
var blanco: Vida
var zona: ZonaGolpeable
var cortes := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in roundi(segundos * Engine.physics_ticks_per_second):
		await physics_frame


## Un enemigo de prueba: una bola que recibe golpes y no hace nada.
func _armar_blanco(en: Node) -> void:
	blanco = Vida.new()
	blanco.maxima = 1000.0
	zona = ZonaGolpeable.new()
	zona.vida = blanco
	zona.collision_layer = 4
	var forma := CollisionShape3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 0.9
	forma.shape = bola
	zona.add_child(forma)
	en.add_child(blanco)
	en.add_child(zona)
	blanco.golpeada.connect(func(_g: Golpe) -> void: cortes += 1)


func _trepar(segundos: float) -> void:
	arana.vida.actual = arana.vida.maxima
	arana.katana.cancelar()
	arana.colocar(Vector3(22, 0, 1))
	arana.rotation.y = PI / 2
	zona.position = Vector3(0, -50, 0)
	await _esperar(0.4)
	arana.direccion = Vector2(1, 0)
	await _esperar(segundos)
	arana.direccion = Vector2.ZERO
	await _esperar(0.7)
	arana.estamina.llenar()
	cortes = 0


## Pide tres cortes seguidos y devuelve cuáles salieron.
func _cortar() -> Array:
	var salieron := []
	var sin_soltarse := true
	var antes := INF
	for i in 180:
		if salieron.size() < 3:
			arana.pedir_ataque()
		await physics_frame
		sin_soltarse = sin_soltarse and arana.pegada
		if arana.katana.atacando() and arana.katana.momento() < antes:  # arrancó otro
			salieron.append(arana.katana.golpe)
		antes = arana.katana.momento() if arana.katana.atacando() else INF
	arana.katana.cancelar()
	await _esperar(0.7)
	return [salieron, sin_soltarse and arana.pegada]


func _golpear(desviando: bool, cuanto := 10.0) -> Golpe:
	if desviando:
		arana.desvio.pedir()
		await _esperar(0.06)
	var g := Golpe.new(cuanto, 1.0, zona)
	arana.vida.recibir(g)
	await _esperar(0.1)
	return g


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	arana = casa.get_node("Arana")
	arana.controlada = false
	_armar_blanco(casa)
	await _esperar(0.3)
	for donde: String in ["pared", "techo"]:
		print("-- ", donde)
		var techo := donde == "techo"
		var tarda := 3.4 if techo else 0.9
		await _trepar(tarda)
		_ver("está colgada", arana.pegada and (arana._normal_pared.y < -0.9) == techo, arana._punto_pared)
		var piso := arana.lugar_colgada()
		var casos := {"adelante": piso.basis.z * 2.6, "atrás": piso.basis.z * -2.6, "al costado": piso.basis.x * 2.6}
		for caso: String in casos:
			zona.global_position = piso.origin + casos[caso] + piso.basis.y * 1.0
			arana.estamina.llenar()
			cortes = 0
			var hizo: Array = await _cortar()
			_ver("con el enemigo %s: corta y no se suelta" % caso, hizo[1] and cortes >= 2, cortes)
			_ver("  son dos cortes y vuelve a empezar", hizo[0] == [0, 1, 0], hizo[0])
		zona.global_position = piso.origin + piso.basis.z * 1.6 + piso.basis.y * 2.6
		cortes = 0
		await _cortar()
		_ver("más separado de la superficie también lo alcanza", cortes >= 1, cortes)
		# mantener apretado no carga
		arana.katana.apretado = true
		arana.pedir_ataque()
		await _esperar(0.3)
		_ver("mantener apretado no carga", not arana.katana.cargando and arana.pegada)
		arana.katana.apretado = false
		await _esperar(0.8)
		if not techo:
			_ver("después queda otra vez con la cabeza para arriba", arana.lugar_colgada().basis.z.y > 0.95, arana.lugar_colgada().basis.z)
		# dash
		for lado: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(-1, 0, 0) if techo else Vector3(1, 0, 0)]:
			var desde := arana._punto_pared
			arana.estamina.llenar()
			arana.salto.pedir(lado)
			await _esperar(0.3)
			var fue := arana._punto_pared - desde
			_ver("dash para %s: se desliza y sigue colgada" % lado, arana.pegada and absf(fue.length() - SaltoArana.DISTANCIA) < 0.3 and arana.estamina.actual < 95.0, fue)
			await _esperar(0.5)
		arana.salto.pedir(Vector3(0, 0, 1))
		await _esperar(0.03)
		var g := Golpe.new(10.0, 1.0, zona)
		arana.vida.recibir(g)
		_ver("  y al arrancar no le entra", g.resultado == Golpe.Resultado.IGNORADO and arana.pegada)
		await _esperar(0.8)
		# parry
		piso = arana.lugar_colgada()
		zona.global_position = piso.origin - piso.basis.z * 3.0 + piso.basis.y
		g = await _golpear(true)
		var gira := arana.lugar_colgada().basis.z.dot(-piso.basis.z)
		_ver("parry: lo desvía, sigue colgada y lo mira", g.resultado == Golpe.Resultado.DESVIADO and arana.pegada and arana.vida.actual == arana.vida.maxima and gira > 0.9, gira)
		await _esperar(1.0)
		# soltarse y caer pegando
		if techo:
			arana.soltarse()
			await physics_frame
			arana.pedir_ataque()
			await _esperar(0.1)
			_ver("se suelta y ataca: cae pegando", not arana.pegada and arana.katana.cayendo() and arana.fuerza_de_caida() > 1.0, arana.fuerza_de_caida())
			await _esperar(1.5)
			await _trepar(tarda)
		g = await _golpear(false)
		_ver("sin parry, se cae", g.resultado == Golpe.Resultado.RECIBIDO and not arana.pegada)
		await _esperar(1.5)
		_ver("  y queda en el piso", not arana.en_aire and arana.global_position.y < 0.3, arana.global_position.y)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
