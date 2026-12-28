extends SceneTree
## Captura la araña en el techo de la pecera del sapo, con la cámara del juego: como se veía antes (con la
## lámpara y la madera enteras) y como se ve ahora.
## godot --path juego --fixed-fps 60 --script res://pruebas/capturar_pecera_arriba.gd -- CARPETA

var _destino: String


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	_capturar()


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_destino.path_join(nombre + ".png"))


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _capturar() -> void:
	_destino = OS.get_cmdline_user_args()[0]
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	await _cuadros(30)
	var arana: Arana = current_scene.get_node("Arana")
	arana.controlada = false
	var jefe: Node3D = current_scene.get_node("Sapo")
	jefe.set("ataca", false)
	jefe.set_physics_process(false)
	arana.colocar(Vector3(4, 0, 10))
	await _cuadros(20)
	arana.tirar_telarana(Vector3(4, Terrario.INTERIOR.end.y, 4))
	await _cuadros(150)
	var pecera := current_scene.find_child("Pecera", true, false) as Pecera
	pecera.set_process(false)
	pecera.mirar_desde_arriba(false)
	await _cuadros(3)
	await _foto("antes")
	pecera.set_process(true)
	await _cuadros(3)
	await _foto("ahora")
	quit()
