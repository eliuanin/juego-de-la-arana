extends SceneTree
## Saca cuadros de la entrada del escorpión, tal como se ve jugando.
## godot --path juego --fixed-fps 30 --script res://jefes/escorpion/pruebas/capturar_entrada.gd -- CARPETA [cada cuántos cuadros] [corta] [costado]


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	_capturar()


func _capturar() -> void:
	var pide := OS.get_cmdline_user_args()
	var cada := int(pide[1]) if pide.size() > 1 else 15
	if "corta" in pide:
		load("res://terrarios/pelea.gd")._de_nuevo = true
	change_scene_to_file("res://terrarios/pelea_escorpion.tscn")
	await scene_changed
	if "costado" in pide:
		var arana: Arana = current_scene.get_node("Arana")
		arana.colocar(Vector3(12, 0, -4))
		current_scene.get_node("CamaraArana").giro = 60.0
		current_scene.get_node("CamaraArana").altura = 26.0
	RenderingServer.render_loop_enabled = false  # dibuja solo los cuadros que guarda
	for i in 330:
		await process_frame
		if i % cada == 0:
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_jpg(pide[0].path_join("%04d.jpg" % i), 0.92)
	quit()
