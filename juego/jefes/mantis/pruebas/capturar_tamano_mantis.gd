extends SceneTree
## La mantis y la araña frente a frente, para comparar el tamaño. También dice cuánto miden.
## godot --path juego --resolution 1600x900 --script res://jefes/mantis/pruebas/capturar_tamano_mantis.gd -- CARPETA


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _capturar(destino: String) -> void:
	var mantis := _poner("res://jefes/mantis/mantis.glb", Vector3(-3.0, 0, 0), PI / 2)
	var an: AnimationPlayer = mantis.find_children("*", "AnimationPlayer", true, false)[0]
	an.play("reposo")
	an.seek(0.0, true)
	an.pause()
	_poner("res://arana/modelos/arana.glb", Vector3(3.0, 0, 0), -PI / 2)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("a9b8ae")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("8f93a8")
	root.add_child(amb)
	var sol := DirectionalLight3D.new()
	root.add_child(sol)
	sol.shadow_enabled = true
	sol.light_energy = 0.5
	sol.look_at_from_position(Vector3(2, 9, 8), Vector3.ZERO)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(60, 60)
	piso.material_override = EstiloComic.pintura(null, Color("8fa38d"))
	root.add_child(piso)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 34
	cam.look_at_from_position(Vector3(0.6, 3.6, 11.5), Vector3(0, 1.6, 0))
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join("mantis_y_arana.png"))
	quit()


func _poner(ruta: String, lugar: Vector3, giro: float) -> Node3D:
	var modelo: Node3D = load(ruta).instantiate()
	root.add_child(modelo)
	modelo.position = lugar
	modelo.rotation.y = giro
	var caja := AABB()
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		caja = caja.merge(m.get_aabb())
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture)
		EstiloComic.agregar_tinta_animada(m, 2.4, 9.0)
	print(ruta.get_file(), " mide ", caja.size)
	return modelo
