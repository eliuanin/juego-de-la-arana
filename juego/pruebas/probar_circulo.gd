extends SceneTree
## Va del terrario a la cueva de los portales, de ahí a cada pelea, y vuelve: por las bocas (boca.gd), desafiando
## a cada estatua (desafio.gd) y por el círculo de salida.
## godot --headless --path juego --script res://pruebas/probar_circulo.gd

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
	await _por_la_boca("Madriguera/EntradaCueva")


## Camina para adentro de esa boca, y espera a que termine de salir del otro lado.
func _por_la_boca(cual: String) -> void:
	var boca: Boca = current_scene.get_node(cual)
	var escena := current_scene
	await _ir(boca.to_global(Vector3(0, 0, boca.largo + 3.0)))
	await _ir(boca.global_position, 5.0)
	while current_scene == escena and boca.ocupada():
		await physics_frame
	if current_scene == escena:
		return
	while not current_scene:
		await physics_frame
	await _esperar(4.0)


func _probar() -> void:
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(1.5)
	_ver("al empezar no entra sola", current_scene.name == "Casa")
	_ver("en el terrario no quedan círculos", current_scene.find_children("*", "Circulo", true, false).is_empty())
	var entrada: Boca = current_scene.get_node("Madriguera/EntradaCueva")
	for x: float in [7.0, -7.0]:
		await _ir(entrada.to_global(Vector3(x, 0, entrada.largo + 1.2)))
	_ver("pasando por delante de la boca no entra", not entrada.ocupada() and current_scene.name == "Casa")
	await _a_la_cueva()
	_ver("la madriguera lleva a la sala de los portales", current_scene.name == "Cueva", current_scene.name)
	var salida: Boca = current_scene.get_node("Salida")
	_ver("sale caminando por el túnel y queda libre", not salida.ocupada() and current_scene.get_node("Arana").is_physics_processing()
			and salida.to_local(current_scene.get_node("Arana").global_position).distance_to(Vector3(0, 0, salida.sale_hasta)) < 1.0)
	_ver("la sala usa su tamaño", Terrario.INTERIOR.size == Vector3(44, 11, 44))
	await _esperar(1.0)
	_ver("en la sala no entra sola a nada", current_scene.name == "Cueva")
	await _por_la_boca("Salida")
	_ver("la salida vuelve al terrario", current_scene.name == "Casa", current_scene.name)
	var arana: Arana = current_scene.get_node("Arana")
	var cuevita: Madriguera = current_scene.get_node("Madriguera")
	_ver("y sale de la madriguera", not cuevita.boca.ocupada() and arana.global_position.distance_to(cuevita.boca.to_global(Vector3(0, 0, cuevita.boca.sale_hasta))) < 1.0, arana.global_position)
	_ver("de espaldas a ella", arana.global_basis.z.dot(cuevita.global_basis.z) > 0.95)
	await _a_la_cueva()

	var portales := current_scene.get_node("Terrario/Portales").get_children()
	_ver("hay un portal por jefe, con su estatua", portales.size() == 7 and portales.all(func(p: PortalJefe) -> bool: return p.estatua != null))
	for i in portales.size():
		for j in i:
			if portales[i].estatua and portales[j].estatua:
				_ver("%s y %s no se tocan" % [portales[j].name, portales[i].name], (portales[i].figura as Node3D).global_position.distance_to(portales[j].figura.global_position) > 7.5)
	_ver("en la sala no quedan círculos", current_scene.find_children("*", "Circulo", true, false).is_empty())
	await _ir(Vector3.ZERO)
	_ver("lejos de las estatuas la tecla no hace nada", portales.all(func(p: PortalJefe) -> bool: return not p.desafio.usar() and not p.desafio._cartel.visible))
	await _ir((portales[0] as Node3D).global_position)
	await _esperar(1.5)
	_ver("parada adelante no entra sola", current_scene.name == "Cueva" and portales[0].desafio.paso == Desafio.Paso.NADA)
	_ver("se ve la tecla, solo en la suya", portales.filter(func(p: PortalJefe) -> bool: return p.desafio._cartel.visible) == [portales[0]], portales[0].desafio._cartel.text)
	_ver("y solo esa se puede desafiar", portales.filter(func(p: PortalJefe) -> bool: return p.desafio.puede(current_scene.get_node("Arana"))) == [portales[0]])

	var tamanos := {"Gekko": Vector3(58, 13, 46), "Sapo": Vector3(96, 16, 64), "Mantis": Vector3(48, 15, 38), "Escorpion": Vector3(52, 18, 42), "Kiyohime": Vector3(84, 18, 60)}
	for jefe: String in tamanos:
		if current_scene.name == "Casa":
			await _a_la_cueva()
		await _ir((current_scene.get_node("Terrario/Portales/" + jefe) as Node3D).global_position)
		var tecla := InputEventAction.new()
		tecla.action = "usar"
		tecla.pressed = true
		Input.parse_input_event(tecla)
		await _esperar(5.0)
		_ver("la estatua de %s lleva a su pelea" % jefe, current_scene.name == "Pelea" + jefe, current_scene.name)
		if current_scene.name != "Pelea" + jefe:
			break
		current_scene.get_node(jefe).ataca = false  # que la deje irse
		_ver("y usa su tamaño", Terrario.INTERIOR.size == tamanos[jefe])
		await _esperar(1.0)
		_ver("en la pelea no sale sola", current_scene.name == "Pelea" + jefe)
		var puerta: SalidaJefe = current_scene.get_node("Salida")
		puerta.abrir()  # se abre sola al vencerlo: eso lo mira probar_salidas.gd
		current_scene.get_node("Arana").colocar(puerta.to_global(Vector3(0, 0, puerta.largo + 6.0)))
		await _por_la_boca("Salida")
		_ver("y de ahí se vuelve al terrario", current_scene.name == "Casa", current_scene.name)
		_ver("que recupera su tamaño", Terrario.INTERIOR.size == Vector3(52, 11.2, 34))
	# Suigetsu todavía no pelea: su estatua lleva a mirar a los dos peces, y se vuelve por el círculo
	if fallas == 0:
		await _a_la_cueva()
		await _ir((current_scene.get_node("Terrario/Portales/Suigetsu") as Node3D).global_position)
		_ver("la estatua de Suigetsu se puede desafiar", current_scene.get_node("Terrario/Portales/Suigetsu").desafio.usar())
		await _esperar(5.0)
		_ver("y lleva a ver a los dos peces", current_scene.name == "VerSuigetsu", current_scene.name)
		if current_scene.name == "VerSuigetsu":
			_ver("la araña queda parada en la hoja del medio", absf(current_scene.get_node("Arana").global_position.y - 0.35) < 0.1, current_scene.get_node("Arana").global_position)
			# hasta la hoja de la salida se va saltando (probar_arena_suigetsu.gd); acá se camina por ella
			current_scene.get_node("Arana").colocar(Vector3(23, 0.35, 17.5))
			await _ir(current_scene.get_node("Salida").global_position)
			await _esperar(2.5)
			_ver("y de ahí se vuelve al terrario", current_scene.name == "Casa", current_scene.name)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
