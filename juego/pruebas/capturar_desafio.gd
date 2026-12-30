extends SceneTree
## Cuadros de la araña desafiando a la estatua de un jefe, hasta que la pantalla se cierra.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_desafio.gd -- CARPETA [jefe] [cada cuántos cuadros] [vencido]

func _initialize() -> void:
	_capturar()


func _pasar(cuadros: int) -> void:
	for i in cuadros:
		await process_frame


func _foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _pasar(1)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0].path_join(nombre + ".jpg"))
	RenderingServer.render_loop_enabled = false


func _capturar() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	var cual := args[1] if args.size() > 1 else "Sapo"
	var cada := int(args[2]) if args.size() > 2 else 12
	if "vencido" in args:
		Progreso.vencer(cual.to_lower())
	change_scene_to_file("res://terrarios/cueva.tscn")
	await _pasar(30)
	var portal: PortalJefe = current_scene.get_node("Terrario/Portales/" + cual)
	var arana: Arana = current_scene.get_node("Arana")
	var camara: CamaraArana = current_scene.get_node("CamaraArana")
	arana.controlada = false
	arana.colocar(portal.to_global(Vector3(0.8, 0, 1.4)))
	arana.rotation.y = portal.global_rotation.y + PI
	camara.giro = rad_to_deg(portal.global_rotation.y)
	camara.plantar()
	await _pasar(30)
	await _foto(cual + "_00_antes")
	portal.desafio.usar()
	var escena := current_scene
	var n := 1
	while current_scene == escena and portal.desafio.paso != Desafio.Paso.ESPERA:
		await _foto("%s_%02d" % [cual, n])
		n += 1
		await _pasar(cada)
	DirAccess.remove_absolute(Progreso.archivo)
	quit()
