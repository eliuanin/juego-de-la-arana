extends SceneTree
## Comprueba el modelo de la mantis: mallas, huesos, tamaño, y que en reposo los pies no se muevan.
## godot --headless --path juego --script res://jefes/mantis/pruebas/probar_modelo_mantis.gd

const MATERIALES := ["cuerpo", "patas", "ojos", "kimono", "faja"]
const HUESOS := ["cabeza", "coxa_L", "femur_L", "hoja_L", "manga2_L", "falda2", "cola3", "abdomen_3", "pieM_L", "pieT_R"]

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _probar() -> void:
	var mantis: Node3D = load("res://jefes/mantis/mantis.glb").instantiate()
	root.add_child(mantis)
	await process_frame
	var sk: Skeleton3D = mantis.find_children("*", "Skeleton3D", true, false)[0]
	var an: AnimationPlayer = mantis.find_children("*", "AnimationPlayer", true, false)[0]
	an.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var caja := AABB()
	var nombres := []
	for m: MeshInstance3D in mantis.find_children("*", "MeshInstance3D", true, false):
		caja = caja.merge(m.get_aabb())
		nombres.append(m.mesh.surface_get_material(0).resource_name)
		_comprobar(m.mesh.get_surface_count() == 1 and m.skin != null, "%s: una superficie y con huesos" % m.name)
	print("tamaño ", caja, "  huesos ", sk.get_bone_count())
	for n: String in MATERIALES:
		_comprobar(n in nombres, "está la malla " + n)
	for n: String in HUESOS:
		_comprobar(sk.find_bone(n) >= 0, "está el hueso " + n)
	_comprobar(absf(caja.position.y) < 0.1 and caja.end.y > 3.3 and caja.end.y < 4.0, "apoyada en el piso, unas 3,6 de alto con antenas: casi como la araña")
	_comprobar(an.has_animation("reposo") and absf(an.get_animation("reposo").length - 5.0) < 0.05, "reposo dura 5 s")
	an.play("reposo")
	var pies := ["pieM_L", "pieM_R", "pieT_L", "pieT_R"]
	var corre := 0.0
	var cabeza := AABB(sk.get_bone_global_pose(sk.find_bone("hoja_L")).origin, Vector3.ZERO)
	var primera := []
	for i in 51:
		an.seek(i * 0.1, true)
		for p: String in pies:
			var b := sk.find_bone(p)
			corre = maxf(corre, sk.get_bone_global_pose(b).origin.distance_to(sk.get_bone_global_rest(b).origin))
		cabeza = cabeza.expand(sk.get_bone_global_pose(sk.find_bone("hoja_L")).origin)
		var pose := range(sk.get_bone_count()).map(func(b: int) -> Quaternion: return sk.get_bone_pose_rotation(b))
		if i == 0:
			primera = pose
		elif i == 50:
			var salto := 0.0
			for b in pose.size():
				salto = maxf(salto, primera[b].angle_to(pose[b]))
			_comprobar(salto < 0.01, "el reposo termina donde empieza")
	_comprobar(corre < 0.01, "los pies quietos (%.4f)" % corre)
	_comprobar(cabeza.size.length() > 0.05, "las patas de adelante se mueven (%.2f)" % cabeza.size.length())
	print("FALLAS: %d" % fallas)
	quit(fallas)
