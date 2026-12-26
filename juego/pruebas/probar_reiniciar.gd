extends SceneTree
## La pelea empieza de nuevo solo con Ctrl + Shift + R: la R sola, o con una sola de las otras dos, no hace nada.
## Cuando la pelea terminó alcanza con Enter o un botón del mando, pero no apenas aparece el cartel.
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


## Aprieta ese botón (una tecla, o uno del mando) y dice si la pelea empezó de nuevo.
func _con_uno(cual: int, de_mando := false) -> bool:
	var antes := current_scene.get_instance_id()
	var e: InputEvent
	if de_mando:
		e = InputEventJoypadButton.new()
		e.button_index = cual
	else:
		e = InputEventKey.new()
		e.physical_keycode = cual
	e.pressed = true
	Input.parse_input_event(e)
	for i in 10:
		await process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await process_frame
	return current_scene.get_instance_id() != antes


func _vencer(a_quien: Node) -> void:
	for i in 10:
		await process_frame
	a_quien.vida.recibir(Golpe.new(99999.0))
	await process_frame


func _probar() -> void:
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	for i in 10:
		await process_frame
	_comprobar(not await _reinicia(false, false), "la R sola no hace nada")
	_comprobar(not await _reinicia(false, true), "Shift + R tampoco")
	_comprobar(not await _reinicia(true, false), "Ctrl + R tampoco")
	_comprobar(await _reinicia(true, true), "Ctrl + Shift + R empieza la pelea de nuevo")
	for i in 10:
		await process_frame
	_comprobar(not await _con_uno(KEY_ENTER), "peleando, Enter no hace nada")
	await _vencer(current_scene.arana)
	_comprobar("Enter" in current_scene.cartel.text, "vencida, el cartel lo dice")
	_comprobar(not await _con_uno(KEY_ENTER), "apenas aparece el cartel todavía no")
	await create_timer(1.1, true, false, true).timeout
	_comprobar(not await _reinicia(false, false), "la R sola sigue sin hacer nada")
	_comprobar(await _con_uno(KEY_ENTER), "después, Enter empieza de nuevo")
	await _vencer(current_scene.arana)
	await create_timer(1.1, true, false, true).timeout
	_comprobar(await _con_uno(JOY_BUTTON_A, true), "y la A del mando también")
	await _vencer(current_scene.jefe)
	await create_timer(1.1, true, false, true).timeout
	_comprobar(not await _con_uno(JOY_BUTTON_BACK, true), "mientras muere el jefe, Vista saltea la escena y no empieza de nuevo")
	await create_timer(1.1, true, false, true).timeout
	_comprobar(not await _con_uno(JOY_BUTTON_A, true), "si ganó, la A es saltar")
	_comprobar(await _con_uno(JOY_BUTTON_BACK, true), "  y empieza de nuevo con Vista")
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
