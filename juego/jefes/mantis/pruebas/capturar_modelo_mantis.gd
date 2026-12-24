extends SceneTree
## Capturas de la mantis con el estilo cómic del juego, desde varios lados.
## godot --path juego --resolution 1200x1100 --script res://jefes/mantis/pruebas/capturar_modelo_mantis.gd -- CARPETA

## Nombre, desde dónde se mira, a qué punto, y ángulo de la cámara.
const VISTAS := [
	["frente", Vector3(0, 5.0, 19), Vector3(0, 4.4, 0), 34.0],
	["tres_cuartos", Vector3(11, 6.0, 15), Vector3(0, 4.2, -0.6), 34.0],
	["costado", Vector3(19, 5.0, 0), Vector3(0, 4.2, -0.9), 34.0],
	["atras", Vector3(-9, 7.5, -17), Vector3(0, 4.0, -1.0), 34.0],
	["cara", Vector3(1.6, 5.3, 9.5), Vector3(0, 6.2, 0.9), 26.0],
	["tamano", Vector3(20, 6.0, 13), Vector3(0, 3.6, 4.0), 42.0],
	["abierta", Vector3(11, 6.0, 15), Vector3(0, 4.6, 0.4), 38.0],
]
## Giros para abrir las patas de adelante: prueba que el esqueleto las lleva bien.
const ABIERTA := {"coxa": -0.5, "femur": 0.55, "hoja": -1.9}


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _capturar(destino: String) -> void:
	var mantis: Node3D = load("res://jefes/mantis/mantis.glb").instantiate()
	_vestir(mantis)
	var arana: Node3D = load("res://arana/modelos/arana.glb").instantiate()
	_vestir(arana)
	arana.position = Vector3(0, 0, 8.5)
	arana.rotation.y = PI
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
	sol.look_at_from_position(Vector3(5, 9, 8), Vector3.ZERO)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(80, 80)
	piso.material_override = EstiloComic.pintura(null, Color("8fa38d"))
	root.add_child(piso)
	var cam := Camera3D.new()
	root.add_child(cam)
	var sk: Skeleton3D = mantis.find_children("*", "Skeleton3D", true, false)[0]
	var an: AnimationPlayer = mantis.find_children("*", "AnimationPlayer", true, false)[0]
	an.play("reposo")
	an.seek(0.0, true)
	an.pause()
	for v: Array in VISTAS:
		arana.visible = v[0] == "tamano"
		if v[0] == "abierta":
			for hueso: String in ABIERTA:
				for lado: String in ["_L", "_R"]:
					_girar(sk, sk.find_bone(hueso + lado), ABIERTA[hueso])
		cam.fov = v[3]
		cam.look_at_from_position(v[1], v[2])
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(destino.path_join("mantis_%s.png" % v[0]))
	quit()


func _vestir(modelo: Node3D) -> void:
	root.add_child(modelo)
	for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture)
		EstiloComic.agregar_tinta_animada(m, 2.4, 14.0)


## Gira un hueso sobre el eje de costado del modelo, sin mover su nacimiento.
func _girar(sk: Skeleton3D, hueso: int, angulo: float) -> void:
	var g := sk.get_bone_global_rest(hueso).basis.get_rotation_quaternion()
	var q := g.inverse() * Quaternion(Vector3.RIGHT, angulo) * g
	sk.set_bone_pose_rotation(hueso, sk.get_bone_pose_rotation(hueso) * q)
