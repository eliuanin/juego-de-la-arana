extends SceneTree
## Los ataques del sapo: a quién le pegan y cómo se esquivan de verdad (caminando, con dash, saltando y desviando).
## godot --headless --path juego --fixed-fps 120 --script res://jefes/sapo/pruebas/probar_ataques_sapo.gd
## Con "-- tambor", "-- salto", "-- lengua" o "-- pelea" corre solo esa parte.

const CENTRO := Vector3(0, 0, 6)

var fallas := 0
var golpes := 0
var desvios := 0
var arana: Arana
var sapo: Sapo


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _ondas() -> Array:
	return sapo.get_parent().get_children().filter(func(n: Node) -> bool:
		return (n is OndaRecta or n is OndaRedonda) and not n.is_queued_for_deletion())


## Un ataque entero, con la araña en un lugar y el sapo en el centro mirándola. "cada" se llama en cada
## cuadro con las ondas que hay; "listo" se pone en verdadero para no repetir la respuesta.
func _ataque(nombre: String, lugar: Vector3, cada := Callable(), centro := CENTRO) -> void:
	sapo.global_position = centro
	sapo.rotation.y = atan2(lugar.x - centro.x, lugar.z - centro.z)
	arana.direccion = Vector2.ZERO
	arana.colocar(lugar)
	arana.vida.actual = arana.vida.maxima
	arana.rotation.y = atan2(centro.x - lugar.x, centro.z - lugar.z)
	await _esperar(0.7)
	golpes = 0
	desvios = 0
	sapo.atacar(nombre)
	for i in 9 * 120:
		await physics_frame
		if cada.is_valid():
			cada.call(_ondas())
		if sapo.ataque == "" and _ondas().is_empty():
			break
	arana.direccion = Vector2.ZERO


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	arana = e.get_node("Arana")
	sapo = e.get_node("Sapo")
	arana.controlada = false
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)
	arana.vida.desviado.connect(func(_g: Golpe) -> void: desvios += 1)
	sapo.ataca = false
	var partes := OS.get_cmdline_user_args()
	for parte: String in ["tambor", "salto", "lengua", "pelea"]:
		if partes.is_empty() or parte in partes:
			print("-- ", parte)
			await call("_parte_" + parte)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _parte_tambor() -> void:
	for lugar: Vector3 in [Vector3(0, 0, -10), Vector3(20, 0, 20), Vector3(-40, 0, -12), Vector3(0, 0, -0.5)]:
		await _ataque("golpe_tambor", lugar)
		_ver("quieta en %s le pega una vez" % lugar, golpes == 1 and is_equal_approx(arana.vida.actual, 90.0), "%d, vida %.0f" % [golpes, arana.vida.actual])
		await _ataque("golpe_doble", lugar)
		_ver("  y el doble también, una sola", golpes == 1, golpes)
	_ver("las ondas desaparecen", _ondas().is_empty())

	for lejos: float in [-3.0, -8.0, -16.0]:
		var lugar := Vector3(4, 0, lejos)
		var costado := (lugar - CENTRO).normalized().cross(Vector3.UP)
		# ya no apunta: caminando al costado (de más cerca hace falta el dash)
		for nombre: String in ["golpe_tambor", "golpe_doble"]:
			await _ataque(nombre, lugar, func(_o: Array) -> void:
				if sapo._t > Sapo.TAMBORES[nombre].pega - Sapo.APUNTA_HASTA + 0.02:
					arana.direccion = Vector2(costado.x, costado.z) if arana.global_position.distance_to(lugar) < 2.0 else Vector2.ZERO)
			_ver("%s a %.0f: al costado la esquiva" % [nombre, CENTRO.distance_to(lugar)], golpes == 0, golpes)
		for modo: String in ["dash", "salto", "desvio"]:
			var listo := [false]
			await _ataque("golpe_tambor", lugar, func(ondas: Array) -> void:
				for o: Node3D in ondas:
					var falta := (o.global_position.distance_to(arana.global_position) - 1.6) / OndaRecta.VELOCIDAD
					if not listo[0] and falta < {"dash": 0.12, "salto": 0.2, "desvio": 0.08}[modo]:
						listo[0] = true
						if modo == "desvio":
							arana.desvio.pedir()
						else:
							arana.salto.pedir(costado if modo == "dash" else Vector3.ZERO))
			_ver("  con %s también" % modo, golpes == 0 and desvios == int(modo == "desvio"), golpes)

	# sigue apuntando hasta el final: moverse temprano no alcanza
	await _ataque("golpe_tambor", Vector3(0, 0, -12), func(_o: Array) -> void:
		arana.direccion = Vector2.RIGHT if sapo._t < 0.6 else Vector2.ZERO)
	_ver("si se mueve antes de tiempo, la onda la sigue", golpes == 1, golpes)
	# trepada
	arana.colocar(Vector3(38, 0, 6))
	sapo.global_position = CENTRO
	await _esperar(0.5)
	arana.tirar_telarana(Vector3(48, 9, 6))
	await _esperar(2.0)
	_ver("queda pegada a la pared", arana.pegada, arana.global_position)
	sapo.rotation.y = PI / 2
	golpes = 0
	sapo.atacar("golpe_tambor")
	await _esperar(4.5)
	_ver("  la onda llega hasta ahí y la tira", golpes == 1 and not arana.pegada, golpes)


func _parte_salto() -> void:
	# quieta: la aplasta, y no queda adentro del sapo
	for lugar: Vector3 in [Vector3(0, 0, -10), Vector3(-20, 0, 2), Vector3(3, 0, 0)]:
		await _ataque("salto", lugar)
		_ver("quieta en %s la aplasta y la onda no la remata" % lugar, golpes == 1, golpes)
		_ver("  cayó ahí", Vector2(sapo.global_position.x - lugar.x, sapo.global_position.z - lugar.z).length() < 0.4 and sapo.global_position.y == 0.0, sapo.global_position)
		_ver("  y no quedó adentro", arana.global_position.distance_to(sapo.global_position) > 4.5 and arana.global_position.y < 0.3, arana.global_position)
	# lejos de los bordes: nunca cae afuera de su zona
	for lugar: Vector3 in [Vector3(45, 0, -20), Vector3(-45, 0, 10), Vector3(0, 0, 30), Vector3(20, 0, -29)]:
		await _ataque("salto", lugar)
		_ver("hacia %s cae adentro de su zona" % lugar, Sapo.ZONA_SALTO.grow(0.01).has_point(Vector2(sapo.global_position.x, sapo.global_position.z)), sapo.global_position)

	# corre para salir de la sombra, y después salta la onda
	for falta: float in [0.0, 0.1, 0.25, 0.4]:
		var listo := [false]
		await _ataque("salto", Vector3(0, 0, -10), func(ondas: Array) -> void:
			arana.corriendo = true
			arana.direccion = Vector2(1, 0) if sapo._volando else Vector2.ZERO
			for o: Node3D in ondas:
				if falta > 0.0 and not listo[0] and arana.global_position.distance_to(o.global_position) - o.radio - OndaRedonda.ANCHO / 2.0 < falta * OndaRedonda.VELOCIDAD:
					listo[0] = true
					arana.salto.pedir())
		if falta == 0.0:
			_ver("sale de la sombra pero no salta: le pega la onda", golpes == 1 and is_equal_approx(arana.vida.actual, 82.0), arana.vida.actual)
		else:
			_ver("saltando %.2f s antes, la onda no le pega" % falta, golpes == 0, golpes)
	arana.corriendo = false
	# correrse al costado no sirve contra la redonda; el dash hacia ella sí
	for lugar: Vector3 in [Vector3(12, 0, 6), Vector3(-9, 0, 0)]:
		var listo := [false]
		sapo.ataque = ""
		sapo.global_position = CENTRO
		arana.colocar(lugar)
		await _esperar(0.6)
		golpes = 0
		var o := OndaRedonda.new()
		o.autor = sapo
		o.position = CENTRO
		sapo.get_parent().add_child(o)
		while is_instance_valid(o):
			if not listo[0] and arana.global_position.distance_to(CENTRO) - o.radio - 0.6 < 0.4:
				listo[0] = true
				arana.salto.pedir(CENTRO - arana.global_position)
			await physics_frame
		_ver("con el dash hacia la onda la atraviesa", golpes == 0, golpes)
	# vencido en el aire: cae y no larga onda
	sapo.global_position = CENTRO
	arana.colocar(Vector3(0, 0, -10))
	await _esperar(0.5)
	sapo.atacar("salto")
	await _esperar(1.3)
	golpes = 0
	sapo.vida.recibir(Golpe.new(9999.0, 1.0, null))
	await _esperar(2.0)
	_ver("vencido en el aire termina en el piso, sin onda", sapo.global_position.y == 0.0 and _ondas().is_empty() and sapo.ataque == "" and golpes == 0, sapo.global_position)


func _parte_lengua() -> void:
	for lejos: float in [8.0, 11.0, 15.0]:
		var lugar := CENTRO + Vector3(0.4, 0, -1).normalized() * lejos
		var costado := (lugar - CENTRO).normalized().cross(Vector3.UP)
		await _ataque("lengua", lugar)
		_ver("a %.0f la agarra" % lejos, golpes == 1 and is_equal_approx(arana.vida.actual, 88.0), arana.vida.actual)
		var queda := arana.global_position.distance_to(CENTRO)
		_ver("  y la trae hasta el tambor", queda > 5.5 and queda < 8.6 and arana.global_position.y < 0.3, "%.1f" % queda)
		await _ataque("lengua", lugar, func(_o: Array) -> void:
			if sapo._t > Sapo.LENGUA_AVISO - Sapo.LENGUA_APUNTA_HASTA + 0.03 and not sapo._hecho:
				arana.salto.pedir(costado))
		_ver("  con el dash al costado, no", golpes == 0, golpes)
		var listo := [false]
		await _ataque("lengua", lugar, func(_o: Array) -> void:
			if not listo[0] and sapo._t > Sapo.LENGUA_AVISO + (lejos - 3.0) / LenguaSapo.SALE - 0.09:
				listo[0] = true
				arana.desvio.pedir())
		_ver("  desviada, el sapo queda mareado", desvios == 1 and golpes == 0 and sapo._descanso > 1.0 and not sapo._lengua.visible, desvios)
	await _ataque("lengua", CENTRO + Vector3(0, 0, -21))
	_ver("más lejos no llega", golpes == 0, golpes)
	await _ataque("lengua", Vector3(12, 0, -27.0 + 2.6), Callable(), Vector3(12, 0, -36))
	_ver("un farol en el medio la frena", golpes == 0, golpes)


func _parte_pelea() -> void:
	# solo: usa los cuatro ataques, vence y para
	arana.vida.inmortal = true
	arana.colocar(Vector3(0, 0, -10))
	sapo.azar.seed = 5
	sapo.ataca = true
	var usados := {}
	var antes := ""
	for i in 60 * 120:
		await physics_frame
		if sapo.ataque != antes and sapo.ataque != "":
			usados[sapo.ataque] = usados.get(sapo.ataque, 0) + 1
		antes = sapo.ataque
		if i % 240 == 0:
			arana.direccion = Vector2.from_angle(i * 0.37) if i % 480 else Vector2.ZERO
	arana.direccion = Vector2.ZERO
	_ver("usa los cuatro ataques", usados.size() == 4, usados)
	_ver("nadie quedó afuera ni enterrado", Terrario.INTERIOR.grow(0.1).has_point(arana.global_position) and sapo.global_position.y >= 0.0, arana.global_position)
	arana.vida.inmortal = false
	for i in 60 * 120:
		await physics_frame
		if arana.vida.actual <= 0.0:
			break
	_ver("y puede vencer", arana.vida.actual <= 0.0)
	await _esperar(7.0)
	_ver("con la araña vencida no ataca más", sapo.ataque == "" and _ondas().is_empty())
	arana.vida.actual = arana.vida.maxima
	sapo.ataca = false
	sapo.atacar("golpe_doble")
	await _esperar(1.6)
	sapo.vida.recibir(Golpe.new(9999.0, 1.0, null))
	await _esperar(3.0)
	_ver("vencido el sapo, se corta el golpe y se van las ondas", sapo.ataque == "" and _ondas().is_empty() and sapo.modelo.animacion.current_animation == "reposo")
