extends SceneTree
## La pelea empieza de nuevo solo con Ctrl + Shift + R: la R sola, o con una sola de las otras dos, no hace nada.
## godot --headless --path juego --script res://pruebas/probar_reiniciar.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


## Aprieta la R con esas teclas y dice si la pelea empezó de nuevo.
func _reinicia(ctrl: bool, shift: bool) -> bool:
	var antes := current_scene.get_instance_id()
	var e := InputEventKey.new()
	e.physical_keycode = KEY_R
	e.ctrl_pressed = ctrl
	e.shift_pressed = shift
	e.pressed = true
	Input.parse_input_event(e)
	for i in 10:
		await process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await process_frame
	return current_scene.get_instance_id() != antes


func _probar() -> void:
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	for i in 10:
		await process_frame
	_comprobar(not await _reinicia(false, false), "la R sola no hace nada")
	_comprobar(not await _reinicia(false, true), "Shift + R tampoco")
	_comprobar(not await _reinicia(true, false), "Ctrl + R tampoco")
	_comprobar(await _reinicia(true, true), "Ctrl + Shift + R empieza la pelea de nuevo")
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
