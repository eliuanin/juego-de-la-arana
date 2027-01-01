extends SceneTree
## Los dos peces entran enteros al juego: mallas, huesos, movimientos, que no se hundan, el rojo de las agallas y el cambio de lado.
## godot --headless --path juego --script res://jefes/suigetsu/pruebas/probar_modelo_suigetsu.gd

const MALLAS := ["cuerpo", "ojos", "agallas", "branquias", "aletas", "adorno"]
const HUESOS := ["raiz", "centro", "cola4", "cabeza", "mandibula", "agalla_L", "branquia_R", "dorsal1c", "falda3b", "manga2b_L", "cinta1e_R"]
const TOPE_TRIANGULOS := 60000

var fallas := 0


func _initialize() -> void:
	_todo()


func _todo() -> void:
	var escena: Variant = load("res://jefes/suigetsu/ver_suigetsu.tscn").instantiate()
	root.add_child(escena)
	await process_frame
	for pez: ModeloSuigetsu in [escena.getsu, escena.sui]:
		var negro: bool = pez == escena.sui
		var quien := String(pez.name)
		var triangulos := 0
		for n: String in MALLAS + (["abanico"] if negro else []):
			_ver("%s: malla %s" % [quien, n], pez._mallas.has(n))
			if pez._mallas.has(n):
				triangulos += pez.malla(n).mesh.surface_get_array_index_len(0) / 3
		_ver("%s: %d triángulos" % [quien, triangulos], triangulos < TOPE_TRIANGULOS)
		for n: String in HUESOS + (["vara13b", "corona"] if negro else ["cola6c", "halo"]):
			_ver("%s: hueso %s" % [quien, n], pez.esqueleto.find_bone(n) >= 0)
		for a: String in ["reposo", "nada", "agallas", "giro"] + (["abanico"] if negro else []):
			_ver("%s: movimiento %s" % [quien, a], pez.tiene(a))
			if not pez.tiene(a):
				continue
			pez.animador.play(a, 0.0)
			var bajo := INF
			for i in 30:
				pez.animador.seek(pez.animador.get_animation(a).length * i / 30.0, true)
				for h in pez.esqueleto.get_bone_count():
					bajo = minf(bajo, pez.esqueleto.get_bone_global_pose(h).origin.y)
			_ver("%s: %s no se hunde (%.2f)" % [quien, a, bajo], bajo > 0.0)
		pez.en_guardia(0.0)
	await _esperar(0.3)
	_ver("en guardia no hay rojo", escena.getsu.abiertas < 0.01 and escena.sui.abiertas < 0.01)
	escena._los_dos("agallas")
	await _esperar(1.2)
	_ver("con las agallas abiertas, rojo", escena.getsu.abiertas > 0.95 and escena.sui.abiertas > 0.95)
	await _esperar(2.2)
	_ver("vuelve a la guardia sin rojo", escena.getsu.animador.current_animation == "reposo" and escena.getsu.abiertas < 0.01)
	escena.cambiar()
	await _esperar(3.3)
	_ver("cambian de lado", escena.arriba == escena.sui and escena.sui.scale.y > 0.0 and escena.getsu.scale.y < 0.0 and absf(escena.sui.position.y) < 0.01)
	print("FALLAS: ", fallas)
	quit(fallas)


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _ver(que: String, bien: bool) -> void:
	print("ok   " if bien else "MAL  ", que)
	fallas += 0 if bien else 1
