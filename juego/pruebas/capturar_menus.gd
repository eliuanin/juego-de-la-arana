extends SceneTree
## Captura la pausa, opciones, cámara y controles. godot --path juego --script res://pruebas/capturar_menus.gd -- CARPETA PREFIJO [escena]

func _initialize() -> void:
	_capturar()

func _foto(nombre: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var args := OS.get_cmdline_user_args()
	root.get_texture().get_image().save_png(args[0].path_join(args[1] + "_" + nombre + ".png"))

func _capturar() -> void:
	var args := OS.get_cmdline_user_args()
	var escena := args[2] if args.size() > 2 else "pelea_escorpion"
	var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
	root.add_child(e)
	for i in 40:
		await process_frame
	var menu: MenuPausa = e.get_node("Arana").find_children("*", "MenuPausa", true, false)[0]
	menu.abrir()
	await _foto("pausa")
	menu._ver_opciones(true)
	await _foto("opciones")
	menu._ver_camara(true)
	await _foto("camara")
	menu._ver_camara(false)
	menu._ver_controles(true)
	await _foto("controles")
	quit()
