extends SceneTree
## Capturas de los ataques del sapo, vistos con la cámara del juego.
## godot --path juego --script res://jefes/sapo/pruebas/capturar_ataques_sapo.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _capturar(destino: String) -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var arana: Arana = e.get_node("Arana")
	var sapo: Sapo = e.get_node("Sapo")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	e.get_node("CamaraArana").fijar(sapo)
	for c: Array in [["golpe_tambor", [0.8, 1.15, 1.3]], ["golpe_doble", [1.25, 1.6]], ["lengua", [0.6, 0.85, 1.05]], ["salto", [0.7, 1.4, 1.95, 2.0]]]:
		arana.colocar(Vector3(3, 0, -13))
		for i in 60:
			await physics_frame
		sapo.atacar(c[0])
		var t := 0.0
		for hasta: float in c[1]:
			while t < hasta:
				await physics_frame
				t += 1.0 / Engine.physics_ticks_per_second
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(destino.path_join("%s_%.2f.png" % [c[0], hasta]))
		while sapo.ataque != "":
			await physics_frame
	quit()
