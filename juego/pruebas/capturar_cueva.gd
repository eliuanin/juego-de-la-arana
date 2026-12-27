extends SceneTree
## Capturas de la madriguera del terrario y de la sala de los portales.
## godot --path juego --script res://pruebas/capturar_cueva.gd -- CARPETA [estatuas]
## Con "estatuas", solo la sala: cada estatua entera y como queda al vencer a su jefe.

func _initialize() -> void:
	_capturar(OS.get_cmdline_user_args()[0])


func _foto(destino: String, nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join(nombre + ".png"))
	RenderingServer.render_loop_enabled = false


func _abrir(escena: String) -> Node3D:
	RenderingServer.render_loop_enabled = false
	var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
	root.add_child(e)
	(e.get_node("Arana") as Arana).controlada = false
	for i in 60:
		await physics_frame
	return e


func _vistas(e: Node3D, destino: String, vistas: Array) -> void:
	var cam := Camera3D.new()
	cam.far = 900.0
	e.add_child(cam)
	cam.make_current()
	e.get_node("CamaraArana").set_process(false)
	for v: Array in vistas:
		cam.fov = v[3]
		cam.look_at_from_position(v[1], v[2])
		(e.get_node("Terrario") as Terrario).despejar_vista(cam.global_position)
		await _foto(destino, v[0])


## Una foto de frente y un poco de costado por cada estatua de la sala.
func _estatuas(cueva: Node3D, cola := "") -> Array:
	return cueva.get_node("Terrario/Portales").get_children().map(func(p: PortalJefe) -> Array:
		return ["estatua_" + p.jefe + cola, p.to_global(Vector3(2.5, 3.4, 5.0)), p.to_global(Vector3(0, 3.4, -PortalJefe.ATRAS)), 55.0])


func _capturar(destino: String) -> void:
	var enteras := await _abrir("cueva")
	await _vistas(enteras, destino, _estatuas(enteras, "_entera"))
	enteras.free()
	for jefe: String in ["escorpion", "sapo", "mantis", "gekko", "serpiente"]:
		Progreso.vencer(jefe)
	if not "estatuas" in OS.get_cmdline_user_args():
		await _la_casa(destino)
	var cueva := await _abrir("cueva")
	await _foto(destino, "5_sala")
	await _vistas(cueva, destino, _estatuas(cueva) + [["9_salida", Vector3(-4, 4, 4), Vector3(0, 2.6, 20), 60.0], ["10_arriba", Vector3(0, 34, 30), Vector3(0, 0, 0), 50.0]])
	DirAccess.remove_absolute(Progreso.archivo)
	quit()


func _la_casa(destino: String) -> void:
	var casa := await _abrir("casa")
	await _foto(destino, "1_terrario")
	var arana: Arana = casa.get_node("Arana")
	arana.colocar(casa.get_node("Madriguera").to_global(Vector3(0, 0, 0.6)))
	for i in 60:
		await process_frame
	await _foto(destino, "2_adentro")
	arana.colocar(casa.get_node("Madriguera").to_global(Vector3(0.5, 0, -5.4)))
	var d: Vector3 = casa.get_node("Madriguera").global_position - arana.global_position
	arana.direccion = Vector2(d.x, d.z).normalized()
	for i in 90:
		await physics_frame
	arana.direccion = Vector2.ZERO
	for i in 60:
		await process_frame
	await _foto(destino, "2_trepada")
	arana.soltarse()
	arana.colocar(Vector3(-4.5, 0, 3.5))
	await _vistas(casa, destino, [["3_madriguera", Vector3(-1.5, 4.2, -2.5), Vector3(-9, 2.4, 10), 50.0], ["3_atras", Vector3(-17, 4.5, 15.5), Vector3(-9, 2.2, 10.2), 60.0], ["4_entero", Vector3(-22, 22, 44), Vector3(0, 1, -1), 50.0]])
	casa.free()
