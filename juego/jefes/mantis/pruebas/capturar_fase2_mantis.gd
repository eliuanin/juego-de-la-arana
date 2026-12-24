extends SceneTree
## Cómo quedaría la fase 2: sin los brazos, un poco más grande, ojos rojos y las dos hoces fantasma en la espalda.
## godot --path juego --resolution 1920x1080 --script res://jefes/mantis/pruebas/capturar_fase2_mantis.gd -- CARPETA

const VISTAS := [
	["dibujo", Vector3(3.6, 3.2, 14.6), Vector3(-0.1, 2.8, 0), 33.0],
	["tres_cuartos", Vector3(4.4, 1.0, 7.2), Vector3(-2.9, 2.9, 0), 40.0],
	["frente", Vector3(8.4, 1.2, 0.9), Vector3(-3.2, 2.9, 0), 38.0],
]


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _capturar(destino: String) -> void:
	await process_frame
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("2a2f45")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("6a6f92")
	root.add_child(amb)
	var luna := DirectionalLight3D.new()
	root.add_child(luna)
	luna.shadow_enabled = true
	luna.light_energy = 0.42
	luna.light_color = Color("dfe4ff")
	luna.look_at_from_position(Vector3(5, 9, 8), Vector3.ZERO)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(120, 120)
	piso.material_override = EstiloComic.pintura(null, Color("4a5a5c"))
	root.add_child(piso)
	_mantis(Vector3(-3.2, 0, 0))
	var arana: Node3D = load("res://arana/modelos/arana.glb").instantiate()
	root.add_child(arana)
	_vestir(arana)
	arana.position = Vector3(3.4, 0, 0)
	arana.rotation.y = -PI / 2
	var cam := Camera3D.new()
	root.add_child(cam)
	for v: Array in VISTAS:
		arana.visible = v[0] == "dibujo"
		cam.fov = v[3]
		cam.look_at_from_position(v[1], v[2])
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(destino.path_join("fase2_%s.png" % v[0]))
	quit()


func _mantis(lugar: Vector3) -> void:
	var mantis := ModeloMantis.new()
	mantis.add_child(load("res://jefes/mantis/mantis.glb").instantiate())
	root.add_child(mantis)
	mantis.position = lugar
	mantis.rotation.y = PI / 2
	mantis.en_fase2()


func _vestir(modelo: Node3D) -> void:
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		m.material_override = EstiloComic.pintura((m.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
		EstiloComic.agregar_tinta_animada(m, 2.4, 9.0)
