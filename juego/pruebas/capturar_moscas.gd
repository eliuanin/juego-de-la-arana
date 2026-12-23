extends SceneTree
## Saca capturas de la araña comiendo una mosca en la pelea, y de las que quedan en pantalla.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_moscas.gd -- CARPETA

func _initialize() -> void:
	_capturar()


func _capturar() -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var arana: Arana = e.get_node("Arana")
	var cam: CamaraArana = e.get_node("CamaraArana")
	arana.controlada = false
	arana.vida.actual = 35.0
	arana.moscas.quedan = 2
	for i in 40:
		cam.giro = rad_to_deg(arana.global_rotation.y) + 40.0
		cam.altura = 14
		cam.distancia = 6.0
		await process_frame
	arana.moscas.pedir()
	var n := 0
	for momento: float in [0.2, 0.33, 0.45, 0.65, 0.95, 1.1, 1.35, 1.6]:
		while arana.moscas._t > 100.0 or arana.moscas._t < momento:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join("mosca%d.png" % n))
		n += 1
	quit()
