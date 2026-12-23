extends SceneTree
## Saca capturas de la araña subiendo a un saliente y cayendo sobre el escorpión.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_alturas.gd -- CARPETA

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
	esc.position = Vector3(3, 0, -4.5)
	cam.giro = 60
	cam.altura = 12
	cam.distancia = 11.0
	arana.colocar(Vector3(7, 0, 5))
	await _esperar(60)
	arana.tirar_telarana(Vector3(13.2, 2.6, 6.75))
	await _esperar(26)
	await _foto("a1_subiendo")
	await _esperar(60)
	await _foto("a2_arriba")
	cam.giro = 130  # del otro lado, para que la rama no tape
	cam.altura = 15
	arana.colocar(Vector3(3, 6, -0.6))
	arana.rotation.y = PI
	arana.direccion = Vector2(0, -1)
	await _esperar(2)
	while not arana.en_aire:
		await process_frame
	arana.katana.atacar()
	await _esperar(14)
	await _foto("a3_en_alto")
	while not arana.katana.en_corte():
		await process_frame
	await _esperar(16)
	await _foto("a4_clavando")
	await _esperar(10)
	await _foto("a5_golpe")
	await _esperar(30)
	await _foto("a6_piso")
	quit()
