extends SceneTree
## Capturas dentro del terrario y cuadros por segundo a 1080p.
## godot --path juego --resolution 1920x1080 --script res://jefes/escorpion/pruebas/capturar_escorpion.gd -- CARPETA

var destino: String


func _initialize() -> void:
	destino = OS.get_cmdline_user_args()[0]
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))


func _esperar(segundos: float) -> void:
	await create_timer(segundos).timeout


func _fps(que: String) -> void:
	var t := Time.get_ticks_usec()
	var peor := 0
	var previo := t
	var n := 0
	while Time.get_ticks_usec() - t < 5000000:
		await process_frame
		var ahora := Time.get_ticks_usec()
		peor = maxi(peor, ahora - previo)
		previo = ahora
		n += 1
	print("%s: %.0f fps, peor cuadro %.1f ms, a %s" % [que, n / 5.0, peor / 1000.0, root.size])


func _capturar() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var e: Node3D = load("res://jefes/escorpion/prueba_escorpion.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var arana: Arana = e.get_node("Arana")
	var esc: CharacterBody3D = e.get_node("Escorpion")
	var cam: CamaraArana = e.get_node("CamaraArana")
	arana.controlada = false
	esc.ataca = false
	cam.siguiendo = false
	cam._guardada.centro = Vector3(0.5, 1.4, 0)
	cam.giro = -20
	cam.altura = 16
	cam.distancia = 17
	await _esperar(0.7)
	await _foto("j1_camina")
	await _esperar(3.0)
	await _foto("j2_llega")
	arana.katana.atacar()
	await _esperar(0.42)
	await _foto("j3_golpe")
	await _esperar(1.2)
	arana.tirar_telarana(esc.global_position + Vector3(1.0, 1.4, 0))
	await _esperar(1.0)
	await _foto("j4_telarana")
	arana.direccion = Vector2(0.3, -1)
	await _fps("andando")
	arana.direccion = Vector2.ZERO
	cam._seguir()
	await _esperar(2.0)
	await _foto("j5_camara_del_juego")
	cam.siguiendo = false
	cam.giro = -20
	cam.altura = 24
	cam.distancia = 17
	esc.vida.recibir(Golpe.new(9999))
	await _esperar(3.2)
	await _foto("j6_muerto")
	quit()
