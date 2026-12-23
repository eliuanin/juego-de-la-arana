extends SceneTree
## Comprueba el modelo del sapo: huesos, animaciones, pies quietos y manos que llegan al tambor.
## godot --headless --path juego --script res://jefes/sapo/pruebas/probar_modelo_sapo.gd

## Animación -> duración y momento del golpe, en segundos, y manos que pegan.
const ANIMACIONES := {
	"reposo": [3.0, -1.0, []],
	"golpe_tambor": [2.2, 1.0, ["mano_L"]],
	"golpe_doble": [86.0 / 30.0, 1.4, ["mano_L", "mano_R"]],
}
const PASO := 1.0 / 60.0

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _probar() -> void:
	var sapo: Node3D = load("res://jefes/sapo/sapo.glb").instantiate()
	root.add_child(sapo)
	await process_frame
	var sk: Skeleton3D = sapo.find_children("*", "Skeleton3D", true, false)[0]
	var an: AnimationPlayer = sapo.find_children("*", "AnimationPlayer", true, false)[0]
	an.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var caja := AABB()
	for m: MeshInstance3D in sapo.find_children("*", "MeshInstance3D", true, false):
		caja = caja.merge(m.get_aabb())
	print("tamaño ", caja, "  huesos ", sk.get_bone_count(), "  animaciones ", an.get_animation_list())
	_comprobar(absf(caja.position.y) < 0.1 and caja.size.y > 5.0 and caja.size.y < 6.5, "apoyado en el piso y de unas 5,6 de alto")
	for nombre: String in ANIMACIONES:
		if not an.has_animation(nombre):
			_comprobar(false, "falta la animación " + nombre)
			continue
		var datos: Array = ANIMACIONES[nombre]
		_comprobar(absf(an.get_animation(nombre).length - datos[0]) < 0.04, "%s dura %.2f s" % [nombre, an.get_animation(nombre).length])
		an.play(nombre)
		var pie := 0.0
		var bajo := {"mano_L": [INF, 0.0], "mano_R": [INF, 0.0]}
		var t := 0.0
		while t <= datos[0]:
			an.seek(t, true)
			for s: String in ["L", "R"]:
				var b := sk.find_bone("pie_" + s)
				pie = maxf(pie, sk.get_bone_global_pose(b).origin.distance_to(sk.get_bone_global_rest(b).origin))
				var alto := sk.get_bone_global_pose(sk.find_bone("mano_" + s)).origin.y
				if t > 0.6 and alto < bajo["mano_" + s][0] - 0.002:
					bajo["mano_" + s] = [alto, t]
			t += PASO
		_comprobar(pie < 0.02, "%s: los pies no se mueven (%.3f)" % [nombre, pie])
		for mano: String in datos[2]:
			_comprobar(absf(bajo[mano][1] - datos[1]) < 0.05, "%s: %s pega a los %.2f s" % [nombre, mano, bajo[mano][1]])
		if nombre == "reposo":
			_comprobar(_salto(sk, an, datos[0]) < 0.005, "reposo cierra el bucle sin salto")
	print("FALLAS: ", fallas)
	quit(fallas)


func _salto(sk: Skeleton3D, an: AnimationPlayer, largo: float) -> float:
	an.seek(0.0, true)
	var antes: Array[Vector3] = []
	for b in sk.get_bone_count():
		antes.append(sk.get_bone_global_pose(b).origin)
	an.seek(largo, true)
	var peor := 0.0
	for b in sk.get_bone_count():
		peor = maxf(peor, antes[b].distance_to(sk.get_bone_global_pose(b).origin))
	return peor
