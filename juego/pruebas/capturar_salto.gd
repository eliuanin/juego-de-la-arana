extends SceneTree
## Saca capturas del salto y del esquive al lado del muñeco.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_salto.gd -- CARPETA


func _initialize() -> void:
	_capturar()


func _capturar() -> void:
	var destino := OS.get_cmdline_user_args()[0]
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	var arana: Arana = casa.get_node("Arana")
	var muneco: Muneco = casa.get_node("Muneco")
	var cam: CamaraArana = casa.get_node("CamaraArana")
	muneco.palo.activo = false
	arana.controlada = false
	cam.giro = 35
	cam.altura = 18
	cam.distancia = 8.0
	for caso: Array in [["salto", Vector3.ZERO, [6, 22, 48]], ["esquive", Vector3(0, 0, 1), [4, 8, 20]]]:
		arana.colocar(muneco.position + Vector3(2.8, 0, 0))
		arana.rotation.y = -PI / 2
		for i in 70:
			await process_frame
		arana.salto.pedir(caso[1])
		for i in 49:
			await process_frame
			if i in caso[2]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(destino.path_join("%s_%02d.png" % [caso[0], i]))
	quit()
