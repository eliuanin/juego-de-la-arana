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
	_probar_ataques(AtaquesMantis.FASE1, sk, an, sk, an, "hoja_", ModeloMantis.LARGO_HOJA)
	var hoces: Node3D = load("res://jefes/mantis/hoces.glb").instantiate()
	root.add_child(hoces)
	var vuelan: AnimationPlayer = hoces.find_children("*", "AnimationPlayer", true, false)[0]
	vuelan.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_probar_ataques(AtaquesMantis.FASE2, sk, an, hoces.find_children("*", "Skeleton3D", true, false)[0], vuelan, "hoz4_", ModeloMantis.LARGO_HOZ)
	mantis.free()
	hoces.free()
	for toma: Array in [["de frente", Vector3(0, 0, 2.5), 0.0], ["para atrás", Vector3(0, 0, -2.5), 0.0], ["en ronda", Vector3(3.5, 0, 0), -0.51], ["girando", Vector3.ZERO, 1.8]]:
		await _probar_caminar(toma[0], toma[1], toma[2])
	print("FALLAS: %d" % fallas)
	quit(fallas)


## Que los pies apoyados no patinen, que nunca queden menos de dos en el piso y que el pie caiga adelante del cuerpo.
func _probar_caminar(como: String, rumbo: Vector3, gira: float) -> void:
	var jefe: Node3D = load("res://jefes/mantis/mantis.tscn").instantiate()
	jefe.set_physics_process(false)
	root.add_child(jefe)
	await process_frame
	var m: ModeloMantis = jefe.modelo
	m.set_process(false)
	var antes: Array[Vector3] = []
	var patina := 0.0
	var menos := 4
	var adelante := 0.0
	var atras := 0.0
	var pasos := 0
	for i in 360:
		jefe.rotate_y(gira / 60.0)
		var v := jefe.global_basis * rumbo
		jefe.position += v / 60.0
		m.velocidad = v
		var apoyados := m._pies.map(func(p: ModeloMantis.Pie) -> bool: return p.paso < 0.0)
		m._process(1.0 / 60.0)
		if i > 60:
			var en_piso := 0
			for k in 4:
				var p: ModeloMantis.Pie = m._pies[k]
				if p.paso >= 0.0:
					pasos += int(apoyados[k])
					continue
				en_piso += 1
				if apoyados[k]:
					patina = maxf(patina, p.lugar.distance_to(antes[k]))
				var d := (p.lugar - m.global_transform * p.casa).dot(v.normalized())
				adelante = maxf(adelante, d)
				atras = maxf(atras, -d)
			menos = mini(menos, en_piso)
		antes.assign(m._pies.map(func(p: ModeloMantis.Pie) -> Vector3: return p.lugar))
	_comprobar(patina < 0.01, "%s: los pies apoyados no patinan (%.3f por cuadro)" % [como, patina])
	_comprobar(menos >= 2 and pasos >= 12, "%s: siempre dos en el piso (%d), %d pasos en 5 s" % [como, menos, pasos])
	if rumbo != Vector3.ZERO:
		_comprobar(absf(adelante - atras) < 0.3 and adelante > 0.3, "%s: pisa adelante y termina atrás (%.2f y %.2f)" % [como, adelante, atras])
	jefe.free()


## Que cada ataque de ataques_mantis.gd tenga su animación, que la hoja vaya más rápido justo cuando pega, y que los pies no patinen.
## "armas" es el esqueleto que lleva las hojas: el del cuerpo o, en la fase 2, el de las hoces.
func _probar_ataques(lista: Dictionary, sk: Skeleton3D, an: AnimationPlayer, armas: Skeleton3D, las_mueve: AnimationPlayer, hueso: String, largo: float) -> void:
	for ataque: String in lista:
		var a: Dictionary = lista[ataque]
		var nombre: String = a.get("anima", ataque)
		if not an.has_animation(nombre) or not las_mueve.has_animation(nombre):
			_comprobar(false, "está la animación " + nombre)
			continue
		an.play(nombre)
		var dura := an.get_animation(nombre).length
		var corre := 0.0
		for i in int(dura * 30.0):
			an.seek(i / 30.0, true)
			for p: String in ["pieM_L", "pieM_R", "pieT_L", "pieT_R"]:
				var b := sk.find_bone(p)
				corre = maxf(corre, sk.get_bone_global_pose(b).origin.distance_to(sk.get_bone_global_rest(b).origin))
		_comprobar(corre < 0.25, "%s: dura %.1f s y los pies quedan en su lugar (%.2f)" % [nombre, dura, corre])
		las_mueve.play(nombre)
		_comprobar(is_equal_approx(las_mueve.get_animation(nombre).length, dura), nombre + ": el cuerpo y las hojas duran lo mismo")
		for g: Array in a.golpes:
			for lado: String in g[1]:
				var pega := _rapidez(armas, las_mueve, hueso + lado, largo, g[0] - 0.05)
				_comprobar(pega > 6.0, "%s: la hoja %s corta a los %.2f s (%.0f m/s)" % [nombre, lado, g[0], pega])


func _rapidez(sk: Skeleton3D, an: AnimationPlayer, hueso: String, largo: float, cuando: float) -> float:
	var b := sk.find_bone(hueso)
	var donde := []
	for t: float in [cuando - 0.03, cuando + 0.03]:
		an.seek(t, true)
		var g := sk.get_bone_global_pose(b)
		donde.append(g.origin + g.basis.y.normalized() * largo)
	return donde[0].distance_to(donde[1]) / 0.06
