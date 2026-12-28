extends SceneTree
## Vencer al escorpión deja su sombrero en la mesita del terrario y su cola colgada, y el sombrero se pone y se saca.
## godot --headless --path juego --script res://pruebas/probar_trofeos.gd

const ARCHIVO := "user://progreso_pruebas.cfg"
var fallas := 0


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _ir_a(escena: String) -> Arana:
	change_scene_to_file("res://terrarios/%s.tscn" % escena)
	await _esperar(0.5)
	return current_scene.get_node("Arana")


func _apretar(accion: String) -> void:
	var e: InputEvent = InputMap.action_get_events(accion)[0].duplicate()
	e.pressed = true
	Input.parse_input_event(e)
	await _esperar(0.1)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await _esperar(0.9)


func _probar() -> void:
	_ver("las pruebas no tocan lo que ganó el jugador", Progreso.archivo == ARCHIVO, Progreso.archivo)
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	var arana := await _ir_a("casa")
	_ver("sin vencerlo no hay mesita ni cola", not current_scene.has_node("Mesita") and not current_scene.has_node("PerchaEscorpion") and not current_scene.has_node("ColaEscorpion"))
	_ver("ni sombrero", arana.sombrero == null)

	arana = await _ir_a("pelea_escorpion")
	arana.vida.recibir(Golpe.new(1000.0))
	await _esperar(0.2)
	_ver("perder no da nada", not Progreso.vencido("escorpion"))
	arana = await _ir_a("pelea_escorpion")
	var jefe: Node3D = current_scene.get_node("Escorpion")
	jefe.ataca = false
	for i in 20:
		jefe.vida.recibir(Golpe.new(jefe.vida.maxima / 10.0))
		await _esperar(0.05)
	_ver("vencerlo queda guardado", Progreso.vencido("escorpion"))
	_ver("y el cartel avisa", "sombrero" in current_scene.cartel.text, current_scene.cartel.text.c_escape())

	Progreso.olvidar()  # como si se cerrara y se abriera el juego
	arana = await _ir_a("casa")
	arana.controlada = false
	_ver("aparecen la mesita y la cola", current_scene.has_node("Mesita") and current_scene.has_node("ColaEscorpion"))
	var mesita: Node3D = current_scene.get_node("Mesita")
	var cola: Node3D = current_scene.get_node("ColaEscorpion")
	var percha: Node3D = current_scene.get_node("PerchaEscorpion")
	_ver("la cola cuelga de su percha, atrás del sombrero", absf(cola.position.x - mesita.position.x) < 1.0 and cola.position.z < mesita.position.z - 2.0 and absf(cola.position.z - percha.position.z) < 0.1)
	_ver("lo del sapo no está hasta vencerlo", not current_scene.has_node("PerchaSapo") and not current_scene.has_node("Pedestal"))
	for x: float in [-6.5, -4.95, 0.0, 4.95, 6.5]:  # entre la percha y el vidrio no se queda trabada
		arana.trepa_caminando = false
		arana.colocar(percha.position + Vector3(x, 0, 3.5))
		arana.direccion = Vector2(0, -1)
		await _esperar(2.0)
		var fondo := arana.global_position
		arana.direccion = Vector2(-signf(x), 1.0).normalized() if x else Vector2(0, 1)
		await _esperar(1.5)
		_ver("sale de atrás de la percha desde x %.1f" % x, arana.global_position.distance_to(fondo) > 2.0, arana.global_position - fondo)
	arana.trepa_caminando = true
	arana.direccion = Vector2.ZERO
	arana.colocar(Vector3.ZERO)
	await _esperar(0.3)
	var apoyado: Node3D = mesita._objeto
	_ver("el sombrero está en la mesita, no puesto", apoyado.visible and arana.sombrero == null)
	await _apretar("usar")
	_ver("de lejos no se lo pone", arana.sombrero == null)
	arana.direccion = Vector2(mesita.position.x, mesita.position.z).normalized()  # caminando derecho hacia ella
	await _esperar(4.0)
	arana.direccion = Vector2.ZERO
	await _esperar(0.3)
	var d := arana.global_position.distance_to(mesita.global_position)
	_ver("la mesita la frena y queda al alcance", d > 2.4 and d < mesita.ALCANCE, d)
	_ver("sale el cartel con la tecla", mesita._cartel.visible and mesita._cartel.text.begins_with("T:"), mesita._cartel.text)
	await _apretar("usar")
	_ver("con T se lo pone", arana.sombrero != null and not apoyado.visible)
	_ver("queda en la cabeza", arana.sombrero.get_child(0).global_position.distance_to(arana.lugar_sombrero().origin) < 0.05)

	Progreso.olvidar()
	arana = await _ir_a("pelea_escorpion")
	_ver("lo lleva a la pelea", arana.sombrero != null)
	arana = await _ir_a("casa")
	arana.controlada = false
	mesita = current_scene.get_node("Mesita")
	_ver("al volver sigue puesto y la mesita vacía", arana.sombrero != null and not mesita._objeto.visible)
	arana.colocar(mesita.position + Vector3(-3.2, 0, 0))
	await _esperar(0.3)
	await _apretar("usar")
	_ver("con T lo deja en la mesita", arana.sombrero == null and mesita._objeto.visible and not Progreso.sombrero_puesto())
	DirAccess.remove_absolute(ARCHIVO)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
