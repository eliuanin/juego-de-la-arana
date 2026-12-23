extends SceneTree
## Saca capturas del terrario con los dos círculos y de la pelea del sapo.
## godot --path juego --script res://pruebas/capturar_sapo.gd -- CARPETA

func _initialize() -> void:
	_capturar()


func _capturar() -> void:
	var destino: String = OS.get_cmdline_user_args()[0]
	for escena: String in ["casa", "pelea_sapo"]:
		var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
		root.add_child(e)
		var arana: Arana = e.get_node("Arana")
		var cam: CamaraArana = e.get_node("CamaraArana")
		arana.controlada = false
		await _foto(destino, escena + "_inicio")
		if escena == "pelea_sapo":
			cam.fijar(e.get_node("Sapo"))
			for c: Array in [["frente", Vector3(0, 0, -4.5)], ["costado", Vector3(8, 0, 2)], ["atras", Vector3(-3, 0, 9)]]:
				arana.colocar(c[1])
				await _foto(destino, "sapo_" + c[0])
			cam.soltar()
		var tecla := InputEventAction.new()
		tecla.action = "cambiar_camara"
		tecla.pressed = true
		cam._unhandled_input(tecla)
		await _foto(destino, escena + "_lejos")
		e.free()
	quit()


func _foto(destino: String, nombre: String) -> void:
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))
