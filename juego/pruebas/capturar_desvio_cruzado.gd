extends SceneTree
## Capturas de dos desvíos al hilo: el primero a la derecha y el segundo espejado, a la izquierda.
## godot --path juego --script res://pruebas/capturar_desvio_cruzado.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre))


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _capturar(destino: String) -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	var arana: Arana = casa.get_node("Arana")
	arana.controlada = false
	casa.get_node("Muneco").free()
	arana.colocar(Vector3(0, 0, 0))
	arana.rotation.y = 0.0
	var cam := Camera3D.new()
	cam.fov = 40.0
	casa.add_child(cam)
	cam.make_current()
	cam.global_position = Vector3(0, 3.2, 7.5)
	cam.look_at(Vector3(0, 1.0, 0))
	await _esperar(0.6)
	arana.desvio.pedir()
	await _esperar(0.22)
	await _foto(destino, "desvio_1_derecha.png")
	await _esperar(0.25)
	arana.desvio.pedir()
	await _esperar(0.22)
	await _foto(destino, "desvio_2_izquierda.png")
	await _esperar(0.25)
	arana.desvio.pedir()
	await _esperar(0.22)
	await _foto(destino, "desvio_3_derecha.png")
	quit()
