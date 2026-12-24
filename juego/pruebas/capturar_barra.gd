extends SceneTree
## Captura las barras de la pantalla en las dos peleas y en la casa: llenas, gastadas y con poca vida.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_barra.gd -- CARPETA [ESCENA]

func _initialize() -> void:
	_capturar()


## El mundo se dibuja solo para la foto: mientras se espera no hace falta y tarda mucho.
func _foto(nombre: String) -> void:
	root.disable_3d = false
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(nombre + ".png"))
	root.disable_3d = true


func _capturar() -> void:
	root.disable_3d = true
	var pedidas := OS.get_cmdline_user_args().slice(1)
	for escena: String in pedidas if pedidas else PackedStringArray(["pelea_escorpion", "pelea_sapo", "casa"]):
		var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
		root.add_child(e)
		for i in 20:
			await process_frame
		var arana: Arana = e.get_node("Arana")
		await _foto(escena + "_llenas")
		arana.estamina.actual = 40.0
		arana.seda.actual = 20.0
		arana.moscas.quedan = 1
		arana.vida.actual = 62.0
		if "jefe" in e:
			e.jefe.vida.actual = e.jefe.vida.maxima * 0.55
		for i in 6:
			await process_frame
		await _foto(escena + "_gastadas")
		arana.vida.actual = 18.0
		for i in 80:
			await process_frame
		await _foto(escena + "_poca")
		e.free()
	quit()
