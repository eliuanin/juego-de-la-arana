extends SceneTree
## Le pega al muñeco y comprueba el combate.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_combate.gd

var arana: Arana
var muneco: Muneco
var golpes: Array[Golpe] = []
var fallas := 0
var peor_brazo := 0.0
var por_golpe := {}


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(pasos: int) -> void:
	for i in pasos:
		await physics_frame
		for b in arana.patas.brazos:
			var e := arana.patas._estirada(b)
			var g := arana.katana.golpe
			peor_brazo = maxf(peor_brazo, e)
			por_golpe[g] = maxf(por_golpe.get(g, 0.0), e)


func _ubicar(distancia: float, giro := 0.0) -> void:
	arana.velocity = Vector3.ZERO
	arana.global_position = muneco.global_position + Vector3(distancia, 0, 0)
	arana.rotation.y = -PI / 2 + giro
	arana.patas.apoyar()
	await physics_frame
	await physics_frame  # recién ahí los brazos están en el lugar nuevo
	await _esperar(20)
	golpes.clear()


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	muneco = casa.get_node("Muneco")
	arana.controlada = false
	muneco.palo.activo = false  # acá solo recibe; cuando pega se prueba en probar_desvio.gd
	muneco.vida.golpeada.connect(func(g: Golpe) -> void: golpes.append(g))

	await _ubicar(2.4)
	arana.katana.atacar()
	await _esperar(110)
	_comprobar(golpes.size() == 1, "un corte pega una sola vez (%d)" % golpes.size())
	_comprobar(not arana.katana.atacando(), "el corte termina solo")

	await _ubicar(2.4)
	for i in 3:
		arana.katana.atacar()
		await _esperar(40 if i < 2 else 130)
	var total := 0.0
	for g in golpes:
		total += g.dano
	_comprobar(golpes.size() == 3 and total == 45.0, "los tres cortes encadenan y pegan (%d golpes, %d de daño)" % [golpes.size(), total])
	_comprobar(muneco.vida.actual == muneco.vida.maxima, "el muñeco no muere")

	await _ubicar(2.4, 0.9)
	arana.katana.atacar()
	await _esperar(110)
	_comprobar(golpes.size() == 1, "si está un poco de costado, se acomoda y pega")

	await _ubicar(5.5)
	arana.katana.atacar()
	await _esperar(110)
	_comprobar(golpes.is_empty(), "de lejos no pega")

	await _ubicar(2.4, PI)
	arana.katana.atacar()
	await _esperar(110)
	_comprobar(golpes.is_empty(), "de espaldas no pega")

	await _ubicar(2.4)
	arana.direccion = Vector2(-1, 0)
	await _esperar(240)
	var cerca := arana.global_position.distance_to(muneco.global_position)
	arana.direccion = Vector2(1, 0)
	await _esperar(100)
	_comprobar(cerca > 1.7 and arana.global_position.distance_to(muneco.global_position) > cerca + 1.5, "no atraviesa al muñeco ni se traba contra él")
	arana.direccion = Vector2.ZERO

	var v := Vida.new()
	v.maxima = 20
	root.add_child(v)
	var muertes := [0]
	v.agotada.connect(func() -> void: muertes[0] += 1)
	for i in 4:
		v.recibir(Golpe.new(10))
	_comprobar(v.actual == 0 and muertes[0] == 1, "una vida normal se agota y avisa una sola vez")
	_comprobar(peor_brazo <= 1.0, "las manos no se sueltan de la katana (brazo al %.0f%%, por golpe %s)" % [peor_brazo * 100, por_golpe])
	_comprobar(Engine.time_scale == 1.0, "el tiempo vuelve a la normalidad")
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
