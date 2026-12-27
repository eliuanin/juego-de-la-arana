extends SceneTree
## El farol del gekko: puesto, y el farolazo cuadro por cuadro.
## godot --path juego --resolution 960x540 --fixed-fps 60 --script res://pruebas/capturar_farol.gd -- CARPETA puesto|casa|ataque|juego|muerte

var _destino: String
var _camara := Camera3D.new()


func _initialize() -> void:
	_capturar()


func _foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true  # necesita --fixed-fps; sacarlo si el juego pasa a usar partículas de GPU
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_destino.path_join(nombre + ".jpg"), 0.93)
	RenderingServer.render_loop_enabled = false


func _mirar(desde: Vector3, hacia: Vector3) -> void:
	_camara.look_at_from_position(desde, hacia)
	_camara.make_current()


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _capturar() -> void:
	_destino = OS.get_cmdline_user_args()[0]
	var parte: String = OS.get_cmdline_user_args()[1]
	for jefe: String in ["escorpion", "sapo", "mantis", "gekko"]:
		Progreso.vencer(jefe)
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	RenderingServer.render_loop_enabled = false
	var arana: Arana = casa.get_node("Arana")
	arana.controlada = false
	if parte != "juego":
		casa.get_node("CamaraArana").set_process(false)
		casa.get_node("CamaraArana").set_physics_process(false)
	_camara.fov = 42
	_camara.far = 900.0
	root.add_child(_camara)
	if parte == "casa":
		arana.colocar(Vector3(15.5, 0, -7))
		await _cuadros(30)
		_mirar(Vector3(0, 9, 19), Vector3(0, 3.5, -14))
		casa.get_node("Terrario").despejar_vista(_camara.global_position, true)
		await _foto("casa_todos")
		_mirar(Vector3(14, 4.5, 2), Vector3(19.2, 3.8, -13))
		await _foto("casa_gekko")
		_mirar(Vector3(17.5, 2.6, -7), Vector3(19.2, 1.7, -11.8))
		await _foto("casa_poste")
	else:
		arana.llevar_farol(true)
		await _cuadros(60)
	if parte == "puesto":
		var p := arana.position
		for v: Array in [["costado", Vector3(6.0, 2.2, 0.0)], ["tres", Vector3(3.4, 2.8, 4.6)], ["atras", Vector3(-2.6, 3.4, -6.4)]]:
			_mirar(p + v[1], p + Vector3(0, 1.4, -0.7))
			await _foto("puesto_" + v[0])
	if parte == "juego":  # como se ve jugando, quieta y pegando
		await _foto("juego_0")
		arana.katana.atacar()
		arana.katana.apretado = true
		await _cuadros(125)
		await _foto("juego_1")
		arana.katana.apretado = false
		await _cuadros(26)
		await _foto("juego_2")
	if parte == "muerte":
		_mirar(arana.position + Vector3(6, 3.5, 4), arana.position + Vector3(0, 1, 0))
		arana.vida.inmortal = false
		arana.vida.recibir(Golpe.new(1000.0))
		for i in 4:
			await _cuadros(35)
			await _foto("muerte_%d" % i)
	if parte == "ataque":
		casa.get_node("Madriguera").hide()
		var muneco: Muneco = casa.get_node("Muneco")
		muneco.palo.activo = false
		muneco.position = Vector3(5.0, 0, 0)
		arana.colocar(Vector3(11, 0, 0))
		arana.mirar_hacia(Vector2(-1, 0))
		(casa.find_children("*", "CanvasLayer", true, false) as Array).map(func(c: CanvasLayer) -> void: c.hide())
		await _cuadros(40)
		_mirar(Vector3(10.0, 5.0, 11.5), Vector3(8.0, 1.6, 0.0))
		arana.katana.atacar()
		arana.katana.apretado = true
		var k := arana.katana
		var n := 0
		var armada := 0
		var suelta := 0
		while suelta < 60:
			armada += int(k.golpe == KatanaArana.FAROLAZO and k.cargando)
			suelta += int(armada > 0 and not k.cargando)
			if armada == 40:
				k.apretado = false
			if (armada > 0 and armada % 8 == 1 and suelta == 0) or (suelta > 0 and suelta % 3 == 1):
				await _foto("ataque_%02d" % n)
				n += 1
			await process_frame
	DirAccess.remove_absolute(Progreso.archivo)
	quit()
