extends SceneTree
## Capturas de las ondas cortadas por el peñón: la sombra de la onda redonda y la chica frenada.
## godot --path juego --script res://jefes/sapo/pruebas/capturar_ondas_cortadas.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre))


func _capturar(destino: String) -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var arana: Arana = e.get_node("Arana")
	var sapo: Sapo = e.get_node("Sapo")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	sapo.global_position = Vector3(4, 0, 2)
	arana.colocar(Vector3(-20, 0, -6))
	var cam := Camera3D.new()
	cam.fov = 60.0
	e.add_child(cam)
	cam.global_position = Vector3(-4, 42, -14)
	cam.look_at(Vector3(18, 0, 10))
	cam.make_current()
	for i in 30:
		await physics_frame
	var onda := OndaRedonda.new()
	onda.autor = sapo
	onda.position = sapo.global_position
	e.add_child(onda)
	for hasta: float in [1.2, 1.8, 2.6]:
		while onda.radio < 4.5 + OndaRedonda.VELOCIDAD * hasta:
			await physics_frame
		await _foto(destino, "redonda_%.1f.png" % hasta)
	onda.queue_free()
	# la chica, contra el peñón
	var penon: Node3D = e.get_node("Terrario/Modelo/PenonDerecho")
	arana.colocar(penon.global_position + (penon.global_position - sapo.global_position).normalized() * 7.0 * Vector3(1, 0, 1))
	sapo.rotation.y = atan2(penon.global_position.x - 4, penon.global_position.z - 2)
	for i in 30:
		await physics_frame
	sapo.atacar("golpe_tambor")
	for hasta: float in [1.2, 1.5]:
		var t := 0.0
		while t < hasta:
			await physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
		await _foto(destino, "chica_%.1f.png" % hasta)
	quit()
