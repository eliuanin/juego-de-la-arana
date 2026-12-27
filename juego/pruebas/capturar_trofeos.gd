extends SceneTree
## Capturas del terrario de la casa con todo ganado: entero, y cada trofeo con su prenda adelante.
## godot --path juego --script res://pruebas/capturar_trofeos.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))


func _capturar(destino: String) -> void:
	for jefe: String in ["escorpion", "sapo", "mantis", "gekko"]:
		Progreso.vencer(jefe)
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	var arana: Arana = casa.get_node("Arana")
	arana.controlada = false
	for i in 40:
		await physics_frame
	await _foto(destino, "1_inicio")
	arana.colocar(Vector3(6.4, 0, -5.5))
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 900.0
	casa.add_child(cam)
	cam.make_current()
	casa.get_node("CamaraArana").set_process(false)
	var terrario: Terrario = casa.get_node("Terrario")
	for vista: Array in [["2_entero", Vector3(-22, 22, 44), Vector3(0, 1, -1)], ["3_trofeos", Vector3(0, 9, 19), Vector3(0, 3.5, -14)],
			["4_escorpion", Vector3(2.4, 4.5, 1), Vector3(6.4, 3.6, -13)], ["5_sapo", Vector3(-15.2, 4.5, 1), Vector3(-19.2, 3.6, -13)],
			["7_mantis", Vector3(-10.4, 4.5, 1), Vector3(-6.4, 3.3, -13)], ["8_gekko", Vector3(14, 4.5, 2), Vector3(19.2, 3.8, -13)], ["6_cuarto", Vector3(-95, 75, 160), Vector3(40, -12, 15)]]:
		cam.look_at_from_position(vista[1], vista[2])
		terrario.despejar_vista(cam.global_position, vista[0] != "6_cuarto")
		await _foto(destino, vista[0])
	DirAccess.remove_absolute(Progreso.archivo)
	quit()
