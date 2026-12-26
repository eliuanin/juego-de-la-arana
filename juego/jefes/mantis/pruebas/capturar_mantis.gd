extends SceneTree
## La mantis en su arena, de costado: fase 1, el cambio, la fase 2 y vencida.
## godot --path juego --resolution 1920x1080 --script res://jefes/mantis/pruebas/capturar_mantis.gd -- CARPETA

var _numero := 0


func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	await RenderingServer.frame_post_draw
	_numero += 1
	root.get_texture().get_image().save_png(destino.path_join("mantis_%d_%s.png" % [_numero, nombre]))


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _capturar(destino: String) -> void:
	var e: Node3D = load("res://terrarios/pelea_mantis.tscn").instantiate()
	root.add_child(e)
	var arana: Arana = e.get_node("Arana")
	var mantis: Mantis = e.get_node("Mantis")
	arana.controlada = false
	await _esperar(0.2)
	arana.colocar(mantis.position + Vector3(1.2, 0, 4.6))
	arana.rotation.y = PI
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.fov = 45.0
	cam.look_at_from_position(mantis.position + Vector3(8.5, 3.4, 5.5), mantis.position + Vector3(0, 2.1, 1.6))
	cam.make_current()
	await _esperar(1.0)
	await _foto(destino, "fase1")
	mantis.vida.actual = 235.0
	mantis.vida.recibir(Golpe.new(10.0))
	await _esperar(0.3)
	await _foto(destino, "caen")
	await _esperar(0.6)
	await _foto(destino, "silencio")
	await _esperar(1.4)
	await _foto(destino, "fase2")
	mantis.vida.recibir(Golpe.new(999.0))
	await _esperar(1.6)
	await _foto(destino, "vencida")
	quit()
