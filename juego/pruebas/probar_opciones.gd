extends SceneTree
## Opciones en la pausa: los deslizadores cambian el volumen de cada bus, y los de Cámara, la vista y la sensibilidad;
## B vuelve atrás y lo elegido queda guardado para la próxima vez.
## godot --headless --path juego --script res://pruebas/probar_opciones.gd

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
	var arana: Arana = e.get_node("Arana")
	var menu: MenuPausa = arana.find_children("*", "MenuPausa", true, false)[0]
	menu.abrir()
	await process_frame
	menu._boton_opciones.pressed.emit()
	await process_frame
	_comprobar(menu._opciones.visible and not menu._principal.visible, "Opciones abre su panel")
	_comprobar(menu._primer_deslizador.has_focus(), "con el mando arranca en el primer deslizador")
	var deslizadores := menu._opciones.find_children("*", "HSlider", true, false)
	_comprobar(deslizadores.size() == MenuPausa.OPCIONES.size(), "un deslizador por opción (%d)" % deslizadores.size())
	(deslizadores[1] as HSlider).value = 0.5
	var musica := AudioServer.get_bus_index(&"Ambiente")
	_comprobar(absf(AudioServer.get_bus_volume_db(musica) - linear_to_db(0.5)) < 0.1, "la música baja a la mitad")
	(deslizadores[2] as HSlider).value = 0.0
	_comprobar(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Efectos")), "los efectos en 0 quedan callados")
	menu._boton_camara.pressed.emit()
	await process_frame
	_comprobar(menu._pagina_camara.visible and not menu._opciones.visible, "Cámara abre su panel")
	_comprobar(menu._desliza_vista.has_focus(), "y arranca en la vista")
	var de_camara := menu._pagina_camara.find_children("*", "HSlider", true, false)
	(de_camara[0] as HSlider).value = 1.0
	_comprobar(is_equal_approx(Ajustes.valor("vista_camara"), 1.0), "la vista queda como al fijar")
	(de_camara[1] as HSlider).value = 2.0
	_comprobar(is_equal_approx(Ajustes.valor("sensibilidad_mouse"), 2.0), "la cámara ya lee el mouse al doble")
	(de_camara[2] as HSlider).value = 0.5
	_comprobar(is_equal_approx(Ajustes.valor("sensibilidad_mando"), 0.5), "y el mando a la mitad")
	var b := InputEventAction.new()
	b.action = "ui_cancel"
	b.pressed = true
	menu._unhandled_input(b)
	_comprobar(menu._opciones.visible and not menu._pagina_camara.visible, "B vuelve de Cámara a Opciones")
	menu._unhandled_input(b)
	_comprobar(menu._principal.visible and not menu._opciones.visible and menu.abierto(), "B vuelve a la pausa")
	var cfg := ConfigFile.new()
	_comprobar(cfg.load(Ajustes.ARCHIVO) == OK, "se guardó el archivo")
	_comprobar(is_equal_approx(cfg.get_value("ajustes", "volumen_musica", 1.0), 0.5), "y tiene la música a la mitad")
	_comprobar(is_equal_approx(cfg.get_value("ajustes", "sensibilidad_mouse", 1.0), 2.0), "y el mouse al doble")
	_comprobar(is_equal_approx(cfg.get_value("ajustes", "vista_camara", 0.0), 1.0), "y la vista elegida")
	Ajustes._valores = {}
	_comprobar(is_equal_approx(Ajustes.valor("sensibilidad_mouse"), 2.0), "al volver a cargar, se acuerda")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ARCHIVO))
	Ajustes._valores = {}
	Ajustes.valor("volumen_general")
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
