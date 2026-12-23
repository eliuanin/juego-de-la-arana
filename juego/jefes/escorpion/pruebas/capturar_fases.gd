extends SceneTree
## Capturas de las fases nuevas: sin pinza, la pinza nueva, el veneno, la cola en dos látigos y las crías.
## godot --path juego --resolution 1280x720 --script res://jefes/escorpion/pruebas/capturar_fases.gd -- CARPETA

var destino: String


func _initialize() -> void:
	destino = OS.get_cmdline_user_args()[0]
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))


func _esperar(segundos: float) -> void:
	await create_timer(segundos).timeout


func _capturar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var arana: Arana = e.get_node("Arana")
	var esc: CharacterBody3D = e.get_node("Escorpion")
	arana.controlada = false
	arana.vida.inmortal = true
	esc.ataca = false
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.current = true
	cam.fov = 55
	esc.colocar(Vector3.ZERO, 0.0)
	arana.colocar(Vector3(0, 0, 7.5))
	cam.global_position = Vector3(11, 7, 9)
	cam.look_at(Vector3(0, 1.5, 1.5))
	await _esperar(1.0)
	await _foto("f1_entero")
	esc.vida.recibir(Golpe.new(esc.vida.maxima * 0.35))
	await _esperar(0.3)
	await _foto("f2_pinza_cortada")
	await _esperar(4.5)
	await _foto("f3_pinza_creciendo")
	await _esperar(4.5)
	await _foto("f4_pinza_nueva")
	esc.objetivo = arana
	arana.colocar(Vector3(0, 0, 10.5))
	esc._empezar_escupir()
	await _esperar(0.72)
	await _foto("f5_veneno")
	await _esperar(1.5)
	esc.vida.recibir(Golpe.new(esc.vida.maxima * 0.35))
	await _esperar(0.4)
	await _foto("f6_cola_partida")
	await _esperar(1.6)
	await _foto("f7_colas_y_crias")
	esc.objetivo = arana
	arana.colocar(Vector3(0, 0, 6))
	esc._empezar_latigo()
	esc._cuantos = 2
	await _esperar(0.42)
	await _foto("f8_alzada")
	await _esperar(0.17)
	await _foto("f9_latigazo")
	cam.global_position = Vector3(-6, 4, -9)
	cam.look_at(Vector3(0, 2, 0))
	await _esperar(1.0)
	await _foto("f10_de_atras")
	quit()
