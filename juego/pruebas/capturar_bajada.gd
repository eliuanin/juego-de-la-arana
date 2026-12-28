extends SceneTree
## Saca cuadros de la araña bajando del techo al empezar una pelea, tal como se ve jugando.
## xvfb-run godot --path juego --fixed-fps 30 --script res://pruebas/capturar_bajada.gd -- CARPETA escorpion|sapo|mantis|gekko|serpiente [cada cuántos cuadros] [corta]


func _initialize() -> void:
	_capturar()


func _capturar() -> void:
	var pide := OS.get_cmdline_user_args()
	var cada := int(pide[2]) if pide.size() > 2 else 6
	if "corta" in pide:
		load("res://terrarios/pelea.gd")._de_nuevo = true
	change_scene_to_file("res://terrarios/pelea_%s.tscn" % pide[1])
	await scene_changed
	RenderingServer.render_loop_enabled = false  # dibuja solo los cuadros que guarda
	for i in 60 if "corta" in pide else 162:
		await process_frame
		if i % cada == 0:
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_jpg(pide[0].path_join("%s_%04d.jpg" % [pide[1], i]), 0.9)
	quit()
