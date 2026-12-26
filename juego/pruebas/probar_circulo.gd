extends SceneTree
## Va del terrario a la cueva de los portales, de ahí a cada pelea, y vuelve, caminando hasta cada círculo.
## godot --headless --path juego --script res://pruebas/probar_circulo.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


## Camina hasta un punto. Con "pasar", sigue de largo sin frenar.
func _ir(lugar: Vector3, limite := 8.0, pasar := false) -> void:
	var escena := current_scene
	var arana: Arana = escena.get_node("Arana")
	arana.controlada = false
	arana.corriendo = true
	for i in int(limite * 120):
		await physics_frame
		if current_scene != escena:
			return
		var d := lugar - arana.global_position
		var falta := Vector2(d.x, d.z)
		if falta.length() < 0.4:
			break
		arana.direccion = falta.normalized()
	if not pasar:
		arana.direccion = Vector2.ZERO


## Del terrario a la sala de los portales, entrando a la madriguera.
func _a_la_cueva() -> void:
	await _ir((current_scene.get_node("Madriguera/EntradaCueva") as Node3D).global_position)
	await _esperar(1.5)


func _probar() -> void:
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(1.5)
	_ver("al empezar no entra sola", current_scene.name == "Casa")
	_ver("en el terrario queda un solo círculo", current_scene.find_children("*", "Circulo", true, false).size() == 1)
	await _a_la_cueva()
	_ver("la madriguera lleva a la sala de los portales", current_scene.name == "Cueva", current_scene.name)
	_ver("la sala usa su tamaño", Terrario.INTERIOR.size == Vector3(44, 11, 44))
	await _esperar(1.0)
	_ver("en la sala no entra sola a nada", current_scene.name == "Cueva")
	await _ir(current_scene.get_node("Salida").position)
	await _esperar(1.5)
	_ver("la salida vuelve al terrario", current_scene.name == "Casa", current_scene.name)
	var arana: Arana = current_scene.get_node("Arana")
	var cuevita: Madriguera = current_scene.get_node("Madriguera")
	_ver("y aparece en la boca de la madriguera", arana.global_position.distance_to(cuevita.to_global(Madriguera.SALE)) < 1.0, arana.global_position)
	_ver("de espaldas a ella", arana.global_basis.z.dot(cuevita.global_basis.z) > 0.95)
	await _a_la_cueva()

	var portales := current_scene.get_node("Terrario/Portales").get_children()
	_ver("hay un portal por jefe, y el gecko todavía sin estatua", portales.size() == 4 and portales.all(func(p: PortalJefe) -> bool: return (p.estatua == null) == (p.name == &"Gecko")))
	for i in portales.size():
		for j in i:
			if portales[i].estatua and portales[j].estatua:
				_ver("%s y %s no se tocan" % [portales[j].name, portales[i].name], (portales[i].figura as Node3D).global_position.distance_to(portales[j].figura.global_position) > 7.5)
	var c: Vector3 = (portales[0] as Node3D).global_position
	await _ir(c + Vector3(3.2, 0, 1.0))
	await _ir(c + Vector3(0.5, 0, 3.2), 8.0, true)
	await _esperar(0.4)
	_ver("al pasar por el borde no entra", current_scene.name == "Cueva", current_scene.name)

	var tamanos := {"Gecko": Vector3(58, 16, 46), "Sapo": Vector3(96, 16, 64), "Mantis": Vector3(48, 15, 38), "Escorpion": Vector3(52, 18, 42)}
	for jefe: String in tamanos:
		if current_scene.name == "Casa":
			await _a_la_cueva()
		await _ir((current_scene.get_node("Terrario/Portales/" + jefe) as Node3D).global_position)
		await _esperar(1.5)
		_ver("el portal de %s lleva a su pelea" % jefe, current_scene.name == "Pelea" + jefe, current_scene.name)
		if current_scene.name != "Pelea" + jefe:
			break
		current_scene.get_node(jefe).ataca = false  # que la deje irse
		_ver("y usa su tamaño", Terrario.INTERIOR.size == tamanos[jefe])
		await _esperar(1.0)
		_ver("en la pelea no sale sola", current_scene.name == "Pelea" + jefe)
		await _ir(current_scene.get_node("Salida").position, 20.0)
		await _esperar(1.5)
		_ver("y de ahí se vuelve al terrario", current_scene.name == "Casa", current_scene.name)
		_ver("que recupera su tamaño", Terrario.INTERIOR.size == Vector3(52, 11.2, 34))
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
