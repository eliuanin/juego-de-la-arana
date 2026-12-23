extends SceneTree
## Captura el menú de pausa en la pelea.
## godot --path juego --script res://pruebas/capturar_pausa.gd -- CARPETA

func _initialize() -> void:
	_capturar()


func _capturar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	for i in 20:
		await process_frame
	var menu: MenuPausa = e.get_node("Arana").find_children("*", "MenuPausa", true, false)[0]
	menu.abrir()
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join("pausa.png"))
	quit()
