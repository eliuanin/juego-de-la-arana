extends SceneTree
## Fotos de Kuroyama con el estilo del juego, sin importarlo: lee el .glb directo.
## godot --path juego --resolution 1000x1000 --script /ruta/capturar_kuroyama.gd -- kuroyama.glb CARPETA vista[:animación:segundo[:delantal]] ...

const VISTAS := {  # desde dónde, hacia dónde, lente
	"tres": [Vector3(7.2, 6.0, 17.5), Vector3(-0.3, 4.9, 0), 36.0],
	"frente": [Vector3(0, 5.0, 17.5), Vector3(0, 4.8, 0), 36.0],
	"costado": [Vector3(18, 5.0, 1.0), Vector3(0, 4.8, 0.3), 36.0],
	"atras": [Vector3(-7.5, 7.2, -14.5), Vector3(0, 4.3, 0), 36.0],
	"cara": [Vector3(2.6, 6.1, 8.6), Vector3(0.0, 5.7, 1.8), 34.0],
	"ropa": [Vector3(1.2, 2.6, 9.5), Vector3(0, 1.9, 1.5), 34.0],
	"abanico": [Vector3(-4.6, 7.2, 9.0), Vector3(-3.7, 7.0, 2.2), 36.0],
	"arana": [Vector3(9.0, 6.0, 16.5), Vector3(1.4, 4.2, 0), 40.0],
}


func _initialize() -> void:
	_todo(OS.get_cmdline_user_args())


func _todo(a: PackedStringArray) -> void:
	var jefe := _leer(a[0])
	var an: AnimationPlayer = jefe.find_children("*", "AnimationPlayer", true, false)[0]
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("cdb892")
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
	piso.mesh.size = Vector2(120, 120)
	piso.material_override = EstiloComic.pintura(null, Color("b98f5c"))
	root.add_child(piso)
	var cam := Camera3D.new()
	root.add_child(cam)
	var arana: Node3D
	for pedido: String in a.slice(2):
		var p := pedido.split(":")
		an.play(p[1] if p.size() > 1 else "reposo")
		an.seek(p[2].to_float() if p.size() > 2 else 0.5, true)
		an.pause()
		for m: MeshInstance3D in jefe.find_children("*", "MeshInstance3D", true, false):
			if m.name.begins_with("delantal"):
				m.visible = p.size() > 3
			elif m.name.begins_with("flecos"):
				m.visible = p.size() < 4
		var esq: Skeleton3D = jefe.find_children("*", "Skeleton3D", true, false)[0]
		for i in range(1, 6):  # con el delantal, los papeles del cordón van más chicos para no taparlo
			esq.set_bone_pose_scale(esq.find_bone("papel%da" % i), Vector3.ONE * (0.55 if p.size() > 3 else 1.0))
		if p[0] == "arana" and not arana:
			arana = load("res://arana/modelos/arana.glb").instantiate()
			root.add_child(arana)
			arana.position = Vector3(5.2, 0, 5.0)
			arana.rotation.y = PI * 1.2
			_vestir(arana)
		cam.fov = VISTAS[p[0]][2]
		cam.look_at_from_position(VISTAS[p[0]][0], VISTAS[p[0]][1])
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[1].path_join(pedido.replace(":", "_") + ".png"))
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
	const BRILLO := {"cuerpo": 0.5, "elitros": 0.4, "gunbai": 0.35, "vientre": 0.12}
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture, Color.WHITE, BRILLO.get(String(m.name), 0.0), 0.93)
		if m.name != "ojos":
			EstiloComic.agregar_tinta_animada(m, 2.4, 14.0)
