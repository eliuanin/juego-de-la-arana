extends SceneTree
## Tira telarañas a todos lados y comprueba dónde quedan.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_telarana.gd

var fallas := 0
var ultima: Array = []


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	var arana: Arana = casa.get_node("Arana")
	var terrario: Terrario = casa.get_node("Terrario")
	arana.controlada = false
	arana.telarana.pegada.connect(func(p: Vector3, n: Vector3, c: Node3D) -> void: ultima = [p, n, c])
	await _esperar(30)

	var destinos := {
		"pared del fondo": [Vector3(1, 3, -21), 2, -17.17], "frente": [Vector3(1, 3, 21), 2, 17.17],
		"pared izquierda": [Vector3(-30, 3, 0), 0, -26.17], "pared derecha": [Vector3(30, 3, 0), 0, 26.17],
		"techo": [Vector3(0.5, 16, 0.5), 1, 11.17], "piso": [Vector3(2.5, 0, 2.5), 1, 0.0]}
	for nombre: String in destinos:
		ultima = []
		arana.colocar(Vector3.ZERO)
		var d: Array = destinos[nombre]
		arana.tirar_telarana(d[0])
		await _esperar(160)
		_comprobar(not ultima.is_empty() and absf(ultima[0][d[1]] - d[2]) < 0.08, "se pega en: %s %s" % [nombre, ultima[0] if ultima else "nada"])

	ultima = []
	arana.colocar(Vector3.ZERO)
	arana.tirar_telarana(casa.get_node("Muneco").global_position + Vector3.UP * 1.2)
	await _esperar(80)
	_comprobar(not ultima.is_empty() and ultima[2] is Muneco, "se pega en el muñeco si está en el medio")

	arana.colocar(Vector3.ZERO)
	await _duracion(arana, casa)

	await _enganches(arana, casa)

	# con el mando de Xbox: el gatillo derecho (RT) tira la telaraña
	arana.colocar(Vector3.ZERO)
	arana.controlada = true
	await _esperar(80)
	ultima = []
	var gatillo := InputEventJoypadMotion.new()
	gatillo.device = 1
	gatillo.axis = JOY_AXIS_TRIGGER_RIGHT
	gatillo.axis_value = 1.0
	Input.parse_input_event(gatillo)
	await _esperar(60)
	gatillo.axis_value = 0.0
	Input.parse_input_event(gatillo)
	_comprobar(not ultima.is_empty(), "el gatillo derecho del mando tira la telaraña")
	arana.controlada = false
	arana.colocar(Vector3.ZERO)

	# la puntería no se confunde con el vidrio que está pegado a la cámara
	var afuera := terrario.punto_apuntado(Vector3(0, 3, 28), Vector3(0, 0, -1))
	_comprobar(absf(afuera.z + 17.0) < 0.1, "apuntando desde afuera llega a la pared de enfrente %s" % afuera)
	var adentro := terrario.punto_apuntado(Vector3(0, 3, 0), Vector3(1, 0, 0))
	_comprobar(absf(adentro.x - 26.0) < 0.1, "apuntando desde adentro también %s" % adentro)
	var vacio := terrario.punto_apuntado(Vector3(0, 3, 28), Vector3(0, 1, -0.1).normalized())
	_comprobar(Terrario.INTERIOR.grow(0.1).has_point(vacio), "apuntando al vacío elige un lugar del terrario")

	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Cuántos segundos se ve la tela después de pegarse.
func _se_ve(arana: Arana, destino: Vector3) -> float:
	arana.colocar(Vector3.ZERO)
	await _esperar(400)
	ultima = []
	arana.tirar_telarana(destino)
	while ultima.is_empty():
		await physics_frame
	var tela: Node3D = arana.telarana.telas.back()
	var pasos := 0
	while is_instance_valid(tela) and pasos < 1200:
		await physics_frame
		pasos += 1
	return pasos / 120.0


func _duracion(arana: Arana, casa: Node3D) -> void:
	var pared: float = await _se_ve(arana, Vector3(26, 5, 0))
	_comprobar(absf(pared - TelaranaArana.DURA) < 0.1, "la tela de la pared se borra sola (%.2f s)" % pared)
	var enemigo: float = await _se_ve(arana, casa.get_node("Muneco").global_position + Vector3.UP * 1.2)
	_comprobar(absf(enemigo - TelaranaArana.DURA_ENEMIGO) < 0.1, "la de un enemigo, mucho antes (%.2f s)" % enemigo)
	arana.colocar(Vector3.ZERO)
	for i in 10:
		arana.tirar_telarana(Vector3(26, 3, 0))
	await _esperar(160)
	_comprobar(arana.telarana.telas.size() == 1, "hay que esperar entre una y otra")
	await _esperar(400)
	_comprobar(arana.telarana.telas.is_empty() and arana.telarana._hilos.is_empty(), "no queda ninguna")


var _fuera := 0
var _pegadas: Array[String] = []


## Espera a que la araña esté en el piso, o pegada a una pared o al techo. Devuelve cuántos pasos tardó, o -1.
func _aterrizar(arana: Arana) -> int:
	var volo := false
	for i in 480:
		await physics_frame
		var p := arana.global_position
		# pegada en lo alto puede llegar casi hasta el techo; al soltarse de la pared puede rozarla
		if absf(p.x) > 24.7 or absf(p.z) > 15.7 or p.y < -0.1 or p.y > 10.3 or not p.is_finite():
			_fuera += 1
			if _fuera == 1:
				print("  dato: afuera en ", p, " pegada ", arana.pegada)
		volo = volo or arana.en_aire
		if arana.pegada or (volo and not arana.en_aire):
			return i
	return -1


func _enganches(arana: Arana, casa: Node3D) -> void:
	# [destino, dónde tiene que terminar, desde dónde]
	var casos := {
		"una pared baja": [Vector3(26, 1.5, 0), Vector2(24.4, 0)], "una pared alta": [Vector3(-26, 5.5, 0), Vector2(-24.4, 0)],
		"el fondo": [Vector3(2, 3, -17), Vector2(2, -15.4)], "el techo": [Vector3(1, 11.2, 1), Vector2(1, 1)],
		"el piso": [Vector3(4, 0, -1.5), Vector2(4, -1.5)], "una esquina": [Vector3(26, 2, -17), Vector2(24.3, -15.3)]}
	for nombre: String in casos:
		arana.colocar(Vector3.ZERO)
		await _esperar(50)
		arana.tirar_telarana(casos[nombre][0])
		var n: int = await _aterrizar(arana)
		var error := Vector2(arana.position.x, arana.position.z).distance_to(casos[nombre][1])
		_comprobar(n > 0 and error < 1.0, "se engancha en %s y llega (%.2f s, a %.2f del lugar)" % [nombre, n / 120.0, error])
		if arana.pegada:
			_pegadas.append(nombre)
			arana.soltarse()
			_comprobar(await _aterrizar(arana) > 0, "se suelta de %s y cae al piso" % nombre)

	var muneco: Node3D = casa.get_node("Muneco")
	arana.colocar(Vector3(4, 0, 0))
	await _esperar(50)
	arana.tirar_telarana(muneco.global_position + Vector3.UP * 1.2)
	var tardo: int = await _aterrizar(arana)
	var lejos := Vector2(arana.position.x - muneco.position.x, arana.position.z - muneco.position.z).length()
	_comprobar(tardo > 0 and lejos > 1.7 and lejos < 2.6, "se engancha del muñeco y queda al lado (%.2f)" % lejos)

	arana.colocar(muneco.global_position + Vector3(0.1, 4, 0))
	arana.en_aire = true
	tardo = await _aterrizar(arana)
	_comprobar(tardo > 0, "si cae arriba del muñeco, resbala y toca el piso")

	arana.colocar(Vector3.ZERO)
	await _esperar(50)
	arana.tirar_telarana(Vector3(26, 5, 0))
	await _esperar(110)
	var en_vuelo := arana.en_aire
	arana.tirar_telarana(Vector3(-26, 5, 0))
	await _esperar(420)  # puede quedar pegada un momento a la primera pared antes de que llegue el hilo nuevo
	_comprobar(en_vuelo and arana.position.x < -4.0, "puede tirar otra en el aire y cambiar de rumbo (x = %.1f)" % arana.position.x)
	arana.soltarse()
	await _aterrizar(arana)

	var azar := RandomNumberGenerator.new()
	azar.seed = 9
	var trabada := 0
	for i in 60:
		var t := Terrario.INTERIOR
		arana.direccion = Vector2.from_angle(azar.randf() * TAU)
		arana.tirar_telarana(t.position + Vector3(azar.randf(), azar.randf(), azar.randf()) * t.size)
		await _esperar(azar.randi_range(20, 90))
		if i % 6 == 5 and arana.en_aire:
			trabada += int(await _aterrizar(arana) < 0)
			arana.soltarse()
	arana.direccion = Vector2.ZERO
	arana.soltarse()
	await _esperar(500)  # la última telaraña puede estar en camino: engancha y vuela una vez más
	_comprobar(trabada == 0 and not arana.en_aire, "60 enganches al azar sin quedar trabada en el aire")
	var antes := arana.global_position
	arana.direccion = -Vector2(antes.x, antes.z).normalized()
	await _esperar(60)
	_comprobar(arana.global_position.distance_to(antes) > 0.8, "después sigue caminando normal")
	arana.direccion = Vector2.ZERO
	_comprobar(_fuera == 0, "nunca se sale del terrario (%d)" % _fuera)
	_comprobar(_pegadas == ["una pared alta", "el fondo", "el techo"], "se queda pegada en lo alto y no en lo bajo: %s" % [_pegadas])
