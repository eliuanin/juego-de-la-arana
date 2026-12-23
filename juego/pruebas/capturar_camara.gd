extends SceneTree
## Captura la cámara que sigue a la araña mirando de arriba, al frente y para arriba (para tirar al techo).
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_camara.gd -- CARPETA

func _initialize() -> void:
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(nombre + ".png"))


func _capturar() -> void:
	for escena: String in ["casa", "pelea_escorpion"]:
		var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
		root.add_child(e)
		for i in 5:
			await process_frame
		var arana: Arana = e.get_node("Arana")
		var cam: CamaraArana = e.get_node("CamaraArana")
		arana.controlada = false
		arana.colocar(Vector3(0, 0, 1) if escena == "casa" else Vector3(4, 0, 8))
		for a: float in [26.0, 5.0, -30.0, -60.0]:
			cam.altura = a
			for i in 60:
				await process_frame
			print(escena, " altura ", a, " cámara ", cam.global_position, " apunta ", arana._punto_apuntado(), " mira ", cam._mira_color)
			await _foto("%s_%d" % [escena, a])
		e.queue_free()
		await process_frame
	quit()
