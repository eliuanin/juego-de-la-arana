extends SceneTree
## Capturas del aviso, el destello y el golpe de cada ataque en la arena, y cuadros por segundo en plena pelea.
## godot --path juego --resolution 1920x1080 --script res://jefes/escorpion/pruebas/capturar_ataques.gd -- CARPETA

const FOTOS := {"pinzazo": [12, 19.5, 23], "aguijonazo": [14, 26, 29.5], "tenaza": [13, 17.5, 21.5], "coletazo": [12, 17.5, 24]}

var destino: String
var arana: Arana
var esc: CharacterBody3D
var e: Node3D


func _initialize() -> void:
	destino = OS.get_cmdline_user_args()[0]
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))


func _capturar() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	e = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await process_frame
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	var cam: CamaraArana = e.get_node("CamaraArana")
	arana.controlada = false
	esc.ataca = false
	var rama := e.get_node_or_null("Terrario/Modelo/Rama") as Node3D  # tapa la cámara de las fotos
	if rama: rama.hide()
	for nombre: String in FOTOS:
		esc.colocar(Vector3.ZERO, 0.0 if nombre != "coletazo" else PI)
		arana.colocar(Vector3(0, 0, 5.1))
		arana.rotation.y = PI
		cam.giro = 125.0 if nombre != "coletazo" else 150.0
		cam.altura = 24.0
		cam.distancia = 11.0
		await create_timer(0.9).timeout
		esc.atacar(nombre)
		for i in 3:
			while esc.ataque == nombre and esc.cuadro < FOTOS[nombre][i]:
				await physics_frame
			await _foto("a_%s_%d" % [nombre, i + 1])
		await create_timer(1.5).timeout
	# en el límite del alcance, en el momento en que pega
	for c: Array in [["pinzazo", 6.6, 0.0], ["aguijonazo", 6.7, 0.0], ["tenaza", 6.2, 0.0], ["pinzazo", 4.0, 60.0]]:
		arana.vida.actual = arana.vida.maxima
		esc.colocar(Vector3.ZERO, deg_to_rad(c[2]))
		arana.colocar(Vector3(0, 0, c[1]))
		arana.rotation.y = PI
		cam.giro = 100.0
		cam.altura = 30.0
		await create_timer(0.9).timeout
		var antes: float = arana.vida.actual
		esc.atacar(c[0])
		while esc.ataque and arana.vida.actual == antes:
			await physics_frame
		await _foto("b_%s_%d" % [c[0], int(c[2])])
		await create_timer(1.5).timeout
	# un desvío
	esc.colocar(Vector3.ZERO, 0.0)
	arana.colocar(Vector3(0, 0, 4.9))
	arana.rotation.y = PI
	await create_timer(0.7).timeout
	esc.atacar("pinzazo")
	while esc.cuadro < 19: await physics_frame
	arana.desvio.pedir()
	while esc.estado == esc.Estado.ATACANDO: await physics_frame
	await create_timer(0.12).timeout
	await _foto("a_desviado")
	# cuadros por segundo peleando
	esc.ataca = true
	arana.vida.inmortal = true
	var t := Time.get_ticks_usec()
	var previo := t
	var peor := 0
	var n := 0
	while Time.get_ticks_usec() - t < 10000000:
		await process_frame
		var ahora := Time.get_ticks_usec()
		peor = maxi(peor, ahora - previo)
		previo = ahora
		n += 1
		if n % 200 == 0: arana.katana.atacar()
	print("peleando: %.0f fps, peor cuadro %.1f ms, a %s" % [n / 10.0, peor / 1000.0, root.size])
	arana.vida.inmortal = false
	arana.vida.recibir(Golpe.new(9999, 1.0, esc))
	await create_timer(0.8).timeout
	await _foto("a_derrota")
	quit()
