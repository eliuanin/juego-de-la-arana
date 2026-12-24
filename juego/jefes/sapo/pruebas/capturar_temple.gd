extends SceneTree
## Capturas de los gestos del sapo: la reverencia del principio, la mirada que la sigue y los ojos al vencerlo.
## godot --path juego --script res://jefes/sapo/pruebas/capturar_temple.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre))


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _capturar(destino: String) -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var arana: Arana = e.get_node("Arana")
	var sapo: Sapo = e.get_node("Sapo")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.far = 900.0
	e.add_child(cam)
	cam.make_current()
	await process_frame
	var s := sapo.global_position
	cam.global_position = s + sapo.global_basis * Vector3(-26, 9, 8)
	cam.look_at(s + Vector3(0, 5, 0))
	await _esperar(0.9)
	await _foto(destino, "reverencia.png")
	await _esperar(2.0)
	await _foto(destino, "erguido.png")
	cam.global_position = s + sapo.global_basis * Vector3(0, 9, 26)
	cam.look_at(s + Vector3(0, 6, 0))
	arana.colocar(s + sapo.global_basis * Vector3(-14, 0, 9))
	await _esperar(2.0)
	await _foto(destino, "mira.png")
	sapo.vida.recibir(Golpe.new(5000.0, 1.0))
	await _esperar(2.5)
	await _foto(destino, "vencido.png")
	quit()
