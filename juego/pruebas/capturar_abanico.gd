extends SceneTree
## El cinto y el abanico de Kuroyama: puesto, cargando, el Vendaval, y su lugar en el terrario.
## godot --path juego --resolution 800x500 --fixed-fps 60 --script res://pruebas/capturar_abanico.gd -- CARPETA puesto|vendaval|casa

var _destino: String
var _camara := Camera3D.new()


func _initialize() -> void:
	_capturar()


func _foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true  # necesita --fixed-fps; sacarlo si el juego pasa a usar partículas de GPU
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_destino.path_join(nombre + ".jpg"), 0.93)
	RenderingServer.render_loop_enabled = false


func _mirar(desde: Vector3, hacia: Vector3) -> void:
	_camara.look_at_from_position(desde, hacia)
	_camara.make_current()


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _capturar() -> void:
	_destino = OS.get_cmdline_user_args()[0]
	var parte: String = OS.get_cmdline_user_args()[1]
	Progreso.archivo = "user://progreso_fotos_%s.cfg" % parte
	for jefe: String in ["escorpion", "sapo", "mantis", "gekko", "serpiente", "kuroyama"]:
		Progreso.vencer(jefe)
	Progreso.poner_abanico(false)
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	RenderingServer.render_loop_enabled = false
	var arana: Arana = casa.get_node("Arana")
	arana.controlada = false
	casa.get_node("CamaraArana").set_process(false)
	casa.get_node("CamaraArana").set_physics_process(false)
	(casa.find_children("*", "CanvasLayer", true, false) as Array).map(func(c: CanvasLayer) -> void: c.hide())
	root.add_child(_camara)
	_camara.fov = 42
	_camara.far = 900.0
	if parte == "casa":
		arana.colocar(Vector3(-17.0, 0, 3.0))
		await _cuadros(30)
		_mirar(Vector3(-4, 6.0, 5), Vector3(-22, 3.4, -1))
		await _foto("casa_lejos")
		_mirar(Vector3(-15.0, 3.2, 1.2), Vector3(-20.4, 1.4, -1.0))
		await _foto("casa_almohadon")
		return quit()
	casa.get_node("Madriguera").hide()
	var muneco: Muneco = casa.get_node("Muneco")
	muneco.palo.activo = false
	muneco.position = Vector3(0.0, 0, 0)
	arana.colocar(Vector3(8, 0, 0))
	arana.mirar_hacia(Vector2(-1, 0))
	arana.rotation.y = -PI / 2.0
	arana.llevar_abanico(true)
	await _cuadros(60)
	var p := arana.position
	var k := arana.katana
	if parte == "puesto":
		for v: Array in [["costado", Vector3(0.9, 1.6, 4.2)], ["tres", Vector3(3.2, 2.6, 2.6)], ["atras", Vector3(3.6, 3.0, 0.2)], ["adelante", Vector3(-3.4, 2.4, 3.0)]]:
			_mirar(p + v[1], p + Vector3(0.4, 0.8, 0))
			await _foto("puesto_" + v[0])
		return quit()
	for i in 3:
		k.juntar_viento()
	_mirar(p + Vector3(3.0, 3.4, 8.0), p + Vector3(-0.8, 1.6, 0))
	await _cuadros(40)
	await _foto("v0_juntado")
	k.atacar()
	k.apretado = true
	await _cuadros(75)
	await _foto("v1_llena")
	while k.golpe != KatanaArana.VENDAVAL:
		await _cuadros(1)
	for i in 4:
		await _foto("v2_cambia_%d" % i)
		await _cuadros(3)
	await _cuadros(30)
	await _foto("v3_abanico")
	_mirar(p + Vector3(5.0, 5.0, 10.0), p + Vector3(-3.8, 1.2, 0))
	k.apretado = false
	for i in 9:
		await _cuadros(2)
		await _foto("v4_sale_%d" % i)
	quit()
