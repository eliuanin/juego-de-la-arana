extends SceneTree
## Las garras de la mantis puestas, y la ráfaga cuadro por cuadro, para fotos o un video.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_rafaga.gd -- CARPETA puesta|frente|atras

var _destino: String
var _camara := Camera3D.new()


func _initialize() -> void:
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_destino.path_join(nombre + ".jpg"), 0.93)


func _mirar(desde: Vector3, hacia: Vector3) -> void:
	_camara.look_at_from_position(desde, hacia)
	_camara.make_current()


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _capturar() -> void:
	_destino = OS.get_cmdline_user_args()[0]
	var parte: String = OS.get_cmdline_user_args()[1]
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	var arana: Arana = casa.get_node("Arana")
	arana.controlada = false
	arana.llevar_garras(true)
	casa.get_node("CamaraArana").set_process(false)
	casa.get_node("CamaraArana").set_physics_process(false)
	_camara.fov = 42
	root.add_child(_camara)
	await _cuadros(30)
	if parte == "puesta":
		var p := arana.position
		for v: Array in [["frente", Vector3(0.6, 1.9, 3.6)], ["costado", Vector3(3.6, 1.8, 0.6)], ["tres", Vector3(2.2, 2.4, 2.9)], ["atras", Vector3(-1.8, 3.0, -3.6)]]:
			_mirar(p + v[1], p + Vector3(0, 1.1, 0.2))
			await _cuadros(2)
			await _foto("puesta_" + v[0])
		quit()
		return
	for n in ["EntradaSapo", "EntradaEscorpion", "EntradaMantis"]:
		casa.get_node(n).hide()
	var muneco: Muneco = casa.get_node("Muneco")
	muneco.palo.activo = false
	muneco.position = Vector3(5.2, 0, 0)
	arana.colocar(Vector3(10, 0, 0))
	arana.mirar_hacia(Vector2(-1, 0))
	await _cuadros(40)
	if parte == "atras":
		_mirar(Vector3(16.0, 4.6, 2.4), Vector3(6.5, 1.0, -0.3))
	else:
		_mirar(Vector3(4.6, 3.4, 7.0), Vector3(8.0, 1.2, 0.0))
	arana.katana.atacar()
	arana.katana.apretado = true
	var armada := 0
	for i in 230:
		armada += int(arana.katana.en_rafaga())
		if armada == 30:
			arana.katana.apretado = false
		await process_frame
		if i >= 50 and i % 2 == 0:
			await _foto("%s_%03d" % [parte, (i - 50) / 2])
	quit()
