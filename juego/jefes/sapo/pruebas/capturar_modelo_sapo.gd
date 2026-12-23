extends SceneTree
## Capturas del sapo con el estilo cómic del juego, una por momento de cada golpe.
## godot --path juego --resolution 1280x960 --script res://jefes/sapo/pruebas/capturar_modelo_sapo.gd -- CARPETA

const MOMENTOS := [["reposo", 0.0], ["golpe_tambor", 0.85], ["golpe_tambor", 1.0], ["golpe_tambor", 1.15], ["golpe_doble", 1.25], ["golpe_doble", 1.4]]


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _capturar(destino: String) -> void:
	var sapo: Node3D = load("res://jefes/sapo/sapo.glb").instantiate()
	root.add_child(sapo)
	for m: MeshInstance3D in sapo.find_children("*", "MeshInstance3D", true, false):
		var pintura: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(pintura.albedo_texture)
		EstiloComic.agregar_tinta_animada(m, 3.0, 14.0)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("c9cfa8")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("6f7f9a")
	root.add_child(amb)
	var sol := DirectionalLight3D.new()
	root.add_child(sol)
	sol.shadow_enabled = true
	sol.light_energy = 0.6
	sol.look_at_from_position(Vector3(6, 7, 7), Vector3.ZERO)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 40
	cam.look_at_from_position(Vector3(6.5, 4.6, 14.5), Vector3(0, 2.9, 0.8))
	var an: AnimationPlayer = sapo.find_children("*", "AnimationPlayer", true, false)[0]
	an.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for i in MOMENTOS.size():
		an.play(MOMENTOS[i][0])
		an.seek(MOMENTOS[i][1], true)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(destino.path_join("sapo_%d_%s.png" % [i, MOMENTOS[i][0]]))
	quit()
