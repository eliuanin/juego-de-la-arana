extends SceneTree
## Saca capturas de los golpes de los tres combos y del ataque cargado.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_combate.gd -- CARPETA

const GOLPE_CARGADO: Dictionary = KatanaArana.GOLPES[KatanaArana.CARGADO]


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
	casa.get_node("Muneco").palo.activo = false  # si le pega a ella, corta el combo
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
	k.estamina = null
	var todos: Array = KatanaArana.COMBOS[0] + KatanaArana.COMBOS[1] + KatanaArana.COMBOS[2]
	for golpe: int in todos:
		k.atacar()
		var g: Dictionary = KatanaArana.GOLPES[golpe]
		for momento: float in [g.prep * 0.95, g.prep + g.corte * 0.6, g.prep + g.corte + 0.03]:
			while k.golpe != golpe or k._t < momento:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(destino.path_join("k%d.png" % n))
			n += 1
	while k.atacando():
		await process_frame
	k.atacar()
	k.apretado = true
	for espera: float in [0.4, 0.8, 1.03, 1.5]:
		while not k.cargando or k._carga < espera:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(destino.path_join("k%d.png" % n))
		n += 1
	k.apretado = false
	for momento: float in [0.07, 0.14, 0.2]:
		while k.cargando or k._t < GOLPE_CARGADO.prep + momento:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(destino.path_join("k%d.png" % n))
		n += 1
	quit()
