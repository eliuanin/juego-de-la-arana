extends SceneTree
## Filma cómo muere la araña en una pelea, vista de cerca o con la cámara del juego.
## godot --path juego --fixed-fps 30 --write-movie SALIDA.avi --script res://pruebas/capturar_muerte.gd -- [escorpion|sapo|mantis] [cerca] [aire] [pega] [sombrero|tambor|garras]
## Con "pega" (escorpión o sapo) la mata un ataque de verdad del jefe.
## Con "fotos=CARPETA" en vez de filmar guarda una foto en cada momento de FOTOS.

const FOTOS := [0.1, 0.4, 0.65, 0.8, 0.95, 1.15, 1.6, 2.1, 2.6, 3.3, 5.2]
const ESPERA := {"escorpion": 10.0, "sapo": 12.0, "mantis": 9.0}


func _initialize() -> void:
	_filmar()


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _filmar() -> void:
	var pide := OS.get_cmdline_user_args()
	var cual := "escorpion"
	var carpeta := ""
	for p in pide:
		if ESPERA.has(p):
			cual = p
		elif p.begins_with("fotos="):
			carpeta = p.trim_prefix("fotos=")
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(e)
	var arana: Arana = e.get_node("Arana")
	var jefe: Node3D = e.get_node(cual.capitalize())
	jefe.ataca = false
	arana.controlada = false
	RenderingServer.render_loop_enabled = false
	await _esperar(ESPERA[cual])
	arana.llevar_sombrero("sombrero" in pide)
	arana.llevar_tambor("tambor" in pide)
	arana.llevar_garras("garras" in pide)
	var cam := root.get_camera_3d() as CamaraArana
	cam.fijar(jefe)
	await _esperar(1.0)
	if "aire" in pide:
		arana.salto.pedir()
		await _esperar(0.3)
	if "cerca" in pide:
		e.get_node("Textos").hide()
		var otra := Camera3D.new()
		otra.fov = 40.0
		root.add_child(otra)
		otra.global_position = arana.global_position + arana.global_basis * Vector3(6.4, 3.2, 3.2)
		otra.look_at(arana.global_position - arana.global_basis.z * 2.0 + Vector3.UP * 0.8)
		otra.make_current()
	RenderingServer.render_loop_enabled = carpeta == ""
	if carpeta == "":
		await _esperar(0.7)
	if "pega" in pide:  # le queda un punto de vida y la mata el jefe, con un ataque suyo
		RenderingServer.render_loop_enabled = false
		arana.vida.actual = 1.0
		jefe.ataca = true
		while jefe.ataque == "":
			await physics_frame
		RenderingServer.render_loop_enabled = carpeta == ""
		while arana.vida.actual > 0.0:
			await physics_frame
	else:
		arana.vida.recibir(Golpe.new(9999.0, 1.0, jefe))
	var va := 0.0
	for momento: float in FOTOS:
		await _esperar(momento - va)
		va = momento
		if carpeta != "":
			RenderingServer.render_loop_enabled = true
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(carpeta.path_join("muerte_%03d.png" % int(momento * 100.0)))
			RenderingServer.render_loop_enabled = false
	await _esperar(1.2)
	quit()
