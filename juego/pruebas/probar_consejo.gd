extends SceneTree
## El muñeco explica el parry y los ataques rojos cuando la araña se acerca, con la tecla que esté puesta.
## godot --headless --path juego --fixed-fps 60 --script res://pruebas/probar_consejo.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	var arana: Arana = casa.get_node("Arana")
	var muneco: Muneco = casa.get_node("Muneco")
	var consejo: ConsejoMuneco = muneco.get_node("Consejo")
	arana.controlada = false
	muneco.palo.activo = false

	arana.colocar(muneco.global_position + Vector3(9, 0, 0))
	await _cuadros(60)
	_comprobar(not consejo._globo.visible, "de lejos no dice nada")
	arana.colocar(muneco.global_position + Vector3(3, 0, 0))
	await _cuadros(60)
	_comprobar(consejo._globo.visible and consejo._globo.modulate.a == 1.0, "al acercarse habla")
	var dice := consejo._texto.get_parsed_text()
	_comprobar(dice.contains("Con F hacés parry") and dice.contains("rojos no se pueden desviar"), "dice: " + dice.replace("\n", " / "))
	_comprobar(root.get_visible_rect().encloses(consejo._globo.get_rect()), "el globo entra en la pantalla")

	consejo._ubicar(Vector2(300, 150))
	_comprobar(not consejo._globo.get_rect().intersects(Rect2(Vector2.ZERO, ConsejoMuneco.BARRAS)), "no tapa las barras")

	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_H
	Ajustes.cambiar_control("desviar", tecla)
	await _cuadros(2)
	_comprobar(consejo._texto.get_parsed_text().contains("Con H "), "si se cambia la tecla, dice la nueva")
	InputMap.load_from_project_settings()

	arana.colocar(muneco.global_position + Vector3(9, 0, 0))
	await _cuadros(60)
	_comprobar(not consejo._globo.visible, "al irse se calla")
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
