extends SceneTree
## Fotos del terrario de Kiyohime: ella en su campana, cada pared, la rama, la muda, a oscuras y desde afuera.
## godot --path juego --resolution 1920x1080 --fixed-fps 30 --script res://pruebas/capturar_arena_serpiente.gd -- CARPETA [vista ...]

## nombre, la araña, la cámara, a dónde mira, el ángulo y cuánto alumbra la lámpara
const VISTAS := [
	["1_entrada", Vector3(0, 0, 20), Vector3(0, 9, 36), Vector3(0, 6.5, -20), 60.0, 1.0],
	["2_campana", Vector3(-5, 0, -4), Vector3(-9, 4, 6), Vector3(1, 7.5, -20), 60.0, 1.0],
	["3_rama", Vector3(-20, 0, 2), Vector3(2, 6, 8), Vector3(-28, 7, -10), 60.0, 1.0],
	["4_derecha", Vector3(20, 0, 2), Vector3(-2, 6, 10), Vector3(36, 6, -10), 60.0, 1.0],
	["5_puerta", Vector3(4, 0, 6), Vector3(-6, 7, -10), Vector3(8, 4, 28), 60.0, 1.0],
	["6_apagada", Vector3(0, 0, 8), Vector3(0, 8, 26), Vector3(0, 6, -20), 60.0, 0.0],
	["7_desde_afuera", Vector3(0, 0, 14), Vector3(50, 40, 92), Vector3(0, 4, -2), 42.0, 1.0],
	["8_piso", Vector3(0, 0, 10), Vector3(0, 60, 40), Vector3(0, 0, 0), 60.0, 1.0],
]


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args())


func _capturar(args: PackedStringArray) -> void:
	var e: Node3D = load("res://terrarios/pelea_serpiente.tscn").instantiate()
	root.add_child(e)
	var arana: Arana = e.get_node("Arana")
	var terrario: ArenaSerpiente = e.get_node("Terrario")
	arana.controlada = false
	e.get_node("Kiyohime").ataca = false
	RenderingServer.render_loop_enabled = false  # necesita --fixed-fps
	for i in 30:
		await process_frame
	for capa: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		capa.visible = capa.name == &"Bordes"
	e.get_node("CamaraArana").set_process(false)
	var cam := Camera3D.new()
	cam.far = 330.0
	e.add_child(cam)
	cam.make_current()
	for v: Array in VISTAS:
		if args.size() > 1 and not v[0] in args:
			continue
		arana.colocar(v[1])
		terrario.lampara = v[5]
		cam.fov = v[4]
		for i in 45:
			await process_frame
		cam.look_at_from_position(v[2], v[3])
		terrario.despejar_vista(cam.global_position)
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(v[0] + ".png"))
		RenderingServer.render_loop_enabled = false
	quit()
