extends SceneTree
## Capturas de la pecera de la mantis: como se ve al empezar, fijada, desde el río, mirando el techo, con la cámara afuera y entero.
## godot --path juego --resolution 1920x1080 --script res://pruebas/capturar_arena_mantis.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))


func _capturar(destino: String) -> void:
	var e: Node3D = load("res://terrarios/pelea_mantis.tscn").instantiate()
	root.add_child(e)
	var arana: Arana = e.get_node("Arana")
	var mantis: Mantis = e.get_node("Mantis")
	arana.controlada = false
	for i in 40:
		await physics_frame
	await _foto(destino, "1_inicio")
	e.get_node("CamaraArana").set_process(false)
	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.far = 330.0
	e.add_child(cam)
	cam.make_current()
	var terrario: Arena = e.get_node("Terrario")
	# nombre, dónde está la araña, la cámara y a dónde mira
	for vista: Array in [["2_pelea", Vector3(2.5, 0, 1.5), Vector3(8, 4.2, 10), Vector3(0, 2.6, -4)],
			["3_rio", Vector3(-19.6, 0, 4), Vector3(-15, 3.4, 13.5), Vector3(-18.5, 1.6, 0)],
			["4_techo", Vector3(0, 0, 7), Vector3(6, 1.6, 14), Vector3(-4, 9.5, -7)],
			["6_de_afuera", Vector3(21, 0, 4), Vector3(29.5, 6.5, 10), Vector3(20.5, 0.4, 1)],
			["7_esquina", Vector3(-20, 0, 15), Vector3(-27, 6.5, 24), Vector3(-17, 0.8, 11)],
			["5_entero", Vector3(0, 0, 7), Vector3(0, 24, 36), Vector3(0, 0.5, 1)]]:
		arana.colocar(vista[1])
		for i in 60:
			await physics_frame
		cam.look_at_from_position(vista[2], vista[3])
		terrario.despejar_vista(cam.global_position)
		await _foto(destino, vista[0])
	quit()
