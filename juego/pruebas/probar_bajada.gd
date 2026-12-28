extends SceneTree
## La araña baja del techo por su hilo al empezar cada pelea: la primera vez, salteada con Enter, y la corta de cuando se empieza de nuevo.
## godot --headless --path juego --fixed-fps 60 --script res://pruebas/probar_bajada.gd -- [escorpion|sapo|mantis|gekko|serpiente]

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(bien: bool, texto: String) -> void:
	print(("bien   " if bien else "FALLA  ") + texto)
	fallas += int(not bien)


func _empezar(jefe: String, otra_vez := false) -> void:
	load("res://terrarios/pelea.gd")._de_nuevo = otra_vez
	change_scene_to_file("res://terrarios/pelea_%s.tscn" % jefe)
	await scene_changed
	await process_frame
	await physics_frame


func _lista(como: String, donde: Vector3) -> void:
	var a: Arana = current_scene.arana
	_ver(a.is_physics_processing() and not a.patas.colgando and not a.telarana.por_la_cola, como + ": ya no cuelga")
	_ver(a.global_position.distance_to(donde) < 0.4 and not a.en_aire, como + ": parada en su lugar")
	_ver(a.patas.global_position.distance_to(a.global_position) < 0.6, como + ": el dibujo está con ella")
	_ver(a.vida.actual == a.vida.maxima, como + ": entera")


func _probar() -> void:
	var pide := OS.get_cmdline_user_args()
	for jefe: String in (pide if pide else PackedStringArray(["escorpion", "sapo", "mantis", "gekko", "serpiente"])):
		await _empezar(jefe)
		var e := current_scene
		var a: Arana = e.arana
		var b: BajadaArana = e.bajada
		var donde := a.global_position
		var arriba := a.patas.global_position.y
		_ver(arriba > Terrario.INTERIOR.size.y * 0.7, "%s: empieza en el techo (%.1f)" % [jefe, arriba])
		_ver(not e.jefe.visible and not e.jefe.can_process() and not a.controlada, jefe + ": el jefe espera escondido")
		var llego := [false]
		b.llego.connect(func() -> void: llego[0] = true)
		var dura := 0.0
		var bajo := INF
		var peor := 0.0
		var hilo := 0.0
		while not llego[0] and dura < 10.0:
			await physics_frame
			dura += 1.0 / Engine.physics_ticks_per_second
			bajo = minf(bajo, a.patas.global_position.y - donde.y)
			if a.patas.colgando:
				for p in a.patas.patas:
					peor = maxf(peor, donde.y - p.pos.y)
				if a.telarana._enganche:
					hilo = maxf(hilo, a.telarana._boca().distance_to(b._techo + (a.telarana._boca() - b._techo).normalized() * a.patas.hilo))
		_ver(llego[0] and dura > 4.0 and dura < 6.0, "%s: dura %.1f s" % [jefe, dura])
		_ver(bajo > -0.1 and peor < 0.15, "%s: no se mete en el piso (%.2f, %.2f)" % [jefe, bajo, peor])
		_ver(hilo < 0.4, "%s: el hilo le sale de la cola (%.2f)" % [jefe, hilo])
		_ver(e.jefe.visible and e.jefe.can_process() and e.jefe.process_mode == Node.PROCESS_MODE_INHERIT, jefe + ": aparece el jefe")
		if jefe != "serpiente":  # la de ella sigue sin que la araña se maneje
			_ver(a.controlada and e.get_node("Textos").visible and a.get_node("Pantalla").visible, jefe + ": se maneja, y vuelven las barras")
		_lista(jefe, donde)
		var se_presento := [false]
		e.jefe.se_presento.connect(func() -> void: se_presento[0] = true)
		for i in 16 * Engine.physics_ticks_per_second:
			await physics_frame
			if se_presento[0]:
				break
		_ver(se_presento[0], jefe + ": el jefe hace su entrada")

		await _empezar(jefe)
		a = current_scene.arana
		donde = a.global_position
		for i in Engine.physics_ticks_per_second:
			await physics_frame
		for apretada: bool in [true, false]:
			var t := InputEventKey.new()
			t.physical_keycode = KEY_ENTER
			t.pressed = apretada
			Input.parse_input_event(t)
			await process_frame
			await physics_frame
		await physics_frame
		_ver(not is_instance_valid(current_scene.bajada) and current_scene.jefe.visible, jefe + " salteada: pasa al jefe")
		_lista(jefe + " salteada", donde)

		await _empezar(jefe, true)
		a = current_scene.arana
		donde = a.global_position
		_ver(current_scene.jefe.visible and a.patas.colgando, jefe + " corta: el jefe ya está")
		dura = 0.0
		while is_instance_valid(current_scene.bajada) and dura < 5.0:
			await physics_frame
			dura += 1.0 / Engine.physics_ticks_per_second
		_ver(dura < 1.2 and a.controlada, "%s corta: dura %.2f s" % [jefe, dura])
		_lista(jefe + " corta", donde)
	print("FALLAS: %d" % fallas)
	quit(fallas)
