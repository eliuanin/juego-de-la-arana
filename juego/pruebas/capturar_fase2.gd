extends SceneTree
## Captura la segunda fase: el sombrero en el piso, la grieta del aviso y el aguijón saliendo del piso.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_fase2.gd -- CARPETA

func _initialize() -> void:
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(nombre + ".png"))


func _capturar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	for i in 5:
		await process_frame
	var arana: Arana = e.get_node("Arana")
	var esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.vida.inmortal = true
	esc.ataca = false
	esc.objetivo = null
	esc.colocar(Vector3.ZERO, 0.0)
	arana.colocar(Vector3(0, 0, 6))
	esc.vida.recibir(Golpe.new(esc.vida.maxima * 0.55))
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(esc.global_transform * Vector3(10, 4.5, 3), esc.global_transform * Vector3(0, 1.0, 2.5))
	for i in 60:
		await process_frame
	esc.objetivo = arana
	esc._empezar_enterrar()
	for k in 16:
		for i in 9:
			await process_frame
		await _foto("f%d" % k)
	quit()
