extends SceneTree
## Capturas de la pecera del sapo en su sala de templo: de afuera, de cerca y desde la pelea.
## godot --path juego --script res://jefes/sapo/pruebas/capturar_templo.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre))


func _capturar(destino: String) -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var arana: Arana = e.get_node("Arana")
	var sapo: Sapo = e.get_node("Sapo")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	for i in 30:
		await physics_frame
	await _foto(destino, "pelea.png")
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 900.0
	e.add_child(cam)
	cam.make_current()
	var terrario: Terrario = e.get_node("Terrario")
	for vista: Array in [["afuera", Vector3(150, 90, 175), Vector3(-10, -10, 0)], ["frente", Vector3(0, 30, 170), Vector3(0, 0, 0)],
			["taiko", Vector3(-40, 10, 160), Vector3(-150, -20, 40)], ["fondo", Vector3(0, 40, 60), Vector3(0, 40, -190)],
			["adentro", Vector3(10, 10, 25), Vector3(-20, 14, -60)]]:
		cam.global_position = vista[1]
		cam.look_at(vista[2])
		terrario.despejar_vista(cam.global_position, false)
		await _foto(destino, vista[0] + ".png")
	quit()
