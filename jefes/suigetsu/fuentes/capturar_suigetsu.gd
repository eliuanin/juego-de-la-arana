extends SceneTree
## Fotos de los peces con el estilo del juego, sin importarlos: lee el .glb directo.
## godot --path juego --resolution 1000x800 --script /ruta/capturar_suigetsu.gd -- pez.glb CARPETA vista[:animación:segundo] ...

const VISTAS := {  # desde dónde, hacia dónde, lente
	"tres": [Vector3(16, 10.5, 23), Vector3(0, 7.2, -2), 38.0],
	"frente": [Vector3(0, 8.0, 28), Vector3(0, 7.2, 0), 36.0],
	"costado": [Vector3(30, 9.0, -2), Vector3(0, 7.4, -2), 38.0],
	"atras": [Vector3(-16, 13, -26), Vector3(0, 7, -2), 38.0],
	"arriba": [Vector3(0, 36, 4), Vector3(0, 6, -2), 38.0],
	"cara": [Vector3(5.5, 10.6, 14.5), Vector3(0.0, 10.0, 4.6), 34.0],
	"arana": [Vector3(16, 9, 26), Vector3(1, 6, 2), 42.0],
}


func _initialize() -> void:
	_todo(OS.get_cmdline_user_args())


func _todo(a: PackedStringArray) -> void:
	var doc := GLTFDocument.new()
	var est := GLTFState.new()
	doc.append_from_file(a[0], est)
	var pez: Node3D = doc.generate_scene(est)
	root.add_child(pez)
	for m: MeshInstance3D in pez.find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture, Color.WHITE, 0.4 if m.name in ["cuerpo", "agallas", "adorno"] else 0.0, 0.93)
		if m.name != "ojos":
			EstiloComic.agregar_tinta_animada(m, 2.4, 20.0)
	var an: AnimationPlayer = pez.find_children("*", "AnimationPlayer", true, false)[0]
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("3c5a86")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("8f93a8")
	root.add_child(amb)
	var sol := DirectionalLight3D.new()
	root.add_child(sol)
	sol.shadow_enabled = true
	sol.light_energy = 0.6
	sol.look_at_from_position(Vector3(5, 9, 7), Vector3.ZERO)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(160, 160)
	piso.material_override = EstiloComic.pintura(null, Color("2c4a78"))
	root.add_child(piso)
	var cam := Camera3D.new()
	root.add_child(cam)
	for pedido: String in a.slice(2):
		var p := pedido.split(":")
		an.play(p[1] if p.size() > 1 else "reposo")
		an.seek(p[2].to_float() if p.size() > 2 else 0.5, true)
		an.pause()
		if p[0] == "arana" and not root.has_node("arana"):
			var arana: Node3D = load("res://arana/modelos/arana.glb").instantiate()
			arana.name = "arana"
			root.add_child(arana)
			arana.position = Vector3(5.5, 0, 11)
			arana.rotation.y = PI * 1.2
		cam.fov = VISTAS[p[0]][2]
		cam.look_at_from_position(VISTAS[p[0]][0], VISTAS[p[0]][1])
		for i in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[1].path_join(pedido.replace(":", "_") + ".png"))
	quit()
