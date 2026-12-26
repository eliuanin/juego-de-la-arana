extends SceneTree
## Comprueba el modelo del sapo: huesos, animaciones, pies quietos y manos que llegan al tambor.
## godot --headless --path juego --script res://jefes/sapo/pruebas/probar_modelo_sapo.gd

## Animación -> duración y momento del golpe, en segundos, y manos que pegan.
const ANIMACIONES := {
	"reposo": [6.0, -1.0, []],
	"golpe_tambor": [2.2, 1.0, ["mano_L"]],
	"golpe_tambor_R": [2.2, 1.0, ["mano_R"]],
	"manotazo": [50.0 / 30.0, 0.7, ["mano_L"]],
	"manotazo_R": [50.0 / 30.0, 0.7, ["mano_R"]],
	"golpe_doble": [86.0 / 30.0, 1.4, ["mano_L", "mano_R"]],
}
## Las que siguen un tiempo de la pelea: tienen que durar lo mismo, o el cuerpo va por un lado y el ataque por otro.
const TIEMPOS := {
	"salto_carga": Sapo.SALTO_AVISO, "salto_vuelo": Sapo.SALTO_VUELO, "inflar": Sapo.INFLAR_AVISO,
	"manotazo": Sapo.MANOTAZO_DURA, "manotazo_R": Sapo.MANOTAZO_DURA,
	"desinflar": Sapo.DESCANSO.inflar, "reverencia": Sapo.ARRANQUE, "saludo": Sapo.SALUDO,
}
const BUCLES := ["reposo", "girar", "lengua_tira", "mareado", "inflado"]
## Una termina donde empieza la otra.
const SEGUIDAS := [["salto_carga", "salto_vuelo"], ["salto_vuelo", "salto_cae"], ["inflar", "inflado"], ["inflado", "desinflar"],
	["postura_rota", "mareado"], ["escupe", "mareado"]]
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
				if t > 0.6 and alto < bajo["mano_" + s][0] - 0.01:
					bajo["mano_" + s] = [alto, t]
			t += PASO
		_comprobar(pie < 0.02, "%s: los pies no se mueven (%.3f)" % [nombre, pie])
		for mano: String in datos[2]:
			_comprobar(absf(bajo[mano][1] - datos[1]) < 0.05, "%s: %s pega a los %.2f s" % [nombre, mano, bajo[mano][1]])
	for nombre: String in TIEMPOS:
		var dura := an.get_animation(nombre).length
		_comprobar(absf(dura - TIEMPOS[nombre]) < 0.04, "%s dura lo que en la pelea (%.2f y %.2f s)" % [nombre, dura, TIEMPOS[nombre]])
	for nombre: String in BUCLES:
		var peor := _distancia(_pose(sk, an, nombre, 0.0), _pose(sk, an, nombre, 1.0))
		_comprobar(peor < 0.005, "%s cierra el bucle sin salto (%.3f)" % [nombre, peor])
	for par: Array in SEGUIDAS:
		var peor := _distancia(_pose(sk, an, par[0], 1.0), _pose(sk, an, par[1], 0.0))
		_comprobar(peor < 0.35, "%s sigue en %s sin salto (%.3f)" % [par[0], par[1], peor])
	print("FALLAS: ", fallas)
	quit(fallas)


## Dónde está cada hueso en una parte (0 a 1) de la animación.
func _pose(sk: Skeleton3D, an: AnimationPlayer, nombre: String, parte: float) -> Array[Vector3]:
	an.play(nombre)
	an.seek(an.get_animation(nombre).length * parte, true)
	var sale: Array[Vector3] = []
	for b in sk.get_bone_count():
		sale.append(sk.get_bone_global_pose(b).origin)
	return sale


func _distancia(a: Array[Vector3], b: Array[Vector3]) -> float:
	var peor := 0.0
	for i in a.size():
		peor = maxf(peor, a[i].distance_to(b[i]))
	return peor
