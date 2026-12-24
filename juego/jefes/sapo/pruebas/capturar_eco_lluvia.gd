extends SceneTree
## Capturas de lo nuevo del sapo: la lluvia de la segunda fase (con la cámara del juego) y la lengua colgada en la casa.
## godot --path juego --fixed-fps 60 --script res://jefes/sapo/pruebas/capturar_eco_lluvia.gd -- CARPETA

const ARCHIVO := "user://progreso_captura_lluvia.cfg"
var _destino: String


func _initialize() -> void:
	Progreso.archivo = ARCHIVO
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_destino.path_join(nombre + ".png"))


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _capturar() -> void:
	_destino = OS.get_cmdline_user_args()[0]
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	await _cuadros(40)
	var sapo: Sapo = current_scene.get_node("Sapo")
	var arana: Arana = current_scene.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	await _cuadros(150)
	arana.colocar(sapo.global_position + sapo.global_basis.z * 16.0)
	await _cuadros(60)
	await _foto("seco")
	sapo.vida.recibir(Golpe.new(sapo.vida.maxima * 0.55, 1.0, null))
	await _cuadros(150)
	await _foto("lluvia")
	sapo.vida.recibir(Golpe.new(sapo.vida.maxima, 1.0, null))
	await _cuadros(30)
	change_scene_to_file("res://terrarios/casa.tscn")
	await _cuadros(40)
	var casa := current_scene
	for n in ["CamaraArana", "EntradaSapo", "EntradaEscorpion"]:
		casa.get_node(n).set_process(false)
		casa.get_node(n).set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 48
	casa.add_child(cam)
	var lengua: Node3D = casa.get_node("LenguaSapo")
	cam.look_at_from_position(lengua.global_position + Vector3(4.5, -3.2, 7.5), lengua.global_position + Vector3(0, -2.4, 0))
	cam.make_current()
	await _cuadros(30)
	await _foto("lengua")
	DirAccess.remove_absolute(ARCHIVO)
	quit()
