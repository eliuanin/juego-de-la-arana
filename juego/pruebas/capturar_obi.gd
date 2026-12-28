extends SceneTree
## El obi de Kiyohime: su mueble, puesto, desatándose, y el combo con las marcas.
## godot --path juego --resolution 960x540 --fixed-fps 60 --script res://pruebas/capturar_obi.gd -- CARPETA casa|puesto|desata|combo|juego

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
	Progreso.archivo = "user://progreso_fotos.cfg"
	for jefe: String in ["escorpion", "sapo", "mantis", "gekko", "serpiente"]:
		Progreso.vencer(jefe)
	Progreso.poner_obi(false)
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	RenderingServer.render_loop_enabled = false
	var arana: Arana = casa.get_node("Arana")
	arana.controlada = false
	if parte != "juego":
		casa.get_node("CamaraArana").set_process(false)
		casa.get_node("CamaraArana").set_physics_process(false)
		(casa.find_children("*", "CanvasLayer", true, false) as Array).map(func(c: CanvasLayer) -> void: c.hide())
		root.add_child(_camara)
	_camara.fov = 42
	_camara.far = 900.0
	if parte == "casa":
		arana.colocar(Vector3(17.5, 0, 5.5))
		await _cuadros(30)
		_mirar(Vector3(6, 7.0, 3), Vector3(23, 3.6, 2))
		await _foto("casa_lejos")
		_mirar(Vector3(14.5, 3.4, 1.0), Vector3(20.6, 1.7, 2.0))
		await _foto("casa_percha")
		return quit()
	casa.get_node("Madriguera").hide()
	var muneco: Muneco = casa.get_node("Muneco")
	muneco.palo.activo = false
	muneco.position = Vector3(5.0, 0, 0)
	arana.colocar(Vector3(8, 0, 0))
	arana.mirar_hacia(Vector2(-1, 0))
	arana.rotation.y = -PI / 2.0
	arana.llevar_obi(true)
	await _cuadros(60)
	var p := arana.position
	var k := arana.katana
	if parte == "puesto":
		for v: Array in [["costado", Vector3(0.5, 2.0, 5.0)], ["tres", Vector3(4.0, 2.8, 3.0)], ["atras", Vector3(5.6, 3.0, 0.4)]]:
			_mirar(p + v[1], p + Vector3(0.4, 1.0, 0))
			await _foto("puesto_" + v[0])
		return quit()
	if parte != "juego":
		_mirar(p + Vector3(2.2, 3.4, 8.0), p + Vector3(-0.8, 1.4, 0))
	k.atacar()
	k.apretado = true
	while k.golpe != KatanaArana.DESATA:
		await _cuadros(1)
	k.apretado = false
	if parte == "desata":
		for i in 9:
			await _foto("desata_%d" % i)
			await _cuadros(6)
		return quit()
	while k.atacando():
		await _cuadros(1)
	await _cuadros(20)
	await _foto(parte + "_atada")
	for i in 6:
		k.atacar()
		var antes := k._t
		while k.golpe < 0 or k._t < KatanaArana.GOLPES[k.golpe].prep + 0.05 or k._paso < i:
			if k._pedido < 0.1:
				k.atacar()
			await _cuadros(1)
		await _foto("%s_%d" % [parte, i])
		if i in [1, 4]:
			for j in 3:
				await _cuadros(4)
				await _foto("%s_%d%s" % [parte, i, "abc"[j]])
	k._pedido = 0.0
	for i in 14:
		await _cuadros(3)
		await _foto("%s_cierre_%d" % [parte, i])
	quit()
