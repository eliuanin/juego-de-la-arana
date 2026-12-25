extends SceneTree
## Fotos de los golpes que rompen el piso, uno por jefe: justo al pegar y un rato después.
## godot --path juego --resolution 1280x720 --fixed-fps 60 --script res://pruebas/capturar_piso_roto.gd -- CARPETA

var escena: Node3D
var arana: Arana
var cam: Camera3D


func _initialize() -> void:
	_capturar()


func _pasar(cuadros: int) -> void:
	RenderingServer.render_loop_enabled = false  # sin placa de video cada cuadro tarda: se dibuja solo el de la foto
	for i in cuadros:
		await process_frame


func _foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:  # las partículas se acomodan recién al dibujar
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0].path_join(nombre + ".jpg"), 0.9)


func _abrir(jefe: String, desde: Vector3, mira: Vector3) -> Node3D:
	if escena:
		escena.free()
	escena = load("res://terrarios/pelea_%s.tscn" % jefe).instantiate()
	root.add_child(escena)
	arana = escena.get_node("Arana")
	arana.controlada = false
	cam = Camera3D.new()
	escena.add_child(cam)
	cam.fov = 55
	cam.look_at_from_position(desde, mira)
	cam.make_current()
	await _pasar(20)
	arana.vida.inmortal = true
	return escena.get_node(jefe.capitalize())


func _capturar() -> void:
	var esc := await _abrir("escorpion", Vector3(9, 7, 13), Vector3(0, 0.8, 5))
	esc.ataca = false
	esc.colocar(Vector3.ZERO, 0.0)
	arana.colocar(Vector3(-7, 0, 9))
	await _pasar(30)
	esc.atacar("aguijonazo")
	while PisoRoto.cuantas() == 0:
		await _pasar(1)
	await _pasar(8)
	await _foto("escorpion_1_aguijonazo")
	await _pasar(100)
	await _foto("escorpion_2_marca")
	esc._descansar()
	esc.fase = 2
	esc.objetivo = arana
	arana.colocar(Vector3(0, 0, 9))
	esc._empezar_enterrar()
	while not esc._pua:
		await _pasar(1)
	arana.colocar(Vector3(-6, 0, 11))  # se corre, para que se vea el piso
	await _pasar(8)
	await _foto("escorpion_3_cola_enterrada")
	var sapo := await _abrir("sapo", Vector3(14, 9, 16), Vector3(0, 0.5, 0))
	sapo.colocar(Vector3.ZERO, 0.0) if sapo.has_method("colocar") else null
	sapo._cae_en = Vector3.ZERO
	arana.colocar(Vector3(0, 0, 13))
	sapo._caer()
	await _pasar(8)
	await _foto("sapo_1_cae")
	await _pasar(90)
	await _foto("sapo_2_marca")
	var mantis := await _abrir("mantis", Vector3(7, 5, 13), Vector3(0, 0.5, 4))
	mantis.set_physics_process(false)
	arana.colocar(Vector3(-6, 0, 5))
	EfectoHoz.del_piso(escena, Vector3(0, 0, 5))
	while PisoRoto.cuantas() == 0:
		await _pasar(1)
	await _pasar(8)
	await _foto("mantis_1_hoces")
	await _pasar(80)
	await _foto("mantis_2_marca")
	quit()
