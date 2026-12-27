extends SceneTree
## Cuadros de la araña metiéndose en la madriguera, saliendo a la sala, y de vuelta al terrario.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_entrada.gd -- CARPETA [cada cuántos cuadros]

var _n := 0


func _initialize() -> void:
	_capturar()


func _pasar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame


func _foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _pasar(1)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0].path_join("%02d_%s.jpg" % [_n, nombre]))
	_n += 1
	RenderingServer.render_loop_enabled = false


## Camina hasta que la boca la toma, y saca fotos hasta que sale del otro lado.
func _cruzar(boca: String, desde: Vector3) -> void:
	var cada := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 12
	var b: Boca = current_scene.get_node(boca)
	var a: Arana = current_scene.get_node("Arana")
	a.controlada = false
	a.colocar(b.to_global(desde))
	a.rotation.y = b.global_rotation.y + PI
	b.camara.giro = rad_to_deg(b.global_rotation.y)
	b.camara.plantar()
	await _pasar(20)
	await _foto("antes")
	a.direccion = -Vector2(b.global_basis.z.x, b.global_basis.z.z)
	while not b.ocupada():
		await process_frame
	var escena := current_scene
	while current_scene == escena:
		await _foto("entra")
		await _pasar(cada)
	while not current_scene:
		await process_frame
	b = current_scene.get_node("Salida" if current_scene.name == "Cueva" else "Madriguera/EntradaCueva")
	while b.ocupada():
		await _foto("sale")
		await _pasar(cada)
	await _pasar(70)
	await _foto("ya")


func _capturar() -> void:
	RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://terrarios/casa.tscn")
	await _pasar(30)
	await _cruzar("Madriguera/EntradaCueva", Vector3(1.2, 0, 10))
	await _cruzar("Salida", Vector3(-0.8, 0, 7))
	quit()
