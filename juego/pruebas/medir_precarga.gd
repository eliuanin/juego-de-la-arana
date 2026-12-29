extends SceneTree
## Hace cada ataque de un jefe y dice cuánto tardó el cuadro más lento y cuántos dibujos hubo que armar en el momento
## ("superficie" y "dibujando" tienen que dar cerca de 0 con la precarga). Necesita pantalla (no --headless).
## godot --path juego --fixed-fps 30 --script res://pruebas/medir_precarga.gd -- [sapo|escorpion|mantis|gekko|serpiente|kuroyama] [sin] [ataque ...]

func _initialize() -> void:
	_medir()


func _armados() -> Array:
	return [int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)),
			int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))]


func _ataques(cual: String, jefe: Node) -> Array:
	match cual:
		"sapo":
			return ["golpe_tambor", "golpe_doble", "grave", "doble", "manotazo", "redoble", "lengua", "salto"]
		"escorpion":
			return load("res://jefes/escorpion/ataques_escorpion.gd").LISTA.keys() + ["latigos", "embestida"]
		"mantis":
			return jefe.ATAQUES[0].keys() + jefe.ATAQUES[1].keys()
		"gekko":
			return load("res://jefes/gekko/ataques_gekko.gd").ELIGE.keys()
		"kuroyama":
			return load("res://jefes/kuroyama/ataques_kuroyama.gd").COMBOS.keys()
	return load("res://jefes/serpiente/ataques_kiyohime.gd").FASE1.keys()


func _medir() -> void:
	var pide := OS.get_cmdline_user_args()
	var cual := pide[0] if pide else "sapo"
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(e)
	await process_frame
	root.msaa_3d = Viewport.MSAA_DISABLED  # sin placa de video cada cuadro tarda: que dibuje poco
	root.scaling_3d_scale = 0.4
	var arana: Arana = e.get_node("Arana")
	var jefe: Node3D = e.jefe
	arana.controlada = false
	arana.vida.inmortal = true
	jefe.ataca = false
	e.get_node("CamaraArana").fijar(jefe)
	if not "sin" in pide:
		var precarga: GDScript = load("res://estilo/precarga.gd")
		precarga.apagada = false
		precarga.preparar(e, jefe, jefe.scene_file_path)
	for i in 30:
		await process_frame
	var solo := Array(pide.slice(1)).filter(func(p: String) -> bool: return p != "sin")
	for nombre: String in _ataques(cual, jefe):
		if cual == "kuroyama" and nombre == "arado":  # desde acá, los de la fase 2
			jefe.a_la_fase_2()
		if solo and not nombre in solo:
			continue
		arana.colocar(jefe.global_position + jefe.global_basis.z * 8.0)
		for i in 30:
			await process_frame
		var antes := _armados()
		if cual == "mantis":
			jefe._empezar_ataque(nombre)
		elif cual == "kuroyama":
			jefe._atacar(nombre)
		else:
			jefe.atacar(nombre)
		var peor := 0
		var suma := 0
		var previo := Time.get_ticks_usec()
		for i in 90:
			await process_frame
			var ahora := Time.get_ticks_usec()
			peor = maxi(peor, ahora - previo)
			suma += ahora - previo
			previo = ahora
		var d := _armados()
		print("%s %s: peor %d ms, medio %d ms, armados: superficie %d, dibujando %d" % [cual, nombre, peor / 1000, suma / 90000, d[0] - antes[0], d[1] - antes[1]])
	print("FIN ", cual)
	quit()
