extends SceneTree
## Fotos de un ataque de Yamori, con la cámara del juego fijada o de costado.
## godot --path juego --resolution 960x540 --fixed-fps 60 --script res://pruebas/capturar_ataques_gekko.gd -- CARPETA ataque juego|costado|cola|cerca momento momento...

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args())


func _capturar(a: PackedStringArray) -> void:
	var e: Node3D = load("res://terrarios/pelea_gekko.tscn").instantiate()
	root.add_child(e)
	await physics_frame
	var arana: Arana = e.get_node("Arana")
	var gekko: Gekko = e.get_node("Gekko")
	arana.controlada = false
	arana.vida.inmortal = true
	gekko.ataca = false
	gekko.combate.fuerza_variante = "media" if "media" in OS.get_cmdline_user_args() else "ras"
	RenderingServer.render_loop_enabled = false  # necesita --fixed-fps; sacarlo si el juego pasa a usar partículas de GPU
	arana.colocar(Vector3(0, 0, 3))
	if a[1] in ["pendulo", "pesca"]:
		gekko._poner(gekko.sobre(Vector3(2, 0, -5), Vector3.DOWN), Vector3.DOWN, Vector3.BACK)
	elif a[1] in ["salto", "chasquidos"]:
		gekko._poner(gekko.sobre(Vector3(-3, 8, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
	else:
		gekko._poner(gekko.sobre(Vector3(0, 0, -9.0 if a[1] == "embestida" else -3.5), Vector3.UP), Vector3.UP, Vector3.BACK)
	var camara: CamaraArana = e.get_node("CamaraArana")
	if a[2] == "juego":
		camara.fijar(gekko)
	else:
		camara.set_process(false)
		var cam := Camera3D.new()
		cam.fov = 60.0
		cam.far = 330.0
		e.add_child(cam)
		cam.make_current()
		if a[2] == "cerca":  # de costado y pegada, siguiéndolo: para mirar la animación
			e.get_node("Textos").hide()
		if a[2] == "cola":
			cam.fov = 38.0
			cam.look_at_from_position(gekko.modelo.farol.centro() + Vector3(7.5, 1.2, 4.5), gekko.modelo.farol.centro() + Vector3.UP * 1.0)
		else:
			cam.look_at_from_position(Vector3(16, 5, 5), Vector3(0, 3.0 if gekko.cara == Vector3.UP else 6.0, -1.5))
	for i in 40:
		await process_frame
	gekko.atacar(a[1])
	for m: String in a.slice(3):
		if m == "media":
			continue
		for i in 600:
			if gekko.estado != "ataque" or gekko.combate.t >= m.to_float():
				break
			await process_frame
		RenderingServer.render_loop_enabled = true
		if a[2] == "cerca":
			var medio := gekko.global_position + gekko.global_basis.y * 1.2
			root.get_camera_3d().look_at_from_position(medio + Vector3(13.5, 1.5 if gekko.cara == Vector3.UP else -1.0, 2.0), medio)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(a[0].path_join("%s_%s_%s.jpg" % [a[1], a[2], m]), 0.9)
		RenderingServer.render_loop_enabled = false
	quit()
