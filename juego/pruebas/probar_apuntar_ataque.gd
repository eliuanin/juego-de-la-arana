extends SceneTree
## Cada ataque sale para donde mira la cámara, solo de costado: la araña gira de golpe y pega derecho.
## godot --headless --path juego --script res://pruebas/probar_apuntar_ataque.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


func _tecla(codigo: Key, apretada: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = codigo
	e.pressed = apretada
	Input.parse_input_event(e)


func _yaw_camara() -> float:
	var f := -root.get_camera_3d().global_basis.z
	return atan2(f.x, f.z)


func _probar() -> void:
	var e: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.5)
	var arana: Arana = e.get_node("Arana")
	var cam := root.get_camera_3d()
	arana.controlada = true
	for vuelta: float in [100.0, -150.0]:
		cam.giro += vuelta
		cam.altura = 60.0  # mirando bien para abajo: igual pega de costado
		await _esperar(0.3)
		var antes := arana.rotation.y
		_tecla(KEY_J, true)
		await physics_frame
		await physics_frame
		_tecla(KEY_J, false)
		var dif := absf(angle_difference(arana.rotation.y, _yaw_camara()))
		_comprobar(dif < 0.05 and absf(angle_difference(antes, arana.rotation.y)) > 0.5, "al atacar gira de golpe hacia la cámara (le quedan %.0f grados)" % rad_to_deg(dif))
		_comprobar(absf(arana.rotation.x) < 0.01 and absf(arana.rotation.z) < 0.01, "y no se inclina para arriba ni para abajo")
		await _esperar(0.25)
		_comprobar(absf(angle_difference(arana.rotation.y, _yaw_camara())) < 0.2, "y sigue pegando para ese lado")
		await _esperar(1.2)
	# en medio de un golpe: revolear la cámara y el siguiente sale para el lado nuevo
	_tecla(KEY_J, true)
	await physics_frame
	await physics_frame
	_tecla(KEY_J, false)
	await _esperar(0.18)  # con la hoja cortando
	cam.giro += 120.0
	cam._al_instante()  # como el mouse: la cámara salta al toque
	await physics_frame
	_tecla(KEY_J, true)
	await physics_frame
	await physics_frame
	_tecla(KEY_J, false)
	var t := 0.0
	while absf(angle_difference(arana.rotation.y, _yaw_camara())) > 0.05 and t < 0.6:
		t += 1.0 / 120
		await physics_frame
	_comprobar(t < 0.6, "en medio del combo, el próximo golpe sale para donde se revoleó la cámara (%.2f s)" % t)
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
