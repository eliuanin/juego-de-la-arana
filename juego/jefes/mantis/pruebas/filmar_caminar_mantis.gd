extends SceneTree
## Filma cómo camina la mantis, de cerca y con la cámara acompañándola: de frente, de costado, para atrás, en ronda, rápido
## en la fase 2 y girando en el lugar. Deja los cuadros en CARPETA, a 30 por segundo.
## godot --path juego --resolution 960x540 --fixed-fps 30 --script res://jefes/mantis/pruebas/filmar_caminar_mantis.gd -- CARPETA

## Título, hacia dónde camina (en sus ejes), a qué velocidad, cuánto gira por segundo y cuántos segundos.
const TOMAS := [
	["De frente", Vector3(0, 0, 1), 2.5, 0.0, 3.0],
	["Para atrás", Vector3(0, 0, -1), 2.5, 0.0, 2.5],
	["De costado, como cuando te mide", Vector3(1, 0, 0), 3.5, -0.51, 3.5],
	["Fase 2, de costado", Vector3(-1, 0, 0), 4.7, 0.69, 3.0],
	["Girando en el lugar", Vector3.ZERO, 0.0, 1.8, 2.5],
]


func _initialize() -> void:
	_filmar(OS.get_cmdline_user_args())


func _filmar(datos: PackedStringArray) -> void:
	change_scene_to_file("res://terrarios/pelea_mantis.tscn")
	while not current_scene:
		await process_frame
	var mantis: Mantis = current_scene.get_node("Mantis")
	current_scene.get_node("Arana").hide()
	current_scene.get_node("Arana").controlada = false
	mantis._entrada.terminar()
	mantis._entrada = null
	mantis.set_physics_process(false)
	for capa: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		capa.hide()
	var titulo := Label.new()
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_constant_override("outline_size", 10)
	titulo.add_theme_color_override("font_outline_color", Color.BLACK)
	titulo.position = Vector2(28, 20)
	root.add_child(titulo)
	var cam := Camera3D.new()
	current_scene.add_child(cam)
	cam.fov = 34.0
	cam.make_current()
	var n := 0
	for toma: Array in TOMAS:
		titulo.text = toma[0]
		if toma[0].begins_with("Fase 2"):
			mantis.modelo.en_fase2()
		mantis.position = Vector3(0, 0, 0) - toma[1] * toma[2] * toma[4] * 0.4
		mantis.rotation = Vector3.ZERO
		mantis.modelo.plantar()
		var cuadros := int(toma[4] * 30)
		for i in cuadros:
			var anda := smoothstep(0.0, 8.0, i) * (1.0 - smoothstep(cuadros - 24.0, cuadros - 16.0, i))  # arranca y frena
			mantis.rotate_y(toma[3] * anda / 30.0)
			var v: Vector3 = mantis.global_basis * toma[1] * toma[2] * anda
			mantis.position += v / 30.0
			mantis.modelo.velocidad = v
			var lejos := 1.45 if mantis.modelo.scale.x > 1.0 else 1.05
			cam.look_at_from_position(mantis.position + Vector3(6.2, 2.0, 5.0) * lejos, mantis.position + Vector3.UP * (1.9 if lejos > 1.2 else 1.35))
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [datos[0], n], 0.92)
			n += 1
	quit()
