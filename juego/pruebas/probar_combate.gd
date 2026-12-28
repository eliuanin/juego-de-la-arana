extends SceneTree
## Le pega al muñeco y comprueba el combate.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_combate.gd

const COMBOS := KatanaArana.COMBOS

var arana: Arana
var muneco: Muneco
var golpes: Array[Golpe] = []
var fallas := 0
var peor_brazo := 0.0
var por_golpe := {}


func _initialize() -> void:
	Vida.variar = false  # se cuenta el daño exacto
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
	arana.estamina.llenar()
	await physics_frame
	await physics_frame  # recién ahí los brazos están en el lugar nuevo
	await _esperar(20)
	golpes.clear()


## Mantiene apretado el botón de atacar esa cantidad de pasos.
func _apretar(pasos: int) -> void:
	arana.katana.atacar()
	arana.katana.apretado = true
	await _esperar(pasos)
	arana.katana.apretado = false


## Elige con qué combo empieza el próximo corte.
func _tocar_combo(cual: int) -> void:
	arana.katana.cancelar()
	arana.katana._cual = cual


## Clics rápidos hasta que arranquen tantos golpes.
func _combo(cuantos: int) -> void:
	var antes := INF
	while cuantos > 0:
		arana.katana.atacar()
		await _esperar(1)
		if arana.katana.momento() < antes:  # arrancó otro
			cuantos -= 1
		antes = arana.katana.momento()
	arana.katana._pedido = 0.0
	await _esperar(110)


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

	for cual in KatanaArana.COMBOS.size():
		await _ubicar(2.4)
		_tocar_combo(cual)
		await _combo(6)
		var danos_combo := golpes.map(func(g: Golpe) -> float: return g.dano)
		_comprobar(danos_combo == [12.0, 12.0, 15.0, 20.0, 26.0, 42.0], "combo %d: los seis golpes encadenan, y cada uno pega más %s" % [cual, danos_combo])
	_comprobar(muneco.vida.actual == muneco.vida.maxima, "el muñeco no muere")

	await _ubicar(2.4)
	var orden := []
	arana.katana.cortando.connect(func() -> void: orden.append(arana.katana.golpe))
	arana.katana.estamina = null  # acá interesa el orden, no el cansancio
	_tocar_combo(0)
	for i in 7:  # clics tranquilos: cada uno recién cuando el corte anterior ya terminó
		arana.katana.atacar()
		await _esperar(95)
	_comprobar(orden == COMBOS[0] + [COMBOS[1][0]], "con clics tranquilos también sigue el combo, y después del cierre empieza otro %s" % [orden])
	await _esperar(130)
	orden.clear()
	_tocar_combo(0)
	for i in 4:
		arana.katana.atacar()
		await _esperar(160)
	_comprobar(orden == [COMBOS[0][0], COMBOS[1][0], COMBOS[2][0], COMBOS[0][0]], "si pasa un rato, empieza por el primer golpe de otro combo %s" % [orden])
	arana.katana.estamina = arana.estamina

	# estamina: dos combos seguidos sí, tres no
	await _ubicar(2.4)
	orden.clear()
	_tocar_combo(0)
	await _combo(12)
	_comprobar(orden == COMBOS[0] + COMBOS[1] and arana.estamina.actual >= EstaminaArana.DASH, "salen dos combos seguidos, distintos, y queda para un dash (%.0f) %s" % [arana.estamina.actual, orden])
	await _ubicar(2.4)
	orden.clear()
	for i in 36:  # seis segundos apretando a lo loco
		arana.katana.atacar()
		await _esperar(20)
	_comprobar(orden.size() >= 12 and orden.size() <= 17, "apretando a lo loco se cansa: %d cortes en 6 s" % orden.size())
	arana.estamina.actual = 4.0
	await _esperar(130)
	orden.clear()
	arana.estamina.actual = 4.0
	arana.estamina.esperar()
	arana.katana.atacar()
	await _esperar(20)
	_comprobar(orden.is_empty() and arana.estamina.falta > 0.0, "sin estamina no sale el corte y la barra avisa")
	arana.desvio.pedir()
	await _esperar(5)
	_comprobar(arana.desvio.activo() and arana.estamina.actual <= 4.0, "el parry sale igual, sin gastar")
	await _ubicar(2.4)
	await _apretar(300)
	_comprobar(absf(arana.estamina.actual - 75.0) < 1.0, "el cargado lleno gasta 25 y aguantarlo no recupera (queda %.0f)" % arana.estamina.actual)
	await _esperar(130)
	await _ubicar(2.4)
	arana.estamina.actual = 18.0
	await _apretar(200)
	await _esperar(20)
	_comprobar(golpes.size() == 1 and golpes[0].dano < 60.0 and golpes[0].dano > 25.0, "si se acaba cargando, pega con lo que juntó (%.0f)" % (golpes[0].dano if golpes else 0.0))
	await _esperar(110)

	var danos := {}
	for pasos: int in [12, 30, 80, 200, 400]:  # cuánto queda apretado, a 120 por segundo
		await _ubicar(2.4)
		orden.clear()
		_tocar_combo(0)
		await _apretar(pasos)
		await _esperar(130)
		danos[pasos] = [orden.duplicate(), golpes.size(), golpes[0].dano if golpes else 0.0]
	_comprobar(danos[12] == [[0], 1, 12.0] and danos[30] == [[0], 1, 12.0], "un clic, corto o algo largo, es un corte común %s" % danos)
	_comprobar(danos[80][0] == [KatanaArana.CARGADO] and danos[80][2] > 20.0 and danos[80][2] < 60.0, "a media carga pega intermedio (%.0f)" % danos[80][2])
	_comprobar(danos[200] == [[KatanaArana.CARGADO], 1, 60.0] and danos[400] == danos[200], "cargado del todo pega 60, y aguantarlo más no cambia nada")

	_comprobar(not arana.katana.aura.encendida() and arana.katana.filo.carga == 0.0, "después de pegar, la hoja deja de brillar")

	await _ubicar(2.4)
	orden.clear()
	_tocar_combo(0)
	arana.katana.atacar()
	await _esperar(25)
	await _apretar(220)
	await _esperar(130)
	_comprobar(orden == [0, KatanaArana.CARGADO] and golpes.size() == 2, "se puede cargar en medio del combo %s" % [orden])

	await _ubicar(2.4)
	orden.clear()
	arana.katana.atacar()
	arana.katana.apretado = true
	await _esperar(100)
	_comprobar(arana.katana.cargando, "mantiene la carga")
	arana.global_position = muneco.global_position + Vector3(1.7, 0, 1.7)
	await _esperar(60)
	var hacia := muneco.global_position - arana.global_position
	_comprobar(arana.global_basis.z.angle_to(Vector3(hacia.x, 0, hacia.z)) < 0.15, "cargando sigue mirando al que tiene cerca")
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(5)
	_comprobar(arana.salto.esquivando() and not arana.katana.atacando(), "el dash corta la carga")
	await _esperar(60)
	arana.katana.apretado = false
	await _esperar(60)
	_comprobar(orden.is_empty(), "y al soltar después no sale nada")

	await _ubicar(2.4)
	arana.katana.atacar()
	arana.katana.apretado = true
	await _esperar(100)
	arana.vida.recibir(Golpe.new(1.0, 1.0, muneco))
	await _esperar(5)
	_comprobar(not arana.katana.atacando() and arana.aturdida(), "un golpe de lleno corta la carga")
	arana.katana.apretado = false
	await _esperar(100)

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
