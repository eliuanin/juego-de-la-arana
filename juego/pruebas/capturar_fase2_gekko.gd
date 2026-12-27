extends SceneTree
## Fotos de la fase 2 de Yamori: el cambio, o un ataque de él o de la cola.
## godot --path juego --resolution 960x540 --fixed-fps 60 --script res://pruebas/capturar_fase2_gekko.gd -- CARPETA cambio|ataque juego|costado momento momento...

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
	gekko.se_mueve = false
	RenderingServer.render_loop_enabled = false  # necesita --fixed-fps; sacarlo si el juego pasa a usar partículas de GPU
	arana.colocar(Vector3(0, 0, 5))
	gekko._poner(gekko.sobre(Vector3(0, 0, -4), Vector3.UP), Vector3.UP, Vector3.BACK)
	gekko.estado = "ronda"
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
		cam.look_at_from_position(Vector3(9, 3.5, 5) if a[1] in ["ronda", "muere", "panza"] else Vector3(15, 6, 8), Vector3(0, 1.8, -1))
	for i in 30:
		await process_frame
	gekko.vida.recibir(Golpe.new(5000.0, 1.0, arana))
	await physics_frame
	await physics_frame
	var de_la_cola := a[1] in ["farolazo", "barrida", "muere", "ronda"]
	if a[1] != "cambio":
		while gekko.fase == 1:
			await process_frame
		for i in 90:
			await process_frame
		gekko.cola.estado = "ronda"
		if de_la_cola:
			gekko._poner(gekko.sobre(Vector3(-12, 8, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
			gekko.estado = "ronda"
			gekko._dura = INF
			gekko.cola.global_position = Vector3(0, 0, -2.5)
			if a[2] == "juego":
				camara.fijar(gekko.cola)
			if a[1] == "muere":
				gekko.cola.morir()
			elif a[1] == "farolazo" or a[1] == "barrida":
				gekko.cola.atacar(a[1])
		else:
			gekko.cola.global_position = Vector3(-9, 0, 2)
			if a[1] == "caida":
				gekko._poner(gekko.sobre(Vector3(3, 0, -3), Vector3.DOWN), Vector3.DOWN, Vector3.BACK)
			elif a[1] == "panza":
				pass
			else:
				gekko._poner(gekko.sobre(Vector3(0, 8, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
			for i in 20:
				await process_frame
			if a[1] == "panza":
				gekko.caer_panza_arriba()
			else:
				gekko.atacar(a[1])
	var t := 0.0
	for m: String in a.slice(3):
		while t < m.to_float():
			await process_frame
			t += 1.0 / 60.0
		RenderingServer.render_loop_enabled = true
		await process_frame
		t += 1.0 / 60.0
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(a[0].path_join("%s_%s_%s.jpg" % [a[1], a[2], m]), 0.9)
		RenderingServer.render_loop_enabled = false
	quit()
