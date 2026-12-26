extends SceneTree
## Inmortal, en Opciones: arranca apagado; prendido, ni los golpes, ni el veneno, ni la panza del sapo sacan vida,
## pero el golpe se siente igual; queda guardado, y al apagarlo se vuelve a perder vida.
## godot --headless --path juego --script res://pruebas/probar_inmortal.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _abrir(escena: String) -> Node3D:
	var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
	root.add_child(e)
	for i in 10:
		await process_frame
	return e


func _menu(arana: Arana) -> MenuPausa:
	return arana.find_children("*", "MenuPausa", true, false)[0]


func _probar() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ARCHIVO))
	Ajustes._valores = {}
	var e := await _abrir("pelea_escorpion")
	var arana: Arana = e.get_node("Arana")
	var menu := _menu(arana)
	_comprobar(not arana.vida.inmortal and not arana._aviso_inmortal.visible, "arranca apagado")
	menu.abrir()
	menu._ver_opciones(true)
	menu._boton_inmortal.button_pressed = true
	_comprobar(arana.vida.inmortal and arana._aviso_inmortal.visible, "se prende en el momento y avisa en la pantalla")
	menu.cerrar()
	var sentidos := [0]
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: sentidos[0] += 1)
	var golpe := Golpe.new(9999.0)
	golpe.veneno = 50.0
	arana.vida.recibir(golpe)
	for i in 30:
		await physics_frame
	_comprobar(arana.vida.actual == arana.vida.maxima, "ni un golpe mortal ni el veneno sacan vida (%s)" % arana.vida.actual)
	_comprobar(sentidos[0] >= 1, "pero el golpe se siente")
	e.free()

	Ajustes._valores = {}  # como al abrir el juego de nuevo: lo lee del archivo
	e = await _abrir("pelea_sapo")
	arana = e.get_node("Arana")
	_comprobar(arana.vida.inmortal and _menu(arana)._boton_inmortal.button_pressed, "queda guardado para la próxima")
	var panza: EstomagoSapo = e.find_children("*", "EstomagoSapo", true, false)[0]
	panza.entrar(arana)
	for i in 60:
		await physics_frame
	_comprobar(arana.vida.actual == arana.vida.maxima, "la panza del sapo tampoco saca vida")
	menu = _menu(arana)
	menu._boton_inmortal.button_pressed = false
	_comprobar(not arana.vida.inmortal and not arana._aviso_inmortal.visible, "se apaga")
	arana.vida.recibir(Golpe.new(9999.0))
	_comprobar(arana.vida.actual == 0.0, "y vuelve a morir")
	e.free()

	e = await _abrir("casa")
	_comprobar((e.get_node("Arana") as Arana).vida.inmortal, "en la casa se sigue practicando sin perder vida")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ARCHIVO))
	Ajustes._valores = {}
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit(mini(fallas, 1))
