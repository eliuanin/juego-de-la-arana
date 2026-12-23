extends SceneTree
## Saca capturas del terrario desde varios ángulos.
## godot --path juego --script res://pruebas/capturar_terrario.gd -- CARPETA

func _initialize() -> void:
	_capturar()


func _capturar() -> void:
	var destino: String = OS.get_cmdline_user_args()[0]
	var t: Node3D = load("res://terrarios/terrario_base.tscn").instantiate()
	root.add_child(t)
	var cam: CamaraTerrario = t.get_node("Camara")
	var vistas := {"inicio": [-24, 14, 30], "costado": [85, 12, 32], "arriba": [0, 56, 36], "cerca": [-20, 18, 9]}
	for v in vistas:
		cam.giro = vistas[v][0]
		cam.altura = vistas[v][1]
		cam.distancia = vistas[v][2]
		cam._actual = Vector3(cam.giro, cam.altura, cam.distancia)
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(destino.path_join(v + ".png"))
	quit()
