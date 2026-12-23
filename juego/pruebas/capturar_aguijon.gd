extends SceneTree
## Captura el escorpión de costado, quieto y en pleno aguijonazo, para ver el largo del aguijón.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_aguijon.gd -- CARPETA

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
	var esc: Node3D = e.get_node("Escorpion")
	arana.controlada = false
	esc.colocar(Vector3(0, 0, 0), 0.0)
	arana.colocar(Vector3(0, 0, 6.5))
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.look_at_from_position(Vector3(13, 4, 3), Vector3(0, 2, 3))
	cam.make_current()
	for i in 30:
		await process_frame
	await _foto("a1_quieto")
	esc.atacar("aguijonazo")
	for k in 12:
		for i in 4:
			await process_frame
		await _foto("a2_%02d" % k)
	quit()
