extends SceneTree
## El modelo entra entero al juego: mallas, huesos, animaciones, el cambio de ropa, y que no se hunda en el piso.
## godot --headless --path juego --script res://jefes/kuroyama/pruebas/probar_modelo_kuroyama.gd

const MALLAS := ["cuerpo", "elitros", "vientre", "ojos", "pelos", "faja", "soga", "papeles", "flecos", "delantal", "gunbai", "alas", "venas", "estela"]
const HUESOS := ["cadera", "panza", "pecho", "cabeza", "elitro_L", "muslo_R", "mano_R", "abanico", "borla2", "pano33", "papel5b", "ala2_L", "estela1_R", "zumbido"]
const PISO := -0.12

var fallas := 0


func _initialize() -> void:
	_todo()


func _todo() -> void:
	var escena: Node3D = load("res://jefes/kuroyama/ver_kuroyama.tscn").instantiate()
	root.add_child(escena)
	await process_frame
	var jefe: ModeloKuroyama = escena.get_node("Kuroyama")
	for n: String in MALLAS:
		_ver("malla " + n, jefe.malla(n) != null)
	for n: String in HUESOS:
		_ver("hueso " + n, jefe.esqueleto.find_bone(n) >= 0)
	_ver("arranca con flecos y sin delantal", jefe.malla("flecos").visible and not jefe.malla("delantal").visible)
	jefe.de_gala = true
	_ver("de gala cambia", jefe.malla("delantal").visible and not jefe.malla("flecos").visible)
	jefe.de_gala = false
	for a: String in ["reposo", "pisoton"]:
		jefe.animador.play(a, 0.0)
		var bajo := INF
		var pie := -INF
		var largo := jefe.animador.get_animation(a).length
		for i in 40:
			jefe.animador.seek(largo * i / 40.0, true)
			for n: String in ["pie_L", "pie_R", "garra_L", "garra_R", "fleco6", "punta2_L", "punta2_R"]:
				var h := jefe.esqueleto.get_bone_global_pose(jefe.esqueleto.find_bone(n)).origin.y
				bajo = minf(bajo, h)
				if n == "pie_R":
					pie = maxf(pie, h)
		_ver("%s no se hunde (%.2f)" % [a, bajo], bajo > PISO)
		if a == "pisoton":
			_ver("levanta la pierna (%.2f)" % pie, pie > 2.0)
	for a: String in ["arado", "volteada", "tren1", "ventarron", "peso_muerto", "caza", "revuelo", "todo", "cambio"]:
		jefe.animador.play(a, 0.0)
		var bajo := INF
		var largo := jefe.animador.get_animation(a).length
		for i in 60:
			jefe.animador.seek(largo * i / 60.0, true)
			for n: String in ["pie_L", "pie_R", "garra1_L", "garra1_R", "mano2_L", "mano2_R", "cabeza"]:
				bajo = minf(bajo, jefe.esqueleto.get_bone_global_pose(jefe.esqueleto.find_bone(n)).origin.y)
		_ver("%s no se hunde (%.2f)" % [a, bajo], bajo > PISO)
	print("FALLAS: ", fallas)
	quit(fallas)


func _ver(que: String, bien: bool) -> void:
	print("ok   " if bien else "MAL  ", que)
	fallas += 0 if bien else 1
