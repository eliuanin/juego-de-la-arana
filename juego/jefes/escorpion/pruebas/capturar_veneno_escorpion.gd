extends SceneTree
## Capturas del veneno del escorpión, cuadro por cuadro: sale del aguijón, vuela, revienta y deja el charco.
## godot --path juego --resolution 1280x720 --fixed-fps 60 --script res://jefes/escorpion/pruebas/capturar_veneno_escorpion.gd -- CARPETA

var destino: String


func _initialize() -> void:
	destino = OS.get_cmdline_user_args()[0]
	_capturar()


func _pasar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame


func _capturar() -> void:
	RenderingServer.render_loop_enabled = false  # dibuja solo los cuadros que guarda
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(2)
	var arana: Arana = e.get_node("Arana")
	var esc: CharacterBody3D = e.get_node("Escorpion")
	arana.controlada = false
	arana.vida.inmortal = true
	esc.ataca = false
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.fov = 50
	esc.colocar(Vector3(0, 0, -5), 0.0)
	arana.colocar(Vector3(0, 0, 8))
	await _pasar(60)
	cam.current = true
	cam.global_position = Vector3(9.5, 7.5, 16.5)
	cam.look_at(Vector3(-0.5, 0.9, 5.5))
	esc.objetivo = arana
	esc._empezar_escupir()
	await _pasar(16)
	for i in 75:
		await _pasar(2)
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_jpg(destino.path_join("v%03d.jpg" % i), 0.93)
	quit()
