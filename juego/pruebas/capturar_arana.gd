extends SceneTree
## Saca capturas de la araña caminando.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_arana.gd -- CARPETA

var destino: String


func _initialize() -> void:
	destino = OS.get_cmdline_user_args()[0]
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame


func _capturar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	var arana: Arana = casa.get_node("Arana")
	var cam: CamaraArana = casa.get_node("CamaraArana")
	arana.controlada = false
	await _esperar(40)
	await _foto("a_quieta")
	cam.giro = 40
	cam.altura = 15
	cam.distancia = 7.0
	arana.direccion = Vector2(1, 0.2)
	for i in 3:
		await _esperar(14)
		await _foto("b_camina%d" % i)
	arana.direccion = Vector2(-1, -1)
	arana.corriendo = true
	await _esperar(100)
	cam.giro = 20
	await _esperar(40)
	await _foto("c_esquina")
	arana.direccion = Vector2.ZERO
	cam.siguiendo = false
	cam.giro = -24
	cam.altura = 14
	cam.distancia = 22
	await _esperar(90)
	await _foto("d_terrario")
	quit()
