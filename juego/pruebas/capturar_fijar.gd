extends SceneTree
## Saca capturas de la cámara fijada en el escorpión.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_fijar.gd -- CARPETA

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
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _esperar(5)
	var arana: Arana = e.get_node("Arana")
	var esc: Node3D = e.get_node("Escorpion")
	var cam: CamaraArana = e.get_node("CamaraArana")
	arana.controlada = false
	esc.set_physics_process(false)
	esc.global_position = Vector3(0, 0, 2)
	cam.fijar(esc)
	for c: Array in [["f1_costado", Vector3(5.5, 0, 2)], ["f2_otro_lado", Vector3(-3, 0, 7)], ["f3_bajo_la_rama", Vector3(1, 0, -5)],
			["f4_lejos", Vector3(-12, 0, -7)], ["f5_trepada", Vector3(14.6, 6, -2.5)], ["f6_en_la_rama", Vector3(5, 6, -0.8)]]:
		arana.colocar(c[1])
		cam._actual.x = cam.giro
		await _esperar(80)
		await _foto(c[0])
	arana.colocar(Vector3(5, 0, 2))
	await _esperar(80)
	arana.direccion = Vector2(0, 1)
	await _esperar(20)
	await _foto("f7_caminando_de_costado")
	quit()
