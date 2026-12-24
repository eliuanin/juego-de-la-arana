extends SceneTree
## Saca capturas de la araña pegada a una pared alta y al techo, con la cámara del juego y de cerca.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_pegada.gd -- CARPETA

var destino: String


func _initialize() -> void:
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame


func _capturar() -> void:
	destino = OS.get_cmdline_user_args()[0]
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await _esperar(5)
	var arana: Arana = casa.get_node("Arana")
	arana.controlada = false
	var juego := root.get_camera_3d()
	var cerca := Camera3D.new()
	casa.add_child(cerca)
	# [nombre, a dónde tira, cámara de cerca de frente, cámara de cerca de costado]
	for c: Array in [["p1_pared", Vector3(-8, 5.5, 0), Vector3(-3, 5.5, 0), Vector3(-7.3, 5.5, 5)],
			["p2_techo", Vector3(1, 11.2, 1), Vector3(1, 6.5, 1.5), Vector3(6, 10.4, 1)],
			["p3_fondo", Vector3(2, 4, -5), Vector3(2, 4, 0), Vector3(7, 4, -4.4)]]:
		arana.colocar(Vector3.ZERO)
		await _esperar(40)
		arana.tirar_telarana(c[1])
		await _esperar(120)
		print("%s: pegada %s en %s" % [c[0], arana.pegada, arana.global_position])
		juego.make_current()
		await _foto(c[0] + "_juego")
		cerca.make_current()
		cerca.look_at_from_position(c[2], c[1], Vector3.UP if absf(c[2].y - c[1].y) < 3.0 else Vector3.FORWARD)
		await _foto(c[0] + "_frente")
		cerca.look_at_from_position(c[3], c[1])
		await _foto(c[0] + "_costado")
	arana.soltarse()
	await _esperar(90)
	juego.make_current()
	await _foto("p4_soltada")
	print("soltada: en el aire %s en %s" % [arana.en_aire, arana.global_position])
	quit()
