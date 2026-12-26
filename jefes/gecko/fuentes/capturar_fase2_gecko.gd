extends SceneTree
## Cómo se vería la fase 2: de noche, sin casco ni armadura, pegado a la pared de papel y tomando su color, y la cola
## suelta peleando con el farol. Solo para mirar el modelo: no es la arena.
## godot --path juego --resolution 1600x1000 --script /ruta/jefes/gecko/fuentes/capturar_fase2_gecko.gd -- gecko.glb CARPETA

const PARED := Color("4a4038")


func _initialize() -> void:
	_todo(OS.get_cmdline_user_args())


func _todo(a: PackedStringArray) -> void:
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("0b0d14")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("56608a")
	amb.environment.ambient_light_energy = 0.8
	root.add_child(amb)
	_caja(Vector3(40, 0.2, 30), Vector3(0, -0.1, 6), Color("59523f"))
	# la pared: papel entre listones
	_caja(Vector3(40, 14, 0.2), Vector3(0, 7, -5.1), Color("8d8268"))
	for i in range(-6, 7):
		_caja(Vector3(0.22, 14, 0.18), Vector3(i * 3.0, 7, -4.95), Color("2b211b"))
	for j in range(0, 6):
		_caja(Vector3(40, 0.18, 0.18), Vector3(0, 0.3 + j * 2.4, -4.95), Color("2b211b"))
	var gecko := _leer(a[0], "acecho", ["cuerpo", "ojos"], Color(0.80, 0.70, 0.50))
	gecko.basis = Basis(Vector3.FORWARD, -0.45) * Basis(Vector3.RIGHT, PI / 2)
	gecko.position = Vector3(-3.4, 5.9, -4.85)
	var cola := _leer(a[0], "cola_suelta", ["cola", "farol", "papel", "soga_cola"], Color.WHITE)
	cola.position = Vector3(4.2, -0.44, -0.4)
	cola.rotation.y = PI * 0.80
	var arana: Node3D = load("res://arana/modelos/arana.glb").instantiate()
	root.add_child(arana)
	arana.position = Vector3(-1.2, 0, 2.4)
	arana.rotation.y = PI * 0.95
	_vestir(arana, Color.WHITE)
	var luz := OmniLight3D.new()
	root.add_child(luz)
	luz.light_color = Color("ffb35c")
	luz.light_energy = 1.25
	luz.omni_range = 30.0
	luz.omni_attenuation = 0.6
	luz.shadow_enabled = false
	var farol: Node3D = cola.find_children("papel", "MeshInstance3D", true, false)[0]
	var sk: Skeleton3D = cola.find_children("*", "Skeleton3D", true, false)[0]
	farol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3:
		await process_frame
	luz.global_position = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("cuelga"))).origin + Vector3(0.0, 0.0, 0.8)
	var luna := DirectionalLight3D.new()
	root.add_child(luna)
	luna.light_color = Color("8fa4d8")
	luna.light_energy = 0.16
	luna.look_at_from_position(Vector3(-5, 9, 9), Vector3.ZERO)
	var cam := Camera3D.new()
	root.add_child(cam)
	for v: Array in [["fase2", Vector3(0.4, 3.6, 13.5), Vector3(0.2, 3.5, -2), 44.0], ["fase2_cara", Vector3(-1.4, 3.2, 3.4), Vector3(-2.9, 4.4, -4.4), 42.0], ["fase2_cola", Vector3(6.5, 2.4, 10.5), Vector3(2.6, 2.2, -1), 38.0]]:
		cam.fov = v[3]
		cam.look_at_from_position(v[1], v[2])
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[1].path_join(v[0] + ".png"))
	quit()


func _caja(mide: Vector3, lugar: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = mide
	m.position = lugar
	m.material_override = EstiloComic.pintura(null, color)
	root.add_child(m)


func _leer(ruta: String, pose: String, deja: Array, color: Color) -> Node3D:
	var doc := GLTFDocument.new()
	var est := GLTFState.new()
	doc.append_from_file(ruta, est)
	var n: Node3D = doc.generate_scene(est)
	root.add_child(n)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if String(m.name) not in deja:
			m.free()
	_vestir(n, color)
	var an: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	an.play(pose)
	an.seek(0.1, true)
	an.pause()
	return n


func _vestir(modelo: Node3D, color: Color) -> void:
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture, color)
		if m.name in ["papel", "ojos"]:
			var luz := StandardMaterial3D.new()
			luz.albedo_texture = original.albedo_texture
			luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			luz.albedo_color = Color(1.25, 1.1, 0.85)
			m.material_override = luz
		if m.name != "ojos":
			EstiloComic.agregar_tinta_animada(m, 2.0, 11.0)
