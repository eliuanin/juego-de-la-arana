extends SceneTree
## El menú de inicio: carga de fondo, deja entrar a Opciones y Controles, y Jugar lleva al terrario.
## godot --headless --path juego --script res://pruebas/probar_inicio.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _probar() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ARCHIVO))
	_comprobar(ProjectSettings.get_setting("application/run/main_scene") == "res://inicio/inicio.tscn", "el juego abre en el menú")
	change_scene_to_file("res://inicio/inicio.tscn")
	while current_scene == null:
		await process_frame
	var menu: MenuInicio = current_scene.find_children("*", "MenuInicio", true, false)[0]
	_comprobar(menu.abierto() and menu._jugar.disabled, "Jugar espera a que termine de cargar")
	menu._boton_opciones.pressed.emit()
	menu._boton_controles.pressed.emit()
	await process_frame
	_comprobar(menu._controles.visible and not paused, "Controles se puede ver mientras carga")
	var b := InputEventAction.new()
	b.action = "ui_cancel"
	b.pressed = true
	menu._unhandled_input(b)
	menu._unhandled_input(b)
	menu._unhandled_input(b)
	_comprobar(menu._principal.visible and menu.abierto(), "B vuelve al inicio y no lo cierra")
	var empezo := Time.get_ticks_msec()
	while not menu.cargado and Time.get_ticks_msec() - empezo < 120000:
		await process_frame
	print("  cargó en %d ms" % (Time.get_ticks_msec() - empezo))
	_comprobar(menu.cargado and not menu._jugar.disabled and menu._jugar.has_focus(), "al terminar, Jugar queda elegido")
	_comprobar(MenuInicio._guardadas.size() == menu._lista().size(), "cargó todo (%d escenas)" % MenuInicio._guardadas.size())
	menu._jugar.pressed.emit()
	for i in 20:
		await process_frame
	_comprobar(current_scene != null and current_scene.scene_file_path == "res://terrarios/casa.tscn", "Jugar entra al terrario")
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit(0 if fallas == 0 else 1)
