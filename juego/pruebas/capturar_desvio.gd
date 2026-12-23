extends SceneTree
## Saca capturas del aviso del muñeco, el desvío, la guardia y el golpe.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_desvio.gd -- CARPETA [GIRO_DE_CAMARA]

var destino: String
var arana: Arana
var muneco: Muneco
var n := 0


func _initialize() -> void:
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destino.path_join("d%d_%s.png" % [n, nombre]))
	n += 1


func _capturar() -> void:
	destino = OS.get_cmdline_user_args()[0]
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	muneco = casa.get_node("Muneco")
	var cam: CamaraArana = casa.get_node("CamaraArana")
	arana.controlada = false
	if OS.get_cmdline_user_args().size() > 1:
		cam.giro = float(OS.get_cmdline_user_args()[1])
	else:
		cam.giro = 35
	cam.altura = 18
	cam.distancia = 7.0
	for caso: Array in [["desvio", 0.10], ["guardia", 0.30], ["golpe", -1.0]]:
		muneco.palo.activo = false
		for i in 150:
			await process_frame
		arana.colocar(muneco.position + Vector3(2.4, 0, 0))
		arana.rotation.y = -PI / 2
		for i in 40:
			await process_frame
		muneco.palo.activo = true
		while muneco.palo.parte != PaloMuneco.Parte.AVISO:
			await process_frame
		muneco.palo.activo = false
		if n == 0:
			while muneco.palo._t < PaloMuneco.AVISO - PaloMuneco.DESTELLO * 0.5:
				await process_frame
			await _foto("aviso")
		var visto := [false]
		var ver := func(_g: Golpe) -> void: visto[0] = true
		arana.vida.golpeada.connect(ver)
		arana.vida.desviado.connect(ver)
		var pedido := false
		while not visto[0]:
			var t := muneco.palo._t + (PaloMuneco.AVISO if muneco.palo.parte == PaloMuneco.Parte.GIRO else 0.0)
			if not pedido and caso[1] > 0.0 and t >= 0.95 - caso[1]:
				arana.desvio.pedir()
				pedido = true
			await process_frame
		arana.vida.golpeada.disconnect(ver)
		arana.vida.desviado.disconnect(ver)
		for i in 2:
			await process_frame
		await _foto(caso[0])
		for i in 14:
			await process_frame
		await _foto(caso[0] + "_despues")
	quit()
