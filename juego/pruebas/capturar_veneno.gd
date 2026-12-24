extends SceneTree
## Captura de la vida envenenada: la hoja de la katana se pone verde mientras entra el veneno.
## godot --path juego --script res://pruebas/capturar_veneno.gd -- CARPETA

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _capturar(destino: String) -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var arana: Arana = e.get_node("Arana")
	arana.controlada = false
	(e.get_node("Escorpion") as Node).set("ataca", false)
	for i in 60:
		await physics_frame
	var g := Golpe.new(26.0)
	g.veneno = 18.0
	arana.vida.recibir(g)
	for i in 240:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().get_region(Rect2i(0, 0, 640, 220)).save_png(destino.path_join("veneno.png"))
	quit()
