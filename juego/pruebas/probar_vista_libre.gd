extends SceneTree
## La vista libre que se elige en Opciones > Cámara: en 0 es la normal y en 1 queda igual que al fijar a un enemigo.
## En pausa se ve el cambio sin soltar al fijado, y contra una pared no se va para el otro lado.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_vista_libre.gd

var fallas := 0
var arana: Arana
var cam: CamaraArana


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


## Dónde queda la cámara vista desde la araña.
func _lugar() -> Vector3:
	return cam.global_position - arana.global_position


func _probar() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ARCHIVO))
	Ajustes._valores = {}
	for jefe: String in ["escorpion", "sapo", "mantis"]:
		await _probar_jefe(jefe)
	Ajustes.poner("vista_camara", 0.0)
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit(mini(fallas, 1))


func _probar_jefe(jefe: String) -> void:
	print(jefe)
	Ajustes.poner("vista_camara", 0.0)
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % jefe).instantiate()
	root.add_child(e)
	await _esperar(0.2)
	arana = e.get_node("Arana")
	cam = e.get_node("CamaraArana")
	var malo: Node3D = e.get_node(jefe.capitalize())
	arana.vida.inmortal = true
	arana.controlada = false
	malo.process_mode = Node.PROCESS_MODE_DISABLED
	cam.presentar(null)
	malo.global_position = Vector3(0, 0, -6)
	arana.colocar(Vector3(0, 0, 6))
	cam.giro = 0.0
	cam.altura = 26.0
	await _esperar(2.5)
	var normal := _lugar()
	var esperada := Vector3(CamaraArana.HOMBRO, 1.0 + 8.5 * sin(deg_to_rad(26.0)), 8.5 * cos(deg_to_rad(26.0)))
	_comprobar(normal.distance_to(esperada) < 0.15, "en 0 es la de siempre (%s)" % normal)

	cam.fijar(malo)
	await _esperar(2.5)
	var fija := _lugar()
	var fija_mira := -cam.global_basis.z
	cam.soltar()
	Ajustes.poner("vista_camara", 1.0)
	await _esperar(2.5)
	_comprobar(_lugar().distance_to(fija) < 0.4, "en 1 queda donde al fijar (%s y %s)" % [_lugar(), fija])
	_comprobar(rad_to_deg((-cam.global_basis.z).angle_to(fija_mira)) < 3.0, "y mira para el mismo lado")
	Ajustes.poner("vista_camara", 0.5)
	await _esperar(2.0)
	var mitad := _lugar()
	_comprobar(mitad.y > normal.y + 0.1 and mitad.y < fija.y - 0.1, "en la mitad queda entre las dos")

	# girar responde en el acto: la cámara mira siempre para donde dice el giro
	Ajustes.poner("vista_camara", 1.0)
	await _esperar(2.0)
	var salto := 0.0
	for i in 60:
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(15, 0)
		cam.giro -= m.relative.x * CamaraArana.SENSIBILIDAD_MOUSE
		cam._al_instante()
		await process_frame
		await process_frame
		salto = maxf(salto, absf(wrapf(rad_to_deg(cam.global_rotation.y) - cam.giro, -180.0, 180.0)))
	_comprobar(salto < 1.0, "al girar la cámara no se atrasa (%.2f grados)" % salto)

	# de frente a una pared
	var borde := Terrario.INTERIOR.position.z
	arana.colocar(Vector3(0, 0, borde + 1.5))
	cam.giro = 0.0
	await _esperar(1.5)
	_comprobar(arana.global_position.z - cam._adelanto_libre > borde - 0.1, "contra la pared la mirada no la pasa (%.1f)" % cam._adelanto_libre)

	# en pausa, con el jefe fijado, se ve el cambio y no lo suelta
	arana.colocar(Vector3(0, 0, 6))
	Ajustes.poner("vista_camara", 0.0)
	cam.fijar(malo)
	await _esperar(2.0)
	var menu: MenuPausa = arana.find_children("*", "MenuPausa", true, false)[0]
	menu.abrir()
	menu._ver_opciones(true)
	menu._ver_camara(true)
	for i in 240:
		await process_frame
	var en_pausa := _lugar()
	menu._desliza_vista.value = 1.0
	for i in 240:
		await process_frame
	_comprobar(en_pausa.distance_to(normal) < 0.3 and _lugar().distance_to(fija) < 0.6, "en pausa se ve el cambio en el momento")
	menu.cerrar()
	await _esperar(1.5)
	_comprobar(cam.fijado == malo and _lugar().distance_to(fija) < 0.3, "al seguir, continúa fijada donde estaba")
	e.queue_free()
	await _esperar(0.1)
