extends SceneTree
## Los ratos en que el escorpión toma aire: dos en toda la pelea, uno en cada cambio de fase. Se queda quieto, y
## alcanza para alejarse y comer una mosca.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_aire.gd

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var arana: Arana
var esc: CharacterBody3D
var fallas := 0
var golpes := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(30)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.trepa_caminando = false
	arana.vida.inmortal = true
	esc.azar.seed = 5
	esc._vio = true
	arana.vida.golpeada.connect(func(g: Golpe) -> void:
		golpes += 1
		if esc.estado == esc.Estado.AIRE: print("  dato: le pegó algo de %.0f de daño, de %s, a los %.2f s de descanso" % [g.dano, g.autor, Ataques.AIRE_DURA - esc._t_aire]))

	await _pelea_entera()
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Una pelea larga: baja de fase a los 40 y a los 80 segundos, y se le pega seguido. Cuenta cuántas veces para.
func _pelea_entera() -> void:
	esc.objetivo = arana
	esc.ataca = true
	var veces := 0
	for i in 120 * 120:
		if i == 120 * 40 or i == 120 * 80:
			var meta: float = esc.FASE2_DESDE if esc.fase == 1 else esc.FASE3_DESDE
			esc.vida.recibir(Golpe.new(esc.vida.actual - esc.vida.maxima * meta + 1.0, 1.0, arana))
			_comprobar(esc.fase == (2 if i == 120 * 40 else 3), "pasa a la fase %d" % esc.fase)
			await _esperar_aire()
			veces += 1
			await _curarse()
			await _cortes_lo_despiertan()
		elif i % 60 == 0:  # tres segundos de cortes y tres sin tocarlo
			if (i / 360) % 2 == 0: esc.vida.recibir(Golpe.new(0.5, 1.0, arana))
		var estaba: bool = esc.estado == esc.Estado.AIRE
		await _pasar(1)
		veces += int(esc.estado == esc.Estado.AIRE and not estaba)
	_comprobar(veces == 2, "en dos minutos de pelea para %d veces" % veces)


func _esperar_aire() -> void:
	var n := 0
	while esc.estado != esc.Estado.AIRE and n < 120 * 6:
		await _pasar(1)
		n += 1
	_comprobar(esc.estado == esc.Estado.AIRE, "  y después de rugir se queda quieto (a los %.1f s)" % (n / 120.0))


## La araña tarda un cuarto de segundo en darse cuenta, corre medio, come y termina sin que la toquen.
func _curarse() -> void:
	golpes = 0
	arana.vida.actual = 30.0
	arana.moscas.quedan = arana.moscas.CUANTAS
	var donde := esc.global_transform
	await _pasar(30)
	var d := arana.global_position - esc.global_position
	arana.corriendo = true
	arana.direccion = Vector2(d.x, d.z).normalized()
	await _pasar(60)
	arana.corriendo = false
	arana.direccion = Vector2.ZERO
	var empezo: float = Ataques.AIRE_DURA - esc._t_aire
	arana.moscas.pedir()
	await _pasar(5)
	if not arana.moscas.comiendo(): print("  dato: no empezó a comer (aturdida %s, en el aire %s)" % [arana.aturdida(), arana.en_aire])
	var n := 0
	while arana.moscas.comiendo() and n < 400:
		await _pasar(1)
		n += 1
	_comprobar(arana.vida.actual >= 70.0 and golpes == 0, "  alcanza para alejarse y comer (vida %.0f, %d golpes)" % [arana.vida.actual, golpes])
	var corrio := Vector2(esc.global_position.x - donde.origin.x, esc.global_position.z - donde.origin.z).length()
	var giro := absf(angle_difference(esc.rotation.y, donde.basis.get_euler().y))
	_comprobar(esc.estado == esc.Estado.AIRE and giro < 0.001 and corrio < 0.001, "  y mientras tanto ni camina (%.3f), ni gira (%.3f), ni ataca (estado %d; empezó a comer a los %.2f s y terminó con %.2f s de sobra)" % [corrio, giro, esc.estado, empezo, esc._t_aire])


func _cortes_lo_despiertan() -> void:
	esc._t_aire = 10.0
	for i in Ataques.AIRE_CORTES:
		_comprobar(esc.estado == esc.Estado.AIRE, "  aguanta %d cortes" % i)
		esc.vida.recibir(Golpe.new(0.5, 1.0, arana))
		await _pasar(5)
	_comprobar(esc.estado != esc.Estado.AIRE, "  y con %d reacciona" % Ataques.AIRE_CORTES)
