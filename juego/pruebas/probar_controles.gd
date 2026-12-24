extends SceneTree
## Controles en Opciones: se elige una acción, se aprieta lo nuevo y queda; si ya lo usaba otra, se
## intercambian; Restaurar vuelve a los de siempre, y todo queda guardado.
## godot --headless --path juego --script res://pruebas/probar_controles.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in maxi(1, roundi(s * 60)):
		await process_frame


func _evento(e: InputEvent) -> void:
	e.set("pressed", true)
	Input.parse_input_event(e)
	await _esperar(0.05)
	e.set("pressed", false)
	Input.parse_input_event(e)
	await _esperar(0.05)


func _tecla(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


func _boton(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


func _tiene(accion: String, e: InputEvent) -> bool:
	return InputMap.action_get_events(accion).any(func(x: InputEvent) -> bool: return Ajustes._mismo(x, e))


func _probar() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ARCHIVO))
	var e: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.2)
	var menu: MenuPausa = e.get_node("Arana").find_children("*", "MenuPausa", true, false)[0]
	menu.abrir()
	menu._boton_opciones.pressed.emit()
	menu._boton_controles.pressed.emit()
	await _esperar(0.1)
	var c := menu._controles
	_comprobar(c.visible and not menu._opciones.visible, "Controles abre su panel")
	_comprobar(c._botones["dash"][0].text == "Shift" and c._botones["dash"][1].text == "B", "el dash muestra Shift y B")
	# teclado: el dash pasa a K
	c._botones["dash"][0].pressed.emit()
	await _esperar(0.3)
	_comprobar(c.esperando(), "espera la tecla nueva")
	await _evento(_tecla(KEY_K))
	_comprobar(_tiene("dash", _tecla(KEY_K)) and not _tiene("dash", _tecla(KEY_SHIFT)), "el dash ahora es K")
	_comprobar(c._botones["dash"][0].text == "K", "y se ve K")
	# K a saltar: se intercambian
	c._botones["saltar"][0].pressed.emit()
	await _esperar(0.3)
	await _evento(_tecla(KEY_K))
	_comprobar(_tiene("saltar", _tecla(KEY_K)) and _tiene("dash", _tecla(KEY_SPACE)), "darle K a saltar le pasa Espacio al dash")
	# mando: atacar pasa a B, el dash se queda con X
	c._botones["atacar"][1].pressed.emit()
	await _esperar(0.3)
	await _evento(_boton(JOY_BUTTON_B))
	_comprobar(_tiene("atacar", _boton(JOY_BUTTON_B)) and _tiene("dash", _boton(JOY_BUTTON_X)), "atacar con B le pasa X al dash")
	_comprobar(menu.abierto() and c.visible, "B se usó para el control, no cerró nada")
	# Esc cancela
	c._botones["comer"][0].pressed.emit()
	await _esperar(0.3)
	await _evento(_tecla(KEY_ESCAPE))
	_comprobar(not c.esperando() and _tiene("comer", _tecla(KEY_G)) and menu.abierto(), "Esc cancela y deja G para comer")
	# guardado y vuelto a cargar
	var cfg := ConfigFile.new()
	cfg.load(Ajustes.ARCHIVO)
	_comprobar(cfg.has_section_key("controles", "dash") and not cfg.has_section_key("controles", "comer"), "guarda solo lo cambiado")
	InputMap.load_from_project_settings()
	Ajustes._valores = {}
	Ajustes._controles_cargados = false
	Ajustes.valor("volumen_general")
	_comprobar(_tiene("saltar", _tecla(KEY_K)) and _tiene("atacar", _boton(JOY_BUTTON_B)), "al volver a abrir el juego se acuerda")
	# restaurar
	c._restaurar()
	_comprobar(_tiene("dash", _tecla(KEY_SHIFT)) and _tiene("saltar", _tecla(KEY_SPACE)) and _tiene("atacar", _boton(JOY_BUTTON_X)), "Restaurar vuelve a los de siempre")
	cfg = ConfigFile.new()
	cfg.load(Ajustes.ARCHIVO)
	_comprobar(not cfg.has_section("controles"), "y borra los guardados")
	c.volver.emit()
	_comprobar(menu._opciones.visible, "Volver va a Opciones")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ARCHIVO))
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
