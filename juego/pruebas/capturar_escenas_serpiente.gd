extends SceneTree
## Fotos de la entrada o la muerte de Kiyohime, con la cámara del juego, en esos segundos.
## godot --path juego --resolution 1280x720 --fixed-fps 30 --script res://pruebas/capturar_escenas_serpiente.gd -- entrada|muerte CARPETA 1,2.5,4 [campana=x,z]
## La campana va en los ejes de Kiyohime: es para cuando la tiró antes de morir.


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args())


func _capturar(args: PackedStringArray) -> void:
	RenderingServer.render_loop_enabled = false  # va con --fixed-fps
	var e: Node3D = load("res://terrarios/pelea_serpiente.tscn").instantiate()
	root.add_child(e)
	var arana: Arana = e.get_node("Arana")
	var ella: Kiyohime = e.get_node("Kiyohime")
	ella.ataca = false
	for i in 10:
		await physics_frame
	if args[0] == "entrada":
		ella.se_presento.connect(e._presentar.bind(false))
		ella.entrar(false)
	else:
		arana.controlada = false
		e.con_despedida = true
		ella.vida.defensa = Callable()
		ella.vida.actual = ella.vida.maxima * 0.4
		while ella.fase == 1:
			await physics_frame
		for i in 240:
			await physics_frame
		for p in args:
			if p.begins_with("campana="):
				var v := p.trim_prefix("campana=").split_floats(",")
				ella.campana.position = Vector3(v[0], 0, v[1])
		ella.vida.recibir(Golpe.new(9999.0, 1.0, arana))
	var va := 0
	for s in args[2].split_floats(","):
		while va < roundi(s * Engine.physics_ticks_per_second):
			await physics_frame
			va += 1
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1].path_join("%s_%05.2f.png" % [args[0], s]))
		RenderingServer.render_loop_enabled = false
	quit()
