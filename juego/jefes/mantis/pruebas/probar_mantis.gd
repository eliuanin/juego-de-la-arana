extends SceneTree
## La mantis en su arena, con los ataques apagados (esos los prueba probar_ataques_mantis.gd): se presenta en la neblina, la mide en círculo, se le aparece al lado, gira, recibe golpes, no traba a la araña, cambia de fase y se la vence.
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


func _probar_caracter(arana: Arana, mantis: Mantis) -> void:
	var presento := [false]
	mantis.se_presento.connect(func() -> void: presento[0] = true)
	var inicio := mantis.position
	arana.colocar(Vector3(0, 0, 7))
	mantis.entrar(false)
	await _esperar(2.0)
	_ver("se presenta cerca, con los ojos encendidos en la neblina", mantis.position.distance_to(arana.global_position) < 6.0 \
		and mantis.modelo._ojos.material_override.albedo_color.a > 0.9, mantis.position.distance_to(arana.global_position))
	mantis.vida.recibir(Golpe.new(10.0))
	_ver("mientras se presenta no le entra nada", mantis.vida.actual == mantis.vida.maxima)
	var salto := false
	var de_frente := true
	for i in 120 * 5:
		await physics_frame
		salto = salto or mantis.position.y > 0.01
		var a := mantis.to_local(arana.global_position)
		de_frente = de_frente and absf(atan2(a.x, a.z)) < 0.55
	_ver("se va caminando hacia atrás, sin saltar y sin dejar de mirarla", not salto and de_frente)
	_ver("llega a su lugar, avisa y espera en guardia", presento[0] and mantis.estado == "espera" and mantis.position == inicio, [mantis.estado, mantis.position])
	_ver("con los ojos de siempre", mantis.modelo._ojos.material_override.albedo_texture != null)
	arana.colocar(Vector3(0, 0, 1.5))
	mantis.entrar(false)
	await _esperar(1.0)
	arana.colocar(mantis.position + Vector3(0, 0, 3.0))
	await _esperar(0.3)
	_ver("si se le acerca en la neblina, se va antes", mantis._entrada._se_fue > 0.0)
	await _esperar(5.0)
	mantis.entrar(true)
	await _esperar(1.2)
	_ver("al empezar de nuevo, solo saluda con la cabeza", mantis.estado == "ronda" and not mantis._entrada and mantis.position.y == 0.0, mantis.estado)
	for caso: Array in [["en el medio", Vector3(0, 0, 3)], ["en un rincón", Vector3(20, 0, 15)]]:
		arana.colocar(caso[1])
		var vistos := {}
		var cerca := INF
		var lejos_del_borde := true
		var pie_lejos := 0.0
		var ronda := 0.0
		var empujada := 0.0
		for i in 120 * 16:
			await physics_frame
			vistos[mantis.estado] = true
			var d := mantis.position.distance_to(arana.global_position)
			cerca = minf(cerca, d)
			if mantis.estado == "ronda":
				ronda = d
			lejos_del_borde = lejos_del_borde and Terrario.INTERIOR.grow(-3.9).has_point(mantis.position + Vector3.UP * 5)
			empujada = maxf(empujada, arana.global_position.distance_to(caso[1]))
			if mantis.estado != "ronda" or mantis._t < 0.3:  # lanzada, los pies van a la rastra
				continue
			for p in mantis.modelo._pies:
				pie_lejos = maxf(pie_lejos, p.lugar.distance_to(mantis.modelo._huesos.global_transform * mantis.modelo._huesos.get_bone_global_pose(p.pie).origin))
		_ver("%s: mide, acecha, se lanza y vuelve" % caso[0], vistos.has_all(["ronda", "acecho", "lanzada", "encima", "vuelve"]), vistos.keys())
		_ver("%s: se le aparece al lado sin meterse adentro" % caso[0], cerca > 2.6 and cerca < 4.0, cerca)
		_ver("%s: no se va del tatami" % caso[0], lejos_del_borde)
		_ver("%s: no empuja a la araña" % caso[0], empujada < 0.2, empujada)
		_ver("%s: los pies llegan a donde pisan" % caso[0], pie_lejos < 0.12, pie_lejos)
	arana.colocar(Vector3(0, 0, 7))


func _probar_cambio(arana: Arana, mantis: Mantis) -> void:
	var sol: DirectionalLight3D = _sol_de(mantis)
	var luz := sol.light_energy
	arana.colocar(mantis.position + Vector3(0, 0, 3.0))
	mantis.vida.actual = 201.0
	mantis.vida.recibir(Golpe.new(999.0))
	_ver("de la fase 1 no se la mata de un golpe", mantis.vida.actual == 1.0, mantis.vida.actual)
	mantis.vida.actual = 191.0
	var veneno := Golpe.new(0.0)
	veneno.veneno = 30.0
	mantis.vida.recibir(veneno)
	await _esperar(0.1)
	_ver("a media vida pierde los brazos", mantis.fase == 2 and not mantis.modelo._brazos[0].visible)
	var vida_al_empezar := mantis.vida.actual
	var lejos := 0.0
	var oscuro := luz
	for i in 120 * 5:
		await physics_frame
		if mantis.estado != "cambio":
			break
		mantis.vida.recibir(Golpe.new(50.0))
		if mantis._cambio.t < 1.0:
			lejos = maxf(lejos, mantis.position.distance_to(arana.global_position))
		if mantis._cambio.t > 1.5 and mantis._cambio.t < 2.0:  # vuelve a meterse encima
			arana.colocar(mantis.position + Vector3(0, 0, 2.6))
		oscuro = minf(oscuro, sol.light_energy)
	_ver("mientras cambia no le baja la vida, ni con golpes ni con veneno", mantis.vida.actual == vida_al_empezar and vida_al_empezar > 190.0, mantis.vida.actual)
	_ver("empuja a la araña", lejos > 6.0, lejos)
	await _esperar(0.6)
	_ver("si vuelve, la corre de nuevo", mantis.position.distance_to(arana.global_position) > 6.0, mantis.position.distance_to(arana.global_position))
	_ver("sin hacerle daño", arana.vida.actual == arana.vida.maxima, arana.vida.actual)
	_ver("la arena se oscurece y después vuelve la luz", oscuro < luz * 0.3 and is_equal_approx(sol.light_energy, luz), [oscuro, sol.light_energy])
	_ver("y sigue peleando", mantis.estado in ["ronda", "acecho"], mantis.estado)
	var trabados := root.get_children().filter(func(n: Node) -> bool:
		return n is AudioStreamPlayer and n.stream is AudioStreamWAV and n.stream.loop_mode != AudioStreamWAV.LOOP_DISABLED)
	_ver("no deja ningún sonido repitiéndose", trabados.is_empty(), trabados.map(func(p: AudioStreamPlayer) -> String: return p.stream.resource_path))


func _sol_de(mantis: Mantis) -> DirectionalLight3D:
	return mantis.get_parent().find_children("*", "DirectionalLight3D", true, false)[0]


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_mantis.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	var arana: Arana = e.get_node("Arana")
	arana.controlada = false
	var mantis: Mantis = e.get_node("Mantis")
	mantis.ataca = false
	var modelo := mantis.modelo
	await _probar_caracter(arana, mantis)
	mantis.se_mueve = false
	mantis.position = Vector3(0, 0, -4)
	modelo.plantar()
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
			await _probar_cambio(arana, mantis)
			_ver("le salen las hoces y crece", modelo._hoces.visible and is_equal_approx(modelo.scale.x, ModeloMantis.TAMANO_FASE2), modelo.scale)
			_ver("con los ojos rojos", modelo._ojos.material_override.albedo_color.is_equal_approx(ModeloMantis.OJOS_ROJOS))
	_ver("no le hizo daño a la araña", arana.vida.actual == arana.vida.maxima, arana.vida.actual)
	_ver("no se movió del lugar", mantis.position.is_equal_approx(lugar), mantis.position)
	mantis.vida.recibir(Golpe.new(999.0))
	await _esperar(2.0)
	_ver("vencida, se le apagan las hoces", not modelo._hoces.visible)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
