extends SceneTree
## Saca cuadros del saludo del sapo, tal como se ve jugando.
## godot --path juego --fixed-fps 30 --script res://jefes/sapo/pruebas/capturar_entrada_sapo.gd -- CARPETA [cada cuántos cuadros] [corta]


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	_capturar()


func _capturar() -> void:
	var pide := OS.get_cmdline_user_args()
	var cada := int(pide[1]) if pide.size() > 1 else 15
	if "corta" in pide:
		load("res://terrarios/pelea.gd")._de_nuevo = true
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	await scene_changed
	RenderingServer.render_loop_enabled = false  # dibuja solo los cuadros que guarda
	for i in 270:
		await process_frame
		if i % cada == 0:
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_jpg(pide[0].path_join("%04d.jpg" % i), 0.92)
	quit()
