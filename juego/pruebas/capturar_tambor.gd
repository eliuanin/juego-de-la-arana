extends SceneTree
## Saca capturas del tambor del sapo: puesto, en su pedestal, y el coletazo con la onda.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_tambor.gd -- CARPETA PARTE   (PARTE: puesto u onda)

var _destino: String
var _camara := Camera3D.new()


func _initialize() -> void:
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_destino.path_join(nombre + ".png"))


func _mirar(desde: Vector3, hacia: Vector3) -> void:
	_camara.position = desde
	_camara.look_at(hacia)
	_camara.make_current()


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _capturar() -> void:
	_destino = OS.get_cmdline_user_args()[0]
	Progreso.vencer("sapo")
	Progreso.vencer("escorpion")
	Progreso.poner_sombrero(false)
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	var arana: Arana = casa.get_node("Arana")
	arana.controlada = false
	for n in ["CamaraArana", "EntradaSapo", "EntradaEscorpion"]:
		casa.get_node(n).set_process(false)
		casa.get_node(n).set_physics_process(false)
	_camara.fov = 42
	root.add_child(_camara)
	var pedestal: Node3D = casa.get_node("Pedestal")
	var parte: String = OS.get_cmdline_user_args()[1]
	if parte == "onda":
		await _capturar_onda(casa, arana)
		return
	_mirar(pedestal.position + Vector3(1.6, 2.6, 5.0), pedestal.position + Vector3(0, 0.9, 0))
	await _cuadros(20)
	await _foto("pedestal")
	arana.llevar_tambor(true)
	var p := arana.position
	_mirar(p + Vector3(1.4, 2.6, -4.6), p + Vector3(0, 0.9, -0.4))
	await _cuadros(30)
	await _foto("puesto_atras")
	_mirar(p + Vector3(4.6, 1.5, -1.6), p + Vector3(0, 0.8, -0.4))
	await _cuadros(5)
	await _foto("puesto_costado")
	arana.katana.atacar()
	arana.katana.apretado = true
	while arana.katana.golpe != KatanaArana.RETUMBO or arana.katana._t < 0.5:
		await process_frame
	await _foto("armado")
	arana.katana.apretado = false
	await _cuadros(5)
	await _foto("pega")
	quit()


func _capturar_onda(casa: Node3D, arana: Arana) -> void:
	arana.llevar_tambor(true)
	casa.get_node("ColaEscorpion").hide()
	arana.colocar(Vector3(10, 0, 0))  # mirando a lo largo del terrario, para que las tres olas tengan lugar
	arana.mirar_hacia(Vector2(-1, 0))
	await _cuadros(40)
	var p := arana.position
	_mirar(p + Vector3(2.5, 5.0, 6.5), p + Vector3(-6.0, 0, -0.5))
	await _cuadros(20)
	arana.katana.atacar()
	arana.katana.apretado = true
	while arana.katana.golpe != KatanaArana.RETUMBO or arana.katana._t < 0.5:
		await process_frame
	await _foto("armado_lejos")
	arana.katana.apretado = false
	while not casa.get_children().any(func(n: Node) -> bool: return n is OndaTambor):
		await process_frame
	for i in 6:
		await _foto("onda%d" % i)
		await _cuadros(6)
	quit()
