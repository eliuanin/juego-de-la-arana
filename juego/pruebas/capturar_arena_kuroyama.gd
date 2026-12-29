extends SceneTree
## Fotos del ring de Kuroyama: de adelante, de costado, desde el piso, el techito, las paredes y desde afuera.
## godot --path juego --resolution 1920x1080 --fixed-fps 30 --script res://pruebas/capturar_arena_kuroyama.gd -- CARPETA [vista ...]

## nombre, la araña, la cámara, a dónde mira y el ángulo
const VISTAS := [
	["1_entrada", Vector3(3, 0, 10), Vector3(4, 9, 27), Vector3(0, 5, 0), 60.0],
	["2_izquierda", Vector3(-6, 0, 3), Vector3(14, 8, 14), Vector3(-22, 4, -8), 60.0],
	["3_derecha", Vector3(6, 0, 3), Vector3(-14, 8, 14), Vector3(24, 4, -6), 60.0],
	["4_abajo", Vector3(-24, -4, 14), Vector3(-30, 2, 25), Vector3(-6, 3, 0), 60.0],
	["5_techito", Vector3(2, 0, 8), Vector3(8, 2, 20), Vector3(-1, 13, 0), 60.0],
	["6_puerta", Vector3(0, 0, -8), Vector3(-6, 9, -24), Vector3(4, 0, 14), 60.0],
	["7_desde_afuera", Vector3(0, 0, 10), Vector3(60, 36, 85), Vector3(0, 4, -6), 42.0],
	["8_arriba", Vector3(0, 0, 10), Vector3(0, 58, 34), Vector3(0, 0, 0), 60.0],
]


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args())


func _capturar(args: PackedStringArray) -> void:
	var e: Node3D = load("res://jefes/kuroyama/ver_kuroyama.tscn").instantiate()
	root.add_child(e)
	var arana: Arana = e.get_node("Arana")
	var terrario: ArenaKuroyama = e.get_node("Terrario")
	arana.controlada = false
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
