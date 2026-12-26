extends SceneTree
## Capturas de la lengua en el aire, de cerca y con la cámara del juego, y de la panza por dentro.
## godot --path juego --script res://jefes/sapo/pruebas/capturar_lengua_estomago.gd -- CARPETA [lengua|panza|filmar]
## "filmar" hace una secuencia entera (la tira, se la traga, corta y sale), para usar con --write-movie.

var destino := ""
var arana: Arana
var sapo: Sapo
var cam: CamaraArana


func _initialize() -> void:
	_capturar()


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))
	RenderingServer.render_loop_enabled = false


func _capturar() -> void:
	var pedido := OS.get_cmdline_user_args()
	destino = pedido[0]
	var parte := pedido[1] if pedido.size() > 1 else ""
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await process_frame
	arana = e.get_node("Arana")
	sapo = e.get_node("Sapo")
	cam = e.get_node("CamaraArana")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	cam.fijar(sapo)
	if parte == "filmar":
		await _filmar()
		quit()
		return
	RenderingServer.render_loop_enabled = false
	if parte in ["", "lengua"]:
		await _lengua()
	if parte in ["", "panza"]:
		await _panza()
	RenderingServer.render_loop_enabled = true
	quit()


func _lengua() -> void:
	sapo._espera_tragar = INF
	var cerca := Camera3D.new()
	cerca.fov = 40.0
	root.add_child(cerca)
	arana.colocar(Vector3(3, 0, -13))
	await _esperar(1.0)
	sapo.atacar("lengua")
	while sapo._lengua.paso != LenguaSapo.Paso.SALIENDO:
		await physics_frame
	for t: float in [0.12, 0.13, 0.12, 0.12]:
		await _esperar(t)
		paused = true
		cam.make_current()
		await _foto("lengua_%.2f_juego" % sapo._lengua._t)
		cerca.look_at_from_position(sapo._lengua.punta + Vector3(6.5, 3.5, -4.0), sapo._lengua.punta + Vector3(0, 0, 3.0))
		cerca.make_current()
		await _foto("lengua_%.2f_cerca" % sapo._lengua._t)
		paused = false
	cam.make_current()
	while sapo.ataque != "":
		await physics_frame
	cerca.queue_free()


func _panza() -> void:
	sapo._espera_tragar = 0.0
	arana.colocar(Vector3(0, 0, -9))
	await _esperar(0.5)
	sapo.atacar("lengua")
	while not sapo.estomago.adentro:
		await physics_frame
	await _esperar(1.5)
	await _foto("panza_llaga")
	arana.katana.atacar()
	sapo.estomago._vida.recibir(Golpe.new(20.0, 1.0))
	await _esperar(0.12)
	await _foto("panza_corte")
	cam.soltar()
	for vista: Array in [["costado", 100.0, 14.0], ["atras", 0.0, 10.0], ["arriba", 200.0, 50.0], ["techo", 160.0, -25.0]]:
		cam.giro = vista[1]
		cam.altura = vista[2]
		await _esperar(0.8)
		await _foto("panza_" + vista[0])
	# contra la pared, que es donde la cámara tiene menos lugar, y trepada
	for rincon: Array in [["contra_pared", Vector3(-10.5, 0, 0), 270.0, 14.0], ["contra_llaga", Vector3(3, 0, 9.5), 0.0, 4.0], ["mira_atras", Vector3(0, 0, -10.5), 180.0, 26.0]]:
		arana.colocar(sapo.estomago.global_position + rincon[1])
		cam.giro = rincon[2]
		cam.altura = rincon[3]
		await _esperar(0.8)
		await _foto("panza_" + rincon[0])


func _filmar() -> void:
	sapo._espera_tragar = INF
	arana.colocar(Vector3(3, 0, -13))
	await _esperar(0.8)
	sapo.atacar("lengua")
	while sapo.ataque != "":
		await physics_frame
	await _esperar(0.6)
	sapo._espera_tragar = 0.0
	arana.colocar(Vector3(0, 0, -9))
	await _esperar(0.6)
	sapo.atacar("lengua")
	while not sapo.estomago.adentro:
		await physics_frame
	await _esperar(3.0)
	while sapo.estomago.adentro:
		var d: Vector3 = sapo.estomago._llaga.global_position - arana.global_position
		var lejos := Vector2(d.x, d.z)
		arana.direccion = lejos.normalized() if lejos.length() > 3.4 else Vector2.ZERO
		if lejos.length() < 3.8 and not arana.katana.atacando():
			arana.mirar_hacia(lejos)
			arana.katana.atacar()
		await physics_frame
	arana.direccion = Vector2.ZERO
	await _esperar(1.5)
