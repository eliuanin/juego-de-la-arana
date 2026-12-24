extends SceneTree
## Captura el dormitorio desde la pelea, a través de cada vidrio, y desde lejos.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_dormitorio.gd -- CARPETA

func _initialize() -> void:
	_capturar()


func _capturar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	for i in 5:
		await process_frame
	var arana: Arana = e.get_node("Arana")
	var cam: CamaraArana = e.get_node("CamaraArana")
	arana.controlada = false
	(e.jefe as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
	# nombre: [dónde está la araña, giro y altura de la cámara]
	var vistas := {
		"ventana": [Vector3(4, 0, 8), 0.0, 8.0],
		"cama": [Vector3(12, 0, 2), 125.0, 6.0],
		"estante": [Vector3(6, 0, 0), 85.0, 6.0],
		"katanas": [Vector3(-10, 0, 0), -85.0, 6.0],
		"puerta": [Vector3(0, 0, -6), 190.0, 6.0],
		"normal": [Vector3(4, 0, 8), 20.0, 26.0],
		"arriba": [Vector3(10, 0, -4), 120.0, -12.0],
	}
	for v: String in vistas:
		arana.colocar(vistas[v][0])
		cam.giro = vistas[v][1]
		cam.altura = vistas[v][2]
		cam._actual = Vector3(cam.giro, cam.altura, cam.distancia)
		cam._sin_tocar = -100.0
		cam.centro = arana.global_position + Vector3.UP
		for i in 6:
			await process_frame
		await _foto(v)
	cam.set_process(false)
	for v: Array in [["lejos", Vector3(70, 45, 95), Vector3(-15, 0, 0)], ["lejos_2", Vector3(-70, 50, 80), Vector3(15, 0, -5)]]:
		cam.position = v[1]
		cam.look_at(v[2])
		for i in 3:
			await process_frame
		await _foto(v[0])
	quit()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(nombre + ".png"))
