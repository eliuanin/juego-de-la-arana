extends SceneTree
## Capturas del cuarto del terrario de la casa: la mesita de luz al lado de la cama, de afuera y desde el juego.
## godot --path juego --script res://pruebas/capturar_cuarto_casa.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre))


func _capturar(destino: String) -> void:
	var e: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(e)
	await process_frame
	for i in 40:
		await physics_frame
	await _foto(destino, "juego.png")
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	e.add_child(cam)
	cam.make_current()
	var terrario: Terrario = e.get_node("Terrario")
	for vista: Array in [["cuarto", Vector3(-80, 70, 160), Vector3(40, -10, 20)], ["mesita", Vector3(-25, 8, 60), Vector3(15, -12, -5)],
			["ventana", Vector3(110, 40, 140), Vector3(-110, 30, 40)]]:
		cam.global_position = vista[1]
		cam.look_at(vista[2])
		terrario.despejar_vista(cam.global_position, false)
		await _foto(destino, vista[0] + ".png")
	quit()
