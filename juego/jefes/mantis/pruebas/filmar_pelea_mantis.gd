extends SceneTree
## Filma una pelea de verdad contra la mantis, con la cámara del juego fijada en ella y una araña que juega sola: desvía
## casi todo, esquiva la roja y corta cuando ella descansa. Deja los cuadros en CARPETA, a 30 por segundo.
## godot --path juego --resolution 960x540 --fixed-fps 30 --script res://jefes/mantis/pruebas/filmar_pelea_mantis.gd -- CARPETA FASE SEGUNDOS [SEMILLA]

## De cada tantos golpes, uno le entra.
const FALLA_CADA := 7

var arana: Arana
var mantis: Mantis
var _vistos := {}
var _golpes := 0
var _corte := 0.0


func _initialize() -> void:
	_filmar(OS.get_cmdline_user_args())


func _filmar(datos: PackedStringArray) -> void:
	change_scene_to_file("res://terrarios/pelea_mantis.tscn")
	while not current_scene:
		await process_frame
	arana = current_scene.get_node("Arana")
	mantis = current_scene.get_node("Mantis")
	arana.controlada = false
	arana.vida.inmortal = true
	mantis._entrada.terminar()
	mantis._entrada = null
	mantis.azar.seed = int(datos[3]) if datos.size() > 3 else 5
	mantis.position = Vector3(0, 0, -3)
	arana.colocar(Vector3(0, 0, 5))
	arana.rotation.y = PI
	mantis._pasar("ronda", 0.8)
	if datos[1] == "2":
		mantis.fase = 2
		mantis.vida.actual = mantis.vida.maxima * 0.5
		mantis.modelo.en_fase2()
		mantis.agrandar_choques()
	await process_frame
	var cam := root.get_camera_3d()
	if cam.has_method("fijar"):
		cam.fijar(mantis)
	physics_frame.connect(_jugar)
	for i in 30 * int(datos[2]):
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [datos[0], i], 0.92)
	quit()


func _jugar() -> void:
	if arana.vida.actual <= 0.0 or mantis.vida.actual <= 0.0:
		return
	var d := mantis.global_position - arana.global_position
	var hacia := Vector2(d.x, d.z).normalized()
	arana.direccion = Vector2.ZERO
	_corte -= 1.0 / Engine.physics_ticks_per_second
	if mantis.estado == "ataque":
		var c := mantis.combate
		for g: Array in c._datos.golpes:
			var cual := "%s %s %d" % [c.nombre, g[0], c.get_instance_id()]
			if c.t < 0.08:
				_vistos.erase(cual)
			var roja := is_equal_approx(c._datos.get("roja", -1.0), g[0])
			if c.t > g[0] - (0.3 if roja else 0.12) * Mantis.RAPIDEZ and c.t < g[0] and not _vistos.has(cual):
				_vistos[cual] = true
				_golpes += 1
				if roja:
					arana.salto.pedir(Vector3(-hacia.x, 0, -hacia.y))
				elif _golpes % FALLA_CADA:
					arana.desvio.pedir()
		if c.nombre == "clavada" and c.t > 1.4 and c.t < 2.0:
			arana.direccion = hacia.orthogonal()
		if c.nombre.begins_with("guardia") and _corte < 0.0:
			_corte = 0.4
			arana.katana.atacar()
		return
	if mantis.estado in ["descanso", "rota", "encima"]:
		if d.length() > 2.8:
			arana.direccion = hacia
		elif _corte < 0.0:
			_corte = 0.3
			arana.katana.atacar()
