extends SceneTree
## Fotos del puesto de guardia de Yamori: la ventana, cada pared, los rincones, el techo, a oscuras y desde afuera.
## godot --path juego --resolution 1920x1080 --fixed-fps 30 --script res://pruebas/capturar_arena_gecko.gd -- CARPETA [vista ...]

## nombre, la araña, el jefe (lugar, normal de donde pisa y para dónde mira), la cámara, a dónde mira y cuánto se cerró la noche
const VISTAS := [
	["1_ventana", Vector3(-3, 0, 6), Vector3(4, 0, -11), Vector3.UP, Vector3(-1, 0, 1.6), Vector3(-7.5, 3.0, 14), Vector3(1.0, 6.8, -12), 0.0],
	["2_lista", Vector3(6, 0, 3), Vector3(29, 7, -11), Vector3.LEFT, Vector3(0, -1, 0.5), Vector3(-4, 4.5, 8), Vector3(29, 7.4, -2), 0.0],
	["3_noches", Vector3(-10, 0, -2), Vector3(-29, 8, 5), Vector3.RIGHT, Vector3(0, -1, -0.6), Vector3(5, 5, -8), Vector3(-29, 7.4, 1), 0.0],
	["4_puerta", Vector3(2, 0, 2), Vector3(-5, 0, 9), Vector3.UP, Vector3(1, 0, -1), Vector3(5, 4.0, -11), Vector3(-1, 6.0, 19), 0.0],
	["5_techo", Vector3(4, 0, 4), Vector3(-3, 16, -3), Vector3.DOWN, Vector3(1, 0, 1), Vector3(9, 2.0, 13), Vector3(-4, 11.5, -7), 0.0],
	["6_a_oscuras", Vector3(-5, 0, 5), Vector3(1.5, 0, -12), Vector3.UP, Vector3(-0.7, 0, 1.6), Vector3(-9, 4.0, 13), Vector3(1.5, 4.4, -10), 1.0],
	["7_armaduras", Vector3(-19, 0, -9), Vector3(6, 0, -2), Vector3.UP, Vector3(-1, 0, 0), Vector3(-20.0, 4.2, -14.5), Vector3(-27.6, 2.9, -21.6), 0.0],
	["8_lanzas", Vector3(19, 0, -8), Vector3(-6, 0, -2), Vector3.UP, Vector3(1, 0, 0), Vector3(18.5, 4.6, -12.5), Vector3(27.6, 5.4, -21.6), 0.0],
	["9_descanso", Vector3(-19, 0, 9), Vector3(6, 0, 2), Vector3.UP, Vector3(-1, 0, 0), Vector3(-20.8, 4.2, 15), Vector3(-27.6, 1.6, 21.6), 0.0],
	["10_desde_afuera", Vector3(0, 0, 7), Vector3(3, 0, -5), Vector3.UP, Vector3(-0.3, 0, 1), Vector3(36, 27, 66), Vector3(3, 5, -14), 0.0],
	["11_puerta_de_calle", Vector3(0, 0, -15), Vector3(12, 0, 0), Vector3.UP, Vector3(-1, 0, 0), Vector3(0, 6.0, -15), Vector3(1.5, 9.5, -40), 0.0],
]


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args())


func _capturar(args: PackedStringArray) -> void:
	var e: Node3D = load("res://terrarios/pelea_gecko.tscn").instantiate()
	root.add_child(e)
	var arana: Arana = e.get_node("Arana")
	var gecko: Gecko = e.get_node("Gecko")
	var terrario: ArenaGuardia = e.get_node("Terrario")
	arana.controlada = false
	RenderingServer.render_loop_enabled = false  # necesita --fixed-fps; sacarlo si el juego pasa a usar partículas de GPU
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
		gecko.estado = "ronda"
		gecko.se_mueve = false
		gecko._t = 0.0
		gecko._dura = INF
		gecko._poner(v[2], v[3], v[4])
		terrario.noche = v[7]
		gecko.modelo.farol.prendido = v[7] < 0.5
		cam.fov = 40.0 if v[0].begins_with("10") else 60.0
		for i in 45:
			await process_frame
		cam.look_at_from_position(v[5], v[6])
		terrario.despejar_vista(cam.global_position)
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(v[0] + ".png"))
		RenderingServer.render_loop_enabled = false
	quit()
