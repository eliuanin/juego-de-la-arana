extends SceneTree
## La pausa: Esc o el botón Menú del mando congelan el juego, y otra vez lo siguen.
## godot --headless --path juego --script res://pruebas/probar_pausa.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _apretar(evento: InputEvent) -> void:
	evento.pressed = true
	Input.parse_input_event(evento)
	await process_frame
	await process_frame
	evento.pressed = false
	Input.parse_input_event(evento)
	await process_frame


func _probar() -> void:
	for escena: String in ["casa", "pelea_escorpion", "pelea_sapo"]:
		var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
		root.add_child(e)
		for i in 10:
			await process_frame
		var arana: Arana = e.get_node("Arana")
		var menu: MenuPausa = arana.find_children("*", "MenuPausa", true, false)[0]
		var esc := InputEventKey.new()
		esc.physical_keycode = KEY_ESCAPE
		await _apretar(esc)
		var antes := arana.global_position
		arana.direccion = Vector2(1, 0)
		for i in 30:
			await process_frame
		_comprobar(paused and menu.abierto() and arana.global_position == antes, "%s: Esc pausa y la araña no se mueve" % escena)
		var boton := InputEventJoypadButton.new()
		boton.button_index = JOY_BUTTON_START
		boton.device = 1
		await _apretar(boton)
		_comprobar(not paused and not menu.abierto(), "%s: el botón Menú del mando sigue el juego" % escena)
		await _apretar(boton)
		_comprobar(paused and menu.abierto(), "%s: y también pausa" % escena)
		menu.cerrar()
		arana.direccion = Vector2.ZERO
		e.queue_free()
		await process_frame
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
