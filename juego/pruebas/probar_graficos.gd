extends SceneTree
## Gráficos en Opciones: de entrada todo queda como viene el juego, cada cambio se aplica, y se guarda.
## godot --headless --path juego --script res://pruebas/probar_graficos.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _probar() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ARCHIVO))
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	for i in 10:
		await process_frame
	_comprobar(Graficos.calidad() == 2 and root.msaa_3d == Viewport.MSAA_2X and root.scaling_3d_scale == 1.0, "arranca en Alta, como venía")
	var sol: DirectionalLight3D = e.find_children("Sol", "DirectionalLight3D", true, false)[0]
	var menu: MenuPausa = e.get_node("Arana").find_children("*", "MenuPausa", true, false)[0]
	menu.abrir()
	menu._boton_opciones.pressed.emit()
	menu._boton_graficos.pressed.emit()
	await process_frame
	var g := menu._graficos
	_comprobar(g.visible and not menu._opciones.visible and g._calidad.has_focus(), "Gráficos abre y arranca en Calidad")
	g._calidad.pressed.emit()
	_comprobar(g._calidad.text == "Ultra" and root.msaa_3d == Viewport.MSAA_4X and root.scaling_3d_scale == 1.5, "Ultra se aplica")
	var izquierda := InputEventAction.new()
	izquierda.action = "ui_left"
	izquierda.pressed = true
	g._botones["sombras"].gui_input.emit(izquierda)
	g._botones["sombras"].gui_input.emit(izquierda)
	g._botones["sombras"].gui_input.emit(izquierda)
	_comprobar(not sol.shadow_enabled and g._calidad.text == "A medida", "sin sombras, a los costados")
	var luz := OmniLight3D.new()
	e.add_child(luz)
	luz.shadow_enabled = true
	await process_frame
	_comprobar(not luz.shadow_enabled, "tampoco las luces que aparecen después")
	g._botones["sombras"].pressed.emit()
	_comprobar(sol.shadow_enabled and luz.shadow_enabled, "vuelven")
	g._botones["limite"].pressed.emit()
	g._botones["contador"].pressed.emit()
	_comprobar(Engine.max_fps == 30 and Graficos.valor("contador") == 1, "límite y contador")
	var b := InputEventAction.new()
	b.action = "ui_cancel"
	b.pressed = true
	menu._unhandled_input(b)
	_comprobar(menu._opciones.visible and not g.visible, "B vuelve a Opciones")
	Graficos._valores = {}
	_comprobar(Graficos.valor("limite") == 30 and Graficos.valor("suavizado") == 2, "quedó guardado")
	menu.cerrar()
	Graficos.restaurar()
	_comprobar(Graficos.calidad() == 2 and Engine.max_fps == 0, "Restaurar vuelve a lo de siempre")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ARCHIVO))
	var inicio: MenuInicio = MenuInicio.new()
	root.add_child(inicio)
	await process_frame
	inicio._boton_opciones.pressed.emit()
	inicio._boton_graficos.pressed.emit()
	inicio._unhandled_input(b)
	_comprobar(inicio._opciones.visible and not inicio._graficos.visible, "en el menú de inicio también abre y vuelve")
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
