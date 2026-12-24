extends SceneTree
## Cómo quedaría la fase 2: sin los brazos, un poco más grande, ojos rojos y las dos hoces fantasma en la espalda.
## Es una imagen, no la pelea: todavía no se mueve.
## godot --path juego --resolution 1920x1080 --script res://jefes/mantis/pruebas/capturar_fase2_mantis.gd -- CARPETA

const FASE2_TAMANO := 1.25
const OJOS_ROJOS := Color(1.0, 0.07, 0.05)
const VISTAS := [
	["dibujo", Vector3(3.6, 3.2, 14.6), Vector3(-0.1, 2.8, 0), 33.0],
	["tres_cuartos", Vector3(4.4, 1.0, 7.2), Vector3(-2.9, 2.9, 0), 40.0],
	["frente", Vector3(8.4, 1.2, 0.9), Vector3(-3.2, 2.9, 0), 38.0],
]


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _capturar(destino: String) -> void:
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
	var mantis: Node3D = load("res://jefes/mantis/mantis.glb").instantiate()
	root.add_child(mantis)
	mantis.position = lugar
	mantis.rotation.y = PI / 2
	mantis.scale = Vector3.ONE * FASE2_TAMANO
	_vestir(mantis)
	var an: AnimationPlayer = mantis.find_children("*", "AnimationPlayer", true, false)[0]
	an.play("reposo")
	an.seek(0.0, true)
	an.pause()
	var sk: Skeleton3D = mantis.find_children("*", "Skeleton3D", true, false)[0]
	for lado: String in ["_L", "_R"]:  # las mangas vacías cuelgan
		var b := sk.find_bone("coxa" + lado)
		var g := sk.get_bone_global_rest(b).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * (g.inverse() * Quaternion(Vector3.RIGHT, 0.75) * g))
	var pecho := sk.find_bone("pecho")
	var hoces: Node3D = load("res://jefes/mantis/hoces.glb").instantiate()
	sk.add_child(hoces)
	hoces.transform = sk.get_bone_global_pose(pecho) * sk.get_bone_global_rest(pecho).affine_inverse()
	var malla: MeshInstance3D = hoces.find_children("*", "MeshInstance3D", true, false)[0]
	var m := ShaderMaterial.new()
	m.shader = load("res://jefes/mantis/hoz_fantasma.gdshader")
	m.set_shader_parameter("tiempo", 2.0)
	malla.material_override = m
	for capa: Array in [[0.022, 1.0, Color("d8b4ff")], [0.06, 0.34, Color("6a2be0")], [0.13, 0.17, Color("6a2be0")], [0.23, 0.09, Color("6a2be0")]]:
		var halo := MeshInstance3D.new()
		halo.mesh = malla.mesh
		var h := ShaderMaterial.new()
		h.shader = load("res://jefes/mantis/hoz_halo.gdshader")
		h.set_shader_parameter("grosor", capa[0])
		h.set_shader_parameter("fuerza", capa[1])
		h.set_shader_parameter("color", capa[2])
		h.render_priority = -1
		halo.material_override = h
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malla.add_child(halo)
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for d: Vector3 in [Vector3(-1.4, 4.4, 1.6), Vector3(-1.4, 4.4, -1.6)]:
		var luz := OmniLight3D.new()
		root.add_child(luz)
		luz.position = lugar + d
		luz.light_color = Color("8a3ffc")
		luz.light_energy = 0.9
		luz.omni_range = 12.0


func _vestir(modelo: Node3D) -> void:
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		if original.resource_name == "patas":
			m.visible = false
			continue
		m.material_override = EstiloComic.pintura(original.albedo_texture)
		EstiloComic.agregar_tinta_animada(m, 2.4, 9.0)
		if original.resource_name == "ojos":
			var rojo := StandardMaterial3D.new()
			rojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rojo.albedo_texture = original.albedo_texture
			rojo.albedo_color = OJOS_ROJOS
			m.material_override = rojo
