extends SceneTree
## Fotos de Yamori con el estilo del juego, sin importarlo: lee el .glb directo.
## godot --path juego --resolution 1600x1000 --script /ruta/jefes/gekko/fuentes/capturar_gekko.gd -- gekko.glb CARPETA vista vista...

const VISTAS := {  # desde dónde, hacia dónde, lente
	"frente": [Vector3(0.8, 2.6, 11.5), Vector3(0, 1.9, 0), 36.0],
	"tres": [Vector3(7.2, 3.6, 8.6), Vector3(0, 1.8, 0.2), 38.0],
	"costado": [Vector3(12.5, 2.6, -0.4), Vector3(0, 2.0, -0.4), 38.0],
	"atras": [Vector3(-6.0, 5.0, -9.6), Vector3(0, 1.6, 0), 38.0],
	"arriba": [Vector3(3.0, 11.0, 5.0), Vector3(0, 0.8, 0), 38.0],
	"cara": [Vector3(1.9, 1.9, 6.6), Vector3(0.1, 1.35, 2.6), 34.0],
	"farol": [Vector3(5.2, 5.2, 2.6), Vector3(0.1, 4.0, -2.6), 30.0],
	"arana": [Vector3(-11.5, 3.2, 6.5), Vector3(0.0, 1.9, 3.0), 42.0],
}


func _initialize() -> void:
	_todo(OS.get_cmdline_user_args())


func _todo(a: PackedStringArray) -> void:
	var gekko := _leer(a[0])
	var an: AnimationPlayer = gekko.find_children("*", "AnimationPlayer", true, false)[0]
	an.play("reposo")
	an.seek(0.5, true)
	an.pause()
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
	sol.look_at_from_position(Vector3(4, 9, 7), Vector3.ZERO)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(80, 80)
	piso.material_override = EstiloComic.pintura(null, Color("8fa38d"))
	root.add_child(piso)
	var cam := Camera3D.new()
	root.add_child(cam)
	var arana: Node3D
	for v: String in a.slice(2):
		if v.is_valid_float():  # un número: en qué segundo del reposo
			an.play()
			an.seek(v.to_float(), true)
			an.pause()
			continue
		if v == "arana" and not arana:
			arana = load("res://arana/modelos/arana.glb").instantiate()
			root.add_child(arana)
			arana.position = Vector3(0.0, 0, 7.6)
			arana.rotation.y = PI
			_vestir(arana)
		cam.fov = VISTAS[v][2]
		cam.look_at_from_position(VISTAS[v][0], VISTAS[v][1])
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[1].path_join(v + ".png"))
	quit()


func _leer(ruta: String) -> Node3D:
	var doc := GLTFDocument.new()
	var est := GLTFState.new()
	doc.append_from_file(ruta, est)
	var n: Node3D = doc.generate_scene(est)
	root.add_child(n)
	_vestir(n)
	return n


func _vestir(modelo: Node3D) -> void:
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture)
		if m.name == "papel":
			var luz := StandardMaterial3D.new()
			luz.albedo_texture = original.albedo_texture
			luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			luz.albedo_color = Color(1.25, 1.1, 0.85)
			m.material_override = luz
		if m.name != "ojos":
			EstiloComic.agregar_tinta_animada(m, 2.4, 9.0)
