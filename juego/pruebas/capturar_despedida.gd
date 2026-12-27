extends SceneTree
## Filma cómo muere un jefe y la cámara que sale del terrario, con la cámara del juego.
## godot --path juego --fixed-fps 30 --write-movie SALIDA.avi --script res://pruebas/capturar_despedida.gd -- [sapo|mantis|escorpion|gekko] [crias=2] [desde=x,z] [araña=x,z]
## Con "fotos=CARPETA:1,2.5,4" en vez de filmar guarda una foto en cada uno de esos segundos.

const FASE_FINAL := {"mantis": 0.45, "escorpion": 0.3, "sapo": 0.4, "gekko": 0.4}


func _initialize() -> void:
	_filmar()


func _esperar(segundos: float) -> void:
	for i in roundi(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _lugar(texto: String) -> Vector3:
	var p := texto.split_floats(",")
	return Vector3(p[0], 0, p[1])


func _filmar() -> void:
	var cual := "sapo"
	var fotos := PackedStringArray()
	var crias := 0
	var suyo := Vector3.INF
	var de_ella := Vector3.INF
	for p in OS.get_cmdline_user_args():
		if FASE_FINAL.has(p):
			cual = p
		elif p.begins_with("fotos="):
			fotos = p.trim_prefix("fotos=").split(":")
		elif p.begins_with("crias="):
			crias = int(p.trim_prefix("crias="))
		elif p.begins_with("desde="):
			suyo = _lugar(p.trim_prefix("desde="))
		elif p.begins_with("arana="):
			de_ella = _lugar(p.trim_prefix("arana="))
	RenderingServer.render_loop_enabled = false  # va con --fixed-fps
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(e)
	var arana: Arana = e.get_node("Arana")
	var jefe: Node3D = e.get_node(cual.capitalize())
	jefe.ataca = false
	arana.controlada = false
	await _esperar(3.0)
	e.con_despedida = true
	if suyo.is_finite():
		jefe.global_position = suyo
	if de_ella.is_finite():
		arana.colocar(de_ella)
	jefe.vida.actual = jefe.vida.maxima * FASE_FINAL[cual]
	if cual == "mantis":
		jefe._transformarse()
		await _esperar(9.0)
	elif cual == "escorpion":
		jefe.fase = 2
		jefe._fase_tres()
		await _esperar(6.0)
		var vivas: Array = jefe.crias.duplicate()
		for i in range(crias, vivas.size()):
			vivas[i].vida.recibir(Golpe.new(10.0))
		await _esperar(1.0)
	elif cual == "gekko":
		while jefe.fase == 1:
			await physics_frame
		jefe.se_mueve = false
		jefe._poner(jefe.sobre(suyo if suyo.is_finite() else Vector3(2, 0, 0), Vector3.UP), Vector3.UP, Vector3.BACK)
		jefe._pasar("ronda", 99.0)
	if suyo.is_finite():
		jefe.global_position = suyo
	if de_ella.is_finite():
		arana.colocar(de_ella)
	(root.get_camera_3d() as CamaraArana).fijar(jefe)
	await _esperar(1.0)
	RenderingServer.render_loop_enabled = fotos.is_empty()
	if fotos.is_empty():
		await _esperar(0.6)
	jefe.vida.inmortal = false
	jefe.vida.defensa = Callable()
	jefe.vida.recibir(Golpe.new(9999.0, 1.0, arana))
	if fotos.is_empty():
		while is_instance_valid(e.despedida):
			await physics_frame
		await _esperar(1.8)
		quit()
		return
	var va := 0.0
	for s in fotos[1].split_floats(","):
		await _esperar(s - va)
		va = s
		RenderingServer.render_loop_enabled = true
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(fotos[0].path_join("%s_%05.1f.png" % [cual, s]))
		RenderingServer.render_loop_enabled = false
	quit()
