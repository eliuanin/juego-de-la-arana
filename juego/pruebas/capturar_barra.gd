extends SceneTree
## Captura la pantalla de la pelea con la barra de estamina, llena y gastada.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_barra.gd -- CARPETA

func _initialize() -> void:
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(nombre + ".png"))


func _capturar() -> void:
	for escena: String in ["pelea_escorpion", "casa"]:
		var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
		root.add_child(e)
		for i in 20:
			await process_frame
		var arana: Arana = e.get_node("Arana")
		print(escena, ": barra ", arana.find_children("*", "BarraEstamina", true, false).map(func(b: Control) -> String: return "%s visible %s" % [b.size, b.is_visible_in_tree()]))
		arana.estamina.actual = 40.0
		arana.seda.actual = 70.0
		for i in 3:
			await process_frame
		await _foto(escena)
		e.queue_free()
		await process_frame
	quit()
