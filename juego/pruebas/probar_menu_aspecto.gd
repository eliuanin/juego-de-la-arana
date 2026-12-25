extends SceneTree
## El aspecto del menú de pausa: la hoja entra entera en la pantalla en Pausa, Opciones, Cámara y Controles,
## y el mouse arriba de un botón lo elige (así hay una sola pincelada, la del mouse o la del mando).
## godot --headless --path juego --script res://pruebas/probar_menu_aspecto.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _entra(menu: MenuPausa, pagina: String) -> void:
	for i in 3:
		await process_frame
	var hoja: Control = menu._hoja
	# La pantalla más chica que deja el juego es de 1280 x 720 (se estira para lo que sobre).
	var tamano := hoja.get_global_rect().size
	_comprobar(tamano.x <= 1240.0 and tamano.y <= 690.0, "%s: la hoja entra en 1280 x 720 (mide %s)" % [pagina, tamano])


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	for i in 10:
		await process_frame
	var menu: MenuPausa = e.get_node("Arana").find_children("*", "MenuPausa", true, false)[0]
	menu.abrir()
	await _entra(menu, "Pausa")
	_comprobar(menu._continuar.has_focus(), "arranca en Continuar")
	menu._boton_opciones.mouse_entered.emit()
	_comprobar(menu._boton_opciones.has_focus() and not menu._continuar.has_focus(), "el mouse arriba de Opciones lo elige")
	var tema: Theme = menu._fondo.theme
	_comprobar(tema.get_stylebox("focus", "Button") is StyleBoxTexture, "el elegido lleva la pincelada")
	_comprobar(tema.get_stylebox("normal", "Button") is StyleBoxEmpty, "los demás van sin caja")
	menu._ver_opciones(true)
	await _entra(menu, "Opciones")
	menu._ver_camara(true)
	await _entra(menu, "Cámara")
	menu._ver_camara(false)
	menu._ver_controles(true)
	await _entra(menu, "Controles")
	var teclas := menu._controles.find_children("*", "Button", true, false).filter(
			func(b: Button) -> bool: return b.theme_type_variation == &"Tecla")
	_comprobar(teclas.size() == Ajustes.CONTROLES.size() * 2, "cada control tiene sus dos teclas (%d)" % teclas.size())
	menu.cerrar()
	_comprobar(not menu.abierto() and not paused, "se cierra")
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
