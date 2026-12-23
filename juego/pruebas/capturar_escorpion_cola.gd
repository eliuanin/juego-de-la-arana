extends SceneTree
## Captura el escorpión de costado y de frente, para ver la cola larga y el sombrero.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_escorpion_cola.gd -- CARPETA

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
	esc.ataca = false
	esc.objetivo = null
	esc.colocar(Vector3(0, 0, 0), 0.0)
	arana.colocar(Vector3(12, 0, 12))
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.make_current()
	for c: Array in [["c1_costado", Vector3(12, 3, -1)], ["c2_frente", Vector3(2, 3.5, 9)], ["c3_atras", Vector3(-5, 6, -10)], ["c4_cabeza", Vector3(3, 3.2, 5)]]:
		var base: Transform3D = esc.global_transform
		var mira := Vector3(0, 1.6, 1.2) if c[0] == "c4_cabeza" else Vector3(0, 2.2, -0.5)
		cam.look_at_from_position(base * c[1], base * mira)
		for i in 20:
			await process_frame
		await _foto(c[0])
	quit()
