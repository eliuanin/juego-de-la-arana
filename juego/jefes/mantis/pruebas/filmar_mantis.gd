extends SceneTree
## Filma la pelea de la mantis como se ve jugando, con la araña quieta: la presentación, la ronda y la lanzada.
## Deja los cuadros en CARPETA, a 20 por segundo. "costado" la filma de lado.
## godot --path juego --resolution 960x540 --fixed-fps 20 --script res://jefes/mantis/pruebas/filmar_mantis.gd -- CARPETA SEGUNDOS [costado]


func _initialize() -> void:
	_filmar(OS.get_cmdline_user_args())


func _filmar(datos: PackedStringArray) -> void:
	change_scene_to_file("res://terrarios/pelea_mantis.tscn")
	while not current_scene:
		await process_frame
	var e := current_scene
	var mantis: Mantis = e.get_node("Mantis")
	e.get_node("Arana").controlada = false
	mantis.azar.seed = 5
	if datos.size() > 2:
		var cam := Camera3D.new()
		e.add_child(cam)
		cam.fov = 42.0
		cam.look_at_from_position(Vector3(12.5, 4.5, 6.5), Vector3(0, 1.8, 1.0))
		cam.make_current()
	for i in int(float(datos[1]) * 20.0):
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(datos[0].path_join("%04d.jpg" % i), 0.92)
	quit()
