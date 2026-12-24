extends SceneTree
## Va del terrario a cada pelea y vuelve, caminando hasta cada círculo.
## godot --headless --path juego --script res://pruebas/probar_circulo.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


## Camina hasta un punto. Con "pasar", sigue de largo sin frenar.
func _ir(lugar: Vector3, limite := 8.0, pasar := false) -> void:
	var escena := current_scene
	var arana: Arana = escena.get_node("Arana")
	arana.controlada = false
	arana.corriendo = true
	for i in int(limite * 120):
		await physics_frame
		if current_scene != escena:
			return
		var d := lugar - arana.global_position
		var falta := Vector2(d.x, d.z)
		if falta.length() < 0.4:
			break
		arana.direccion = falta.normalized()
	if not pasar:
		arana.direccion = Vector2.ZERO


func _probar() -> void:
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(1.5)
	_ver("al empezar no entra sola", current_scene.name == "Casa")
	var c: Vector3 = current_scene.get_node("EntradaEscorpion").position
	await _ir(c + Vector3(0, 0, -2.5))
	await _ir(c + Vector3(-2.5, 0, 0), 8.0, true)
	await _esperar(0.5)
	_ver("al pasar por el borde no entra", current_scene.name == "Casa")
	await _ir(c)
	await _esperar(1.5)
	_ver("el círculo lleva a la pelea", current_scene.name == "PeleaEscorpion", current_scene.name)
	current_scene.get_node("Escorpion").ataca = false  # que la deje irse
	_ver("la arena usa su tamaño", Terrario.INTERIOR.size == Vector3(52, 18, 42))
	await _esperar(1.5)
	_ver("en la pelea no sale sola", current_scene.name == "PeleaEscorpion")
	await _ir(current_scene.get_node("Salida").position)
	await _esperar(1.5)
	_ver("el otro círculo vuelve al terrario", current_scene.name == "Casa", current_scene.name)
	_ver("el terrario recupera su tamaño", Terrario.INTERIOR.size == Vector3(52, 11.2, 34))
	await _ir(current_scene.get_node("EntradaSapo").position)
	await _esperar(1.5)
	_ver("el círculo del sapo lleva al sapo", current_scene.name == "PeleaSapo", current_scene.name)
	current_scene.get_node("Sapo").ataca = false  # que la deje irse
	_ver("el terrario del sapo usa su tamaño", Terrario.INTERIOR.size == Vector3(96, 16, 64))
	await _ir(current_scene.get_node("Salida").position, 20.0)
	await _esperar(1.5)
	_ver("y también se vuelve", current_scene.name == "Casa", current_scene.name)
	await _ir(current_scene.get_node("EntradaMantis").position)
	await _esperar(1.5)
	_ver("el círculo de la mantis lleva a la mantis", current_scene.name == "PeleaMantis", current_scene.name)
	await _ir(current_scene.get_node("Salida").position, 20.0)
	await _esperar(1.5)
	_ver("y de ahí también se vuelve", current_scene.name == "Casa", current_scene.name)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
