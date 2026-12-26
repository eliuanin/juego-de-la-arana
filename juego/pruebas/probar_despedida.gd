extends SceneTree
## Cómo muere cada jefe: la cámara lo muestra, sale del terrario, recién ahí aparece el cartel, y después la araña
## vuelve a ser del jugador. También que se pueda saltear y que cada muerte haga lo suyo.
## godot --headless --fixed-fps 60 --path juego --script res://pruebas/probar_despedida.gd -- [sapo|mantis|escorpion]

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in roundi(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _armar(cual: String) -> Node3D:
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(e)
	var jefe: Node3D = e.get_node(cual.capitalize())
	jefe.ataca = false
	await _esperar(2.5)
	e.con_despedida = true
	jefe.vida.defensa = Callable()
	return e


func _matar(e: Node3D) -> void:
	e.jefe.vida.recibir(Golpe.new(99999.0, 1.0, e.arana))


func _afuera(e: Node3D) -> bool:
	return not Terrario.INTERIOR.grow(1.0).has_point(root.get_camera_3d().global_position - e.get_node("Terrario").global_position)


## La escena entera, hasta que la araña vuelve. Devuelve cuánto duró.
func _entera(e: Node3D) -> float:
	var arana: Arana = e.arana
	arana.vida.veneno = 50.0
	_matar(e)
	await _esperar(0.1)
	_ver(is_instance_valid(e.despedida) and not e.cartel.visible, "empieza la escena, y el cartel todavía no está")
	_ver(not arana.controlada and arana.vida.inmortal and arana.vida.veneno == 0.0, "la araña no se maneja y nada la mata")
	arana.vida.recibir(Golpe.new(9999.0))
	_ver(arana.vida.actual > 0.0, "aunque le pegue algo que quedó en el aire")
	var dura := 0.1
	var salio_con_cartel := false
	while is_instance_valid(e.despedida) and dura < 40.0:
		await physics_frame
		dura += 1.0 / Engine.physics_ticks_per_second
		if e.cartel.visible and not salio_con_cartel:
			salio_con_cartel = true
			_ver(_afuera(e), "el cartel aparece con la cámara afuera del terrario")
			_ver(e.jefe.adios.lista, "y ya terminó de morir")
	_ver(salio_con_cartel and dura < 28.0, "la escena termina sola (%.1f s)" % dura)
	_ver(arana.controlada and not arana.vida.inmortal, "la araña vuelve a ser del jugador")
	await _esperar(2.0)
	_ver(not _afuera(e) and e.cartel.visible and e._otra_lista, "la cámara volvió con ella, y Enter empieza de nuevo")
	return dura


func _saltear(cual: String) -> void:
	print("salteada")
	var e := await _armar(cual)
	_matar(e)
	await _esperar(0.3)
	await _enter()
	_ver(is_instance_valid(e.despedida) and not e.cartel.visible, "apretar enseguida no la saltea")
	await _esperar(1.5)
	await _enter()
	_ver(e.cartel.visible and e.arana.controlada, "Enter la saltea: cartel y control ya")
	await _esperar(1.0)
	_ver(not is_instance_valid(e.despedida) and not _afuera(e), "y la cámara está con la araña")
	await _esperar(12.0)
	_ver(e.jefe.adios.lista, "la muerte siguió sola hasta el final")
	e.free()


func _enter() -> void:
	for apretada: bool in [true, false]:
		var t := InputEventKey.new()
		t.physical_keycode = KEY_ENTER
		t.pressed = apretada
		Input.parse_input_event(t)
		await _esperar(0.05)


func _probar() -> void:
	var pide := OS.get_cmdline_user_args()
	for cual: String in ["sapo", "mantis", "escorpion"]:
		if pide and cual not in pide:
			continue
		print("---- ", cual)
		await call("_" + cual)
		await _saltear(cual)
	print("suelta")
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await _esperar(1.0)
	_matar(e)
	await _esperar(0.1)
	_ver(e.cartel.visible and not e.jefe.adios, "una escena suelta sigue como siempre: cartel en el momento")
	print("%d fallas" % fallas)
	quit(fallas)


func _sapo() -> void:
	var e := await _armar("sapo")
	await _entera(e)
	var m: Node3D = e.jefe.modelo
	var antes: Transform3D = m._huesos.get_bone_global_pose(m._cabeza)
	await _esperar(1.0)
	_ver(m.vivo == 0.0 and antes.is_equal_approx(m._huesos.get_bone_global_pose(m._cabeza)), "es de piedra: ni respira")
	_ver(m.lengua_floja > 0.95 and m._floja.visible, "la lengua le quedó afuera")
	var rana: Node3D = e.jefe.adios._rana
	_ver(rana.global_position.distance_to(m.lugar_cabeza()) < 0.6, "la ranita está en la cabeza")
	_ver(e.jefe.lluvia._gotas.emitting and not e.arana.mojada, "llueve, y no moja a la araña")
	e.free()
	print("en el aire")
	e = await _armar("sapo")
	e.jefe.atacar("salto")
	while not e.jefe._volando:
		await physics_frame
	await _esperar(0.3)
	_matar(e)
	await _esperar(0.1)
	_ver(e.jefe.adios == null and is_instance_valid(e.despedida), "si lo vencen saltando, la muerte espera a que caiga")
	await _esperar(3.0)
	_ver(e.jefe.adios != null, "y cuando cae empieza")
	e.free()


func _mantis() -> void:
	for fase in [1, 2]:
		print("fase ", fase)
		var e := await _armar("mantis")
		var jefe: Mantis = e.jefe
		if fase == 2:
			jefe._transformarse()
			await _esperar(9.0)
		e.arana.colocar(Vector3(-15, 0, 10))
		jefe.global_position = Vector3(15, 0, -9)
		await _esperar(0.3)
		await _entera(e)
		var lejos := jefe.global_position.distance_to(e.arana.global_position)
		_ver(absf(lejos - MuerteMantis.FRENTE_A) < 1.5, "fue hasta la araña (quedó a %.1f)" % lejos)
		_ver(jefe.modelo.agazapada > 1.5 and not jefe.modelo.con_hoces(), "quedó arrodillada y sin hoces")
		e.free()


func _escorpion() -> void:
	for vivas in [2, 0]:
		print("con %d crías" % vivas)
		var e := await _armar("escorpion")
		var jefe: Node3D = e.jefe
		jefe.fase = 2
		jefe._fase_tres()
		await _esperar(4.0)
		var todas: Array = jefe.crias.duplicate()
		for i in range(vivas, todas.size()):
			todas[i].vida.recibir(Golpe.new(10.0))
		jefe.set_physics_process(false)  # que no baje otras
		jefe._cuidar_crias(0.0)
		jefe.set_physics_process(true)
		jefe.colocar(Vector3(5, 0, 9), 0.0)
		var cueva := MuerteEscorpion.CUEVA
		var antes := jefe.global_position.distance_to(cueva)
		var quedan: Array = jefe.crias.duplicate()
		await _entera(e)
		var despues := jefe.global_position.distance_to(cueva)
		_ver(despues < antes - 3.0 and despues > 3.0, "se arrastró hacia la cueva y no llegó (de %.1f a %.1f)" % [antes, despues])
		if vivas:
			_ver(quedan.size() == vivas, "quedaban %d" % quedan.size())
			for c: Node3D in quedan:
				_ver(is_instance_valid(c) and not c.muerta() and c.global_position.distance_to(jefe.global_position) < 4.0 and c.global_position.y > 0.5, "la cría está en el lomo")
		else:
			_ver(jefe.adios._hacia.distance_to(cueva) > 0.5, "estiró la pinza hacia donde cayó la última")
		e.free()
