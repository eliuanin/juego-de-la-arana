extends SceneTree
## Fotos de la pelea de Yamori: al empezar, y él en la pared, en el techo y en el piso.
## godot --path juego --resolution 1600x900 --fixed-fps 30 --script res://pruebas/capturar_gekko.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	RenderingServer.render_loop_enabled = true  # necesita --fixed-fps; sacarlo si el juego pasa a usar partículas de GPU
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))
	RenderingServer.render_loop_enabled = false


func _capturar(destino: String) -> void:
	var e: Node3D = load("res://terrarios/pelea_gekko.tscn").instantiate()
	root.add_child(e)
	var arana: Arana = e.get_node("Arana")
	var gekko: Gekko = e.get_node("Gekko")
	arana.controlada = false
	gekko.azar.seed = 4
	RenderingServer.render_loop_enabled = false
	for i in 20:
		await process_frame
	await _foto(destino, "1_inicio")
	e.get_node("CamaraArana").set_process(false)
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 330.0
	e.add_child(cam)
	cam.make_current()
	var terrario: Arena = e.get_node("Terrario")
	for vista: Array in [["2_piso", "ronda", 40, Vector3(7, 4.5, 9)], ["3_pared", "pared", 45, Vector3(9, 1.0, 9)], ["4_techo", "techo", 50, Vector3(9, -7.0, 9)], ["5_baja", "salto", 8, Vector3(10, -1, 8)]]:
		for i in 900:
			if gekko.estado == vista[1]:
				break
			await process_frame
		for i in vista[2]:
			await process_frame
		var mira := gekko.global_position + gekko.cara * 1.5
		var desde: Vector3 = mira + vista[3] * Vector3(-signf(mira.x + 0.01), 1, -signf(mira.z + 0.01) if vista[1] != "ronda" else 1.0)
		cam.look_at_from_position(desde.clamp(Terrario.INTERIOR.position + Vector3.ONE, Terrario.INTERIOR.end - Vector3.ONE), mira)
		terrario.despejar_vista(cam.global_position)
		await _foto(destino, vista[0])
		print(vista[0], " ", gekko.estado, " ", gekko.global_position, " farol ", gekko.modelo.farol.centro())
	quit()
