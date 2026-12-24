extends SceneTree
## Capturas de la tenaza que agarra y tira, y de las pinzas cruzadas.
## godot --path juego --resolution 960x540 --fixed-fps 60 --script res://jefes/escorpion/pruebas/capturar_agarre.gd -- CARPETA

var destino: String


func _initialize() -> void:
	destino = OS.get_cmdline_user_args()[0]
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _capturar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var arana: Arana = e.get_node("Arana")
	var esc: CharacterBody3D = e.get_node("Escorpion")
	arana.controlada = false
	esc.ataca = false
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.current = true
	cam.fov = 55
	esc.colocar(Vector3.ZERO, 0.0)
	arana.colocar(Vector3(0, 0, 6.5))
	arana.rotation.y = PI
	cam.global_position = Vector3(13, 6, 11)
	cam.look_at(Vector3(0, 2.0, 4.5))
	await _pasar(30)
	esc.objetivo = arana
	esc.atacar("tenaza")
	while esc.estado == esc.Estado.ATACANDO:
		await _pasar(1)
	for i in 9:
		await _foto("agarre_%d" % i)
		await _pasar(20)
	await _pasar(200)
	esc.colocar(Vector3.ZERO, 0.0)
	arana.colocar(Vector3(0, 0, 8.5))
	arana.rotation.y = PI
	esc.ataca = true
	await _pasar(10)
	esc._empezar_cubierto()
	cam.global_position = Vector3(9, 4, 13)
	cam.look_at(Vector3(0, 2.0, 4.5))
	for i in 5:
		await _pasar(12)
		await _foto("cubierto_%d" % i)
	quit()
