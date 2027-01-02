extends SceneTree
## La tsuchigumo entra entera al juego: mallas, huesos, movimientos, que no se hunda, la katana clavada y el cambio de fase.
## godot --headless --path juego --script res://jefes/tsuchigumo/pruebas/probar_modelo_tsuchigumo.gd

const MALLAS := ["cuerpo", "pelos", "katana", "mascara_blanca", "mascara_negra", "ojos_blanca", "ojos_negra"]
const HUESOS := ["raiz", "torax", "abdomen", "cabeza", "sable", "quelicero_L", "colmillo_R", "pata1a_L", "pata1d_R", "pata4d_L", "palpoc_R"]
const TOPE_TRIANGULOS := 100000
## De la mano a la punta de la katana, y de la mano a donde está enterrada, sobre su hueso.
const PUNTA := (7.7 + 2.6) * 0.68
const ENTRADA := (7.7 - 0.15) * 0.68

var fallas := 0
var jefe: ModeloTsuchigumo


func _initialize() -> void:
	_todo()


func _todo() -> void:
	var escena: Variant = load("res://jefes/tsuchigumo/ver_tsuchigumo.tscn").instantiate()
	root.add_child(escena)
	await process_frame
	jefe = escena.jefe
	var triangulos := 0
	for n: String in MALLAS:
		_ver("malla " + n, jefe._mallas.has(n))
		if jefe._mallas.has(n):
			triangulos += jefe.malla(n).mesh.surface_get_array_index_len(0) / 3
	_ver("%d triángulos" % triangulos, triangulos < TOPE_TRIANGULOS)
	for n: String in HUESOS:
		_ver("hueso " + n, jefe.esqueleto.find_bone(n) >= 0)
	for a: String in ["reposo", "camina", "arranca", "guardia", "camina2", "tajo"]:
		_ver("movimiento " + a, jefe.tiene(a))
		if not jefe.tiene(a):
			continue
		jefe.animador.play(a, 0.0)
		var bajo := INF
		var punta := INF
		for i in 41:
			jefe.animador.seek(jefe.animador.get_animation(a).length * i / 40.0, true)
			for h in jefe.esqueleto.get_bone_count():
				bajo = minf(bajo, jefe.esqueleto.get_bone_global_pose(h).origin.y)
			punta = minf(punta, _sobre_katana(PUNTA).y)
		_ver("%s no hunde las patas (%.2f)" % [a, bajo], bajo > -0.05)
		_ver("%s no hunde la katana (%.2f)" % [a, punta], punta > 0.0)
	# clavada: el punto por donde entra no se despega del lomo aunque respire y camine
	for a: String in ["reposo", "camina"]:
		jefe.animador.play(a, 0.0)
		var corre := 0.0
		var primero := Vector3.ZERO
		for i in 20:
			jefe.animador.seek(jefe.animador.get_animation(a).length * i / 20.0, true)
			var lomo := jefe.esqueleto.get_bone_global_pose(jefe.esqueleto.find_bone("abdomen"))
			var donde := lomo.affine_inverse() * _sobre_katana(ENTRADA)
			if i == 0:
				primero = donde
			corre = maxf(corre, donde.distance_to(primero))
		_ver("%s: sigue clavada (%.3f)" % [a, corre], corre < 0.05)
	jefe.poner_fase(1)
	_ver("fase 1 con la máscara blanca", jefe.malla("mascara_blanca").visible and not jefe.malla("mascara_negra").visible)
	jefe.arrancar()
	await _esperar(4.2)
	_ver("después de arrancarla, fase 2 y máscara negra", jefe.fase == 2 and jefe.malla("mascara_negra").visible and not jefe.malla("mascara_blanca").visible)
	_ver("queda en guardia", jefe.animador.current_animation == "guardia")
	jefe.caminando = true
	_ver("camina con la katana", jefe.animador.current_animation == "camina2")
	jefe.caminando = false
	jefe.hacer("tajo")
	await _esperar(2.5)
	_ver("después del tajo vuelve a la guardia", jefe.animador.current_animation == "guardia")
	print("FALLAS: ", fallas)
	quit(fallas)


func _sobre_katana(cuanto: float) -> Vector3:
	var hueso := jefe.esqueleto.get_bone_global_pose(jefe.esqueleto.find_bone("sable"))
	return hueso.origin + hueso.basis.y * cuanto


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _ver(que: String, bien: bool) -> void:
	print("ok   " if bien else "MAL  ", que)
	fallas += 0 if bien else 1
