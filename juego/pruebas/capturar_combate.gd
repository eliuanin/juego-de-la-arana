extends SceneTree
## Saca capturas de los tres cortes.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_combate.gd -- CARPETA

func _initialize() -> void:
	_capturar()


func _capturar() -> void:
	var destino: String = OS.get_cmdline_user_args()[0]
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	var arana: Arana = casa.get_node("Arana")
	var cam: CamaraArana = casa.get_node("CamaraArana")
	arana.controlada = false
	arana.position = casa.get_node("Muneco").position + Vector3(2.5, 0, 0)
	arana.rotation.y = -PI / 2
	arana.patas.apoyar()
	cam.giro = 35
	cam.altura = 16
	cam.distancia = 6.5
	for i in 60:
		await process_frame
	var n := 0
	var k := arana.katana
	for golpe in 3:
		k.atacar()
		var g: Dictionary = KatanaArana.GOLPES[golpe]
		for momento: float in [g.prep * 0.95, g.prep + g.corte * 0.6, g.prep + g.corte + 0.03]:
			while k.golpe != golpe or k._t < momento:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(destino.path_join("k%d.png" % n))
			n += 1
	quit()
