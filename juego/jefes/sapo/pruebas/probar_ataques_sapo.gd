extends SceneTree
## Los ataques del sapo: a quién le pegan y cómo se esquivan de verdad (caminando, con dash, saltando y desviando).
## godot --headless --path juego --fixed-fps 120 --script res://jefes/sapo/pruebas/probar_ataques_sapo.gd
## Con "-- tambor", "-- cubierta", "-- salto", "-- lengua", "-- tragar", "-- inflar", "-- furia", "-- manotazo", "-- combos" o "-- pelea" corre solo esa parte.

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
	var partes := OS.get_cmdline_user_args()
	for parte: String in ["tambor", "cubierta", "salto", "lengua", "tragar", "inflar", "postura", "furia", "manotazo", "combos", "pelea"]:
		if partes.is_empty() or parte in partes:
			print("-- ", parte)
			var e := await _empezar()
			await call("_parte_" + parte)
			e.free()
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Una pelea nueva para cada parte: algunas terminan con el sapo o la araña vencidos.
func _empezar() -> Node3D:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	arana = e.get_node("Arana")
	sapo = e.get_node("Sapo")
	arana.controlada = false
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)
	arana.vida.desviado.connect(func(_g: Golpe) -> void: desvios += 1)
	sapo.ataca = false
	return e


func _parte_tambor() -> void:
	for lugar: Vector3 in [Vector3(0, 0, -10), Vector3(20, 0, 20), Vector3(-40, 0, -12), Vector3(0, 0, -4)]:
		await _ataque("golpe_tambor", lugar)
		_ver("quieta en %s le pega una vez" % lugar, golpes == 1 and is_equal_approx(arana.vida.actual, 90.0), "%d, vida %.0f" % [golpes, arana.vida.actual])
		await _ataque("golpe_doble", lugar)
		_ver("  y el doble también (en un rincón puede volver el eco)", golpes in [1, 2], golpes)
	_ver("las ondas desaparecen", _ondas().is_empty())

	for lejos: float in [-6.0, -11.0, -18.0]:
		var lugar := Vector3(4, 0, lejos)
		var costado := (lugar - CENTRO).normalized().cross(Vector3.UP)
		# la ola es más ancha que un dash y más alta que un salto: solo sirve F
		for nombre: String in ["golpe_tambor", "golpe_doble"]:
			await _ataque(nombre, lugar, func(_o: Array) -> void:
				if sapo._t > Sapo.TAMBORES[nombre].pega - Sapo.APUNTA_HASTA + 0.02:
					arana.direccion = Vector2(costado.x, costado.z) if arana.global_position.distance_to(lugar) < 2.0 else Vector2.ZERO)
			_ver("%s a %.0f: caminando al costado le pega igual" % [nombre, CENTRO.distance_to(lugar)], golpes >= 1, golpes)
		for modo: String in ["dash", "salto", "desvio"]:
			var listo := [false]
			await _ataque("golpe_tambor", lugar, func(ondas: Array) -> void:
				for o: Node3D in ondas:
					var falta := (o.global_position.distance_to(arana.global_position) - 1.6) / OndaRecta.VELOCIDAD
					if not listo[0] and falta < {"dash": 0.06, "salto": 0.33, "desvio": 0.08}[modo]:
						listo[0] = true
						if modo == "desvio":
							arana.desvio.pedir()
						else:
							arana.salto.pedir(costado if modo == "dash" else Vector3.ZERO))
			_ver("  con %s %s" % [modo, "la pasa" if modo == "desvio" else "no la pasa"], golpes == int(modo != "desvio") and desvios == int(modo == "desvio"), [golpes, desvios])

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


## Atrás de una piedra las ondas no llegan: se cortan donde chocan.
func _parte_cubierta() -> void:
	var penon: Node3D = sapo.get_parent().get_node("Terrario/Modelo/PenonDerecho")
	var centro := Vector3(4, 0, 2)
	var hacia := penon.global_position - centro
	hacia.y = 0.0
	hacia = hacia.normalized()
	var atras := penon.global_position + hacia * 7.0
	atras.y = 0.0
	var vio := [false]
	await _ataque("golpe_tambor", atras, func(ondas: Array) -> void:
		for o: Node3D in ondas:
			vio[0] = vio[0] or o.global_position.distance_to(penon.global_position) < 9.0, centro)
	_ver("atrás del peñón la onda chica no le pega", golpes == 0 and arana.global_position.distance_to(atras) < 0.5, golpes)
	_ver("  se corta contra el peñón", vio[0] and _ondas().is_empty())
	# la redonda: atrás del peñón no; del otro lado, a la misma distancia, sí
	var lejos := centro.distance_to(atras)
	for lugar: Vector3 in [atras, centro - hacia * lejos]:
		sapo.global_position = centro
		arana.colocar(lugar)
		arana.vida.actual = arana.vida.maxima
		await _esperar(0.5)
		golpes = 0
		var onda := OndaRedonda.new()
		onda.autor = sapo
		onda.position = centro
		var antes := Time.get_ticks_usec()
		sapo.get_parent().add_child(onda)
		var tardo := (Time.get_ticks_usec() - antes) / 1000.0
		await _esperar(lejos / OndaRedonda.VELOCIDAD + 0.6)
		if lugar == atras:
			_ver("atrás del peñón la onda redonda tampoco", golpes == 0, "%d (mirar alrededor tardó %.1f ms)" % [golpes, tardo])
			# en el mapa, para el lado del peñón se corta antes de llegar a ella
			var giro := fposmod(atan2(hacia.z, hacia.x) / TAU, 1.0)
			var img: Image = onda._mapa
			var b := img.get_pixel(int(giro * OndaRedonda.SOMBRA_GIROS), 0)
			var parte := (roundi(b.r * 255.0) * 256 + roundi(b.g * 255.0)) / 65535.0
			_ver("  el mapa marca la sombra del peñón", parte * onda._hasta < lejos - 2.0, "%.1f de %.1f" % [parte * onda._hasta, lejos])
		else:
			_ver("  del otro lado, sin nada en el medio, sí le pega", golpes == 1, golpes)
		onda.free()


func _parte_salto() -> void:
	# quieta: la aplasta, y no queda adentro del sapo
	for lugar: Vector3 in [Vector3(0, 0, -10), Vector3(-20, 0, 2), Vector3(4.5, 0, -3)]:
		await _ataque("salto", lugar)
		_ver("quieta en %s la aplasta y la onda no la remata" % lugar, golpes == 1, golpes)
		_ver("  cayó ahí", Vector2(sapo.global_position.x - lugar.x, sapo.global_position.z - lugar.z).length() < 0.4 and sapo.global_position.y == 0.0, sapo.global_position)
		_ver("  y no quedó adentro", arana.global_position.distance_to(sapo.global_position) > 6.5 and arana.global_position.y < 0.3, arana.global_position)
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
				# lo que falta se cuenta con lo que la araña se aleja: corriendo, la onda tarda más en alcanzarla
				if falta > 0.0 and not listo[0] and arana.global_position.distance_to(o.global_position) - o.radio - OndaRedonda.ANCHO / 2.0 < falta * (OndaRedonda.VELOCIDAD - arana.velocity.x):
					listo[0] = true
					arana.salto.pedir())
		if falta == 0.0:
			_ver("sale de la sombra pero no salta: le pega la onda", golpes == 1 and is_equal_approx(arana.vida.actual, 82.0), arana.vida.actual)
		else:
			_ver("saltando %.2f s antes, la onda no le pega" % falta, golpes == 0, golpes)
	arana.corriendo = false
	# correrse al costado no sirve contra la redonda; el dash hacia ella sí
	for lugar: Vector3 in [Vector3(14, 0, 6), Vector3(-10, 0, 0)]:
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
	sapo._espera_tragar = INF  # acá solo la arrastra
	for lejos: float in [11.0, 14.0, 18.0]:
		var lugar := CENTRO + Vector3(0.4, 0, -1).normalized() * lejos
		var costado := (lugar - CENTRO).normalized().cross(Vector3.UP)
		await _ataque("lengua", lugar)
		_ver("a %.0f la agarra" % lejos, golpes == 1 and is_equal_approx(arana.vida.actual, 88.0), arana.vida.actual)
		var queda := arana.global_position.distance_to(CENTRO)
		_ver("  y la trae hasta el tambor", queda > 8.0 and queda < 11.5 and arana.global_position.y < 0.3, "%.1f" % queda)
		await _ataque("lengua", lugar, func(_o: Array) -> void:
			if sapo._t > Sapo.LENGUA_AVISO - Sapo.LENGUA_APUNTA_HASTA + 0.03 and not sapo._hecho:
				arana.salto.pedir(costado))
		_ver("  con el dash al costado, no", golpes == 0, golpes)
		var listo := [false]
		await _ataque("lengua", lugar, func(_o: Array) -> void:
			if not listo[0] and sapo._t > Sapo.LENGUA_AVISO + (lejos - 3.5) / LenguaSapo.SALE - 0.09:
				listo[0] = true
				arana.desvio.pedir())
		_ver("  desviada, no le entra", desvios == 1 and golpes == 0, desvios)
		sapo.postura.reponer()
	await _ataque("lengua", CENTRO + Vector3(0, 0, -25))
	_ver("más lejos no llega", golpes == 0, golpes)
	await _ataque("lengua", Vector3(-42, 0, -3), Callable(), Vector3(-42, 0, 14))
	_ver("un farol en el medio la frena", golpes == 0, golpes)


func _buscar_la_llaga() -> void:
	var d: Vector3 = sapo.estomago._llaga.global_position - arana.global_position
	var lejos := Vector2(d.x, d.z)
	arana.direccion = lejos.normalized() if lejos.length() > 3.4 else Vector2.ZERO
	if lejos.length() < 3.8 and not arana.katana.atacando():
		arana.mirar_hacia(lejos)
		arana.katana.atacar()


func _parte_tragar() -> void:
	var limites := Terrario.INTERIOR
	var cam: CamaraArana = sapo.get_parent().get_node("CamaraArana")
	cam.fijar(sapo)
	arana.colocar(Vector3(0, 0, -9))
	await _esperar(0.5)
	sapo.atacar("lengua")
	await _esperar(2.5)
	_ver("la lengua se la traga", sapo.estomago.adentro and arana.global_position.y < -30.0 and not arana.en_aire, arana.global_position)
	_ver("la cámara pasa a la llaga", cam.fijado == sapo.estomago._llaga, cam.fijado)
	var sol: DirectionalLight3D = sapo.get_parent().find_children("Sol", "DirectionalLight3D", true, false)[0]
	_ver("adentro el sol no llega", not sol.visible)
	var tenia := arana.vida.actual
	await _esperar(1.0)
	_ver("el ácido saca vida", absf(tenia - arana.vida.actual - 4.0) < 0.2, tenia - arana.vida.actual)
	# no se escapa de la panza, ni caminando ni con la telaraña
	var adentro := true
	for i in 6:
		arana.direccion = Vector2.from_angle(TAU * i / 6.0)
		arana.vida.actual = 100.0
		if i % 2:
			arana.tirar_telarana(arana.global_position + Vector3(cos(TAU * i / 6.0) * 15.0, 12, sin(TAU * i / 6.0) * 15.0))
		await _esperar(2.5)
		adentro = adentro and Terrario.INTERIOR.grow(0.1).has_point(arana.global_position)
	_ver("no se escapa por las paredes", adentro, arana.global_position)
	_ver("la cámara nunca sale de la panza, mire para donde mire", await _camara_encerrada(cam) == 0)
	arana.direccion = Vector2.ZERO
	arana.soltarse()
	await _esperar(1.5)
	arana.vida.actual = 100.0
	var tardo := 0.0
	var vida_sapo := sapo.vida.actual
	while sapo.estomago.adentro and tardo < 20.0:
		await physics_frame
		tardo += 1.0 / 120.0
		_buscar_la_llaga()
	arana.direccion = Vector2.ZERO
	await _esperar(0.3)
	_ver("cortando la llaga sale", not sapo.estomago.adentro and tardo < 9.0, "%.1f s" % tardo)
	_ver("  al terrario, volando", Terrario.INTERIOR == limites and arana.en_aire and arana.global_position.y > 1.0, arana.global_position)
	_ver("  al sapo le duele", sapo.vida.actual == vida_sapo - Sapo.TRAGA_DUELE)
	_ver("  la cámara vuelve al sapo", cam.fijado == sapo and not CamaraArana.encierro.is_valid())
	_ver("  y vuelve el sol", sol.visible)
	await _escupida_y_salto()
	sapo._espera_tragar = Sapo.TRAGA_CADA - 2.0  # la prueba de las paredes tardó más que eso
	await _ataque("lengua", Vector3(0, 0, -9))
	_ver("la próxima vez enseguida solo la arrastra", golpes == 1 and not sapo.estomago.adentro)
	# si el ácido la vence adentro, pierde
	sapo._espera_tragar = 0.0
	arana.colocar(Vector3(0, 0, -9))
	await _esperar(0.8)
	sapo.atacar("lengua")
	await _esperar(2.5)
	arana.vida.actual = 2.0
	await _esperar(1.0)
	_ver("el ácido la puede vencer", arana.vida.actual <= 0.0 and sapo.get_parent().cartel.visible)


## Recién escupida: cae lejos, y él le salta encima sin quedar bobo. Quieta la aplasta; corriéndose a tiempo, no.
func _escupida_y_salto() -> void:
	sapo.ataca = true
	for caso: Array in [[CENTRO, PI, false], [Vector3(-20, 0, -8), 1.2, false], [Vector3(24, 0, 0), PI / 2, false], [Vector3(-28, 0, -14), PI * 1.25, false], [CENTRO, PI, true]]:
		if caso[0] != CENTRO or caso[2]:  # la primera ya viene de la panza
			sapo.ataca = false
			while sapo.ataque != "" or _ondas():
				await physics_frame
			sapo.global_position = caso[0]
			sapo.rotation.y = caso[1]
			sapo._empezar_a_tragar(arana)
			while not sapo.estomago.adentro:
				await physics_frame
			sapo.ataca = true
			sapo.vida.actual = 900.0
			arana.vida.actual = 100.0
			sapo._escupir()
		var desde := sapo.global_position
		golpes = 0
		var bobo := false
		var t := 0.0
		while arana.en_aire and t < 3.0:
			await physics_frame
			t += 1.0 / 120.0
			bobo = bobo or sapo.ataque == "descubierto" or sapo.modelo.animacion.current_animation == "mareado"
		var lejos := Vector2(arana.global_position.x - desde.x, arana.global_position.z - desde.z).length()
		var libre := t
		while not sapo._volando and t < 4.0:
			await physics_frame
			t += 1.0 / 120.0
			bobo = bobo or sapo.ataque == "descubierto" or sapo.modelo.animacion.current_animation == "mareado"
		_ver("desde %s la escupe lejos (antes, a 11)" % desde, lejos > 15.0 and Terrario.INTERIOR.has_point(arana.global_position + Vector3.UP * 0.1), "%.1f, en %.1f s" % [lejos, libre])
		_ver("  enseguida salta hacia ella, sin quedar bobo", sapo._volando and not bobo and t < 2.2 and sapo._cae_en.distance_to(arana.global_position) < 13.0, "despega a los %.1f s, cae a %.1f" % [t, sapo._cae_en.distance_to(arana.global_position)])
		var listo := false
		while sapo.ataque != "" or _ondas():
			await physics_frame
			sapo.ataca = false
			if caso[2]:
				arana.corriendo = true
				arana.direccion = Vector2.RIGHT if sapo._volando else Vector2.ZERO
				for o: Node3D in _ondas():
					if not listo and arana.global_position.distance_to(o.global_position) - o.radio - 0.6 < 0.25 * (OndaRedonda.VELOCIDAD - arana.velocity.x):
						listo = true
						arana.salto.pedir()
		arana.direccion = Vector2.ZERO
		arana.corriendo = false
		_ver("  corriendo y saltando la onda se salva" if caso[2] else "  quieta le pega", golpes == int(not caso[2]), golpes)
	sapo.ataca = false


## Cuántas veces quedó la cámara metida en la carne o del otro lado, con la araña contra cada pared.
func _camara_encerrada(cam: CamaraArana) -> int:
	var afuera := 0
	var medio: Vector3 = sapo.estomago.global_position
	cam.soltar()
	for i in 6:
		var lado := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		arana.colocar(medio + lado * (10.0 if i % 2 else 4.0))
		for altura: float in [-50.0, 5.0, 26.0, 75.0]:
			cam.altura = altura
			for giro in 8:
				cam.giro = giro * 45.0
				await _esperar(0.1)
				var p := cam.global_position - medio
				# los pliegues salen hasta 1,2
				var falta := EstomagoSapo._ancho_a(p.y) - Vector2(p.x, p.z).length()
				afuera += int(falta < 1.2 or p.y < 0.2 or p.y > EstomagoSapo.ALTO)
	arana.vida.actual = 100.0
	cam.fijar(sapo.estomago._llaga)
	return afuera


func _parte_inflar() -> void:
	arana.colocar(Vector3(8.0, 0, 6))
	arana.rotation.y = -PI / 2
	await _esperar(0.5)
	var vida_sapo := sapo.vida.actual
	golpes = 0
	arana.vida.actual = 100.0
	sapo.atacar("inflar")
	await _esperar(0.8)
	_ver("queda inflado", sapo.inflado)
	arana.katana.atacar()
	await _esperar(0.7)
	_ver("el corte le rebota a la araña", golpes == 1 and is_equal_approx(arana.vida.actual, 100.0 - 12.0 * Sapo.REBOTE_PARTE) and sapo.vida.actual == vida_sapo, arana.vida.actual)
	await _esperar(2.2)
	_ver("se desinfla y descansa", not sapo.inflado and sapo.ataque == "" and sapo._descanso > 0.5, sapo._descanso)
	arana.colocar(Vector3(8.0, 0, 6))
	arana.rotation.y = -PI / 2
	arana.katana.atacar()
	await _esperar(0.6)
	_ver("y ahí el corte entra", sapo.vida.actual < vida_sapo, sapo.vida.actual)
	# un golpe fuerte lo pincha: entra, él sale para atrás y queda abierto, pero sin remate en el lomo
	for giro: float in [0.0, 1.9]:
		sapo._terminar(1.0)
		sapo.global_position = CENTRO
		sapo.rotation.y = giro
		var frente := sapo.global_basis.z
		arana.colocar(CENTRO + frente * 9.0)
		arana.rotation.y = atan2(-frente.x, -frente.z)
		arana.vida.actual = 100.0
		await _esperar(0.6)
		golpes = 0
		vida_sapo = sapo.vida.actual
		sapo.atacar("inflar")
		arana.katana.atacar()
		arana.katana.apretado = true
		await _esperar(1.2)
		arana.katana.apretado = false
		await _esperar(0.7)
		_ver("el cargado lo pincha", sapo.ataque == "descubierto" and not sapo.inflado and golpes == 0 and sapo.vida.actual < vida_sapo - 20.0, [sapo.ataque, vida_sapo - sapo.vida.actual])
		var atras := (CENTRO - sapo.global_position).dot(frente)
		_ver("  sale para atrás y termina en el piso", atras > 2.5 and absf(sapo.global_position.y) < 0.01, "%.1f" % atras)
		_ver("  no deja clavarle la katana", not sapo.se_remata())
		var abierto := 0.7
		while sapo.ataque == "descubierto" and abierto < 6.0:
			await physics_frame
			abierto += 1.0 / 120.0
		_ver("  y se repone", sapo.ataque == "" and abierto < 3.2, "%.1f s" % abierto)


## Con seis desvíos seguidos pierde la postura: deja de atacar y de girar un rato, y se le puede pegar.
func _parte_postura() -> void:
	var lugar := Vector3(4, 0, -11)
	var cuando := []
	for n in 6:
		var listo := [false]
		await _ataque("golpe_tambor", lugar, func(ondas: Array) -> void:
			if ondas and not listo[0] and (ondas[0].global_position.distance_to(arana.global_position) - 1.6) / OndaRecta.VELOCIDAD < 0.08:
				listo[0] = true
				arana.desvio.pedir()
			if sapo.ataque == "descubierto" and not n + 1 in cuando:
				cuando.append(n + 1))
	_ver("pierde la postura justo en el sexto desvío", cuando == [6], cuando)

	sapo._perder_postura()
	sapo.ataca = true
	await _esperar(0.1)
	var angulo: float = sapo.rotation.y
	var antes: float = sapo.vida.actual
	arana.colocar(CENTRO + Vector3(0, 0, 9))
	sapo.vida.recibir(Golpe.new(10.0, 1.0, arana))
	var n := 0
	while sapo.ataque == "descubierto" and n < 120 * 6:
		await physics_frame
		n += 1
	_ver("queda descubierto y quieto, y los cortes le entran", absf(n / 120.0 + 0.1 - Sapo.POSTURA_ROTA) < 0.1 and sapo.rotation.y == angulo and sapo.vida.actual == antes - 10.0, "%.2f s" % (n / 120.0 + 0.1))
	sapo.ataca = false

	# en pleno salto no se cae: recién cuando toca el piso
	sapo.atacar("salto")
	await _esperar(Sapo.SALTO_AVISO + 0.4)
	sapo._sin_postura = true
	await _esperar(0.1)
	var volando: bool = sapo._volando and sapo.ataque == "salto"
	await _esperar(Sapo.SALTO_VUELO)
	_ver("en el aire espera a caer", volando and sapo.ataque == "descubierto" and sapo.global_position.y == 0.0, sapo.global_position.y)


func _parte_furia() -> void:
	sapo.vida.actual = 461.0
	sapo.vida.recibir(Golpe.new(5.0, 1.0, null))
	_ver("a media vida se enoja", sapo.enojado)
	for lugar: Vector3 in [Vector3(0, 0, -10), Vector3(7, 0, -7)]:
		var cuantas := {}
		await _ataque("redoble", lugar, func(ondas: Array) -> void:
			for o: Node3D in ondas:
				if not cuantas.has(o.get_instance_id()):
					cuantas[o.get_instance_id()] = sapo._reloj)
		var cuando: Array = cuantas.values()
		var acelera := cuando.size() == 5
		for i in range(2, cuando.size()):
			acelera = acelera and cuando[i] - cuando[i - 1] < cuando[i - 1] - cuando[i - 2]
		_ver("el redoble larga cinco ondas, cada vez más seguidas", acelera, cuando)
		_ver("  quieta le pega", golpes >= 2, golpes)
		await _ataque("redoble", lugar, func(_o: Array) -> void:
			var d := arana.global_position - CENTRO
			arana.direccion = Vector2(-d.z, d.x).normalized()
			arana.corriendo = arana.mojada)  # enojado llueve: mojada caminando no llega, corriendo sí
		arana.corriendo = false
		_ver("  corriendo de costado no alcanza", golpes >= 1, golpes)
	# de cerca también lo hace: parada adelante, los cinco se desvían con un toque cada uno
	var tocadas := {}
	sapo.postura.reponer()
	await _ataque("redoble", CENTRO + Vector3(0, 0, -9), func(ondas: Array) -> void:
		sapo.postura.reponer()
		for o: Node3D in ondas:
			var falta := (o.global_position.distance_to(arana.global_position) - 1.6) / OndaRecta.VELOCIDAD
			if not tocadas.has(o.get_instance_id()) and falta < 0.08:
				tocadas[o.get_instance_id()] = true
				arana.desvio.pedir())
	_ver("de cerca, el redoble se desvía entero", golpes == 0 and desvios == 5, [golpes, desvios])


## La palma contra el piso: de los dos lados, se desvía, y se sale de abajo a tiempo.
func _parte_manotazo() -> void:
	for lugar: Vector3 in [CENTRO + Vector3(8, 0, 0.5), CENTRO + Vector3(-8, 0, 0.5), CENTRO + Vector3(0.3, 0, -9)]:
		await _ataque("manotazo", lugar)
		_ver("en %s la alcanza" % lugar, golpes == 1 and is_equal_approx(arana.vida.actual, 100.0 - Sapo.MANOTAZO_DANO), arana.vida.actual)
		var listo := [false]
		await _ataque("manotazo", lugar, func(_o: Array) -> void:
			if not listo[0] and sapo._t > Sapo.MANOTAZO_PEGA - 0.09:
				listo[0] = true
				arana.desvio.pedir())
		_ver("  se desvía", golpes == 0 and desvios == 1, [golpes, desvios])
		listo[0] = false
		await _ataque("manotazo", lugar, func(_o: Array) -> void:
			if not listo[0] and sapo._t > Sapo.MANOTAZO_PEGA - 0.2:
				listo[0] = true
				arana.salto.pedir(arana.global_position - CENTRO))
		_ver("  y con el dash para atrás no llega", golpes == 0, golpes)
	sapo.postura.reponer()
	await _ataque("manotazo", CENTRO + Vector3(0, 0, -13))
	_ver("de lejos no llega", golpes == 0, golpes)
	sapo.rotation.y = PI  # mira a -Z
	arana.colocar(CENTRO + Vector3(0, 0, 8.5))
	golpes = 0
	sapo.atacar("manotazo")
	await _esperar(1.0)
	_ver("atrás de él tampoco", golpes == 0, golpes)


## Enojado va más rápido, y se puede seguir esquivando. Las frases, en probar_frases_sapo.gd.
func _parte_combos() -> void:
	arana.vida.inmortal = true
	sapo.vida.actual = 461.0
	sapo.vida.recibir(Golpe.new(5.0, 1.0, null))
	await _esperar(3.0)
	sapo.ataca = false
	# enojado le erra a veces: donde marca la sombra no la aplasta
	var encima := 0
	var errados := 0
	for i in 40:
		sapo.global_position = CENTRO
		arana.colocar(CENTRO + Vector3(0, 0, -12))
		sapo._meta = arana.global_position
		sapo._despegar()
		var a := Vector2(sapo._cae_en.x - arana.global_position.x, sapo._cae_en.z - arana.global_position.z).length()
		encima += int(a < 1.0)
		errados += int(a > Sapo.SALTO_APLASTA)
		sapo._volando = false
		sapo._chocar(true)
		sapo._sombra.hide()
	_ver("enojado, unas veces le salta encima y otras le erra", encima > 10 and errados > 10 and encima + errados == 40, [encima, errados])
	sapo.global_position = CENTRO
	sapo.erra = 0.0  # de acá en más, derecho: lo que se prueba es esquivarlo
	# enojado, el salto y la lengua salen un cuarto más rápido, y se siguen pudiendo esquivar
	sapo.ataca = false
	sapo.atacar("salto")
	var tarda := 0.0
	while not sapo._volando:
		tarda = sapo._t
		await physics_frame
	_ver("enojado salta antes", absf(tarda - Sapo.SALTO_AVISO / Sapo.FURIA_RAPIDEZ) < 0.03 and is_equal_approx(sapo._dura, Sapo.SALTO_VUELO / Sapo.FURIA_RAPIDEZ), tarda)
	await _esperar(3.0)
	while _ondas():
		await physics_frame
	# mojada ya no alcanza con correr: hace falta un dash al despegar, con el tiempo de reaccionar
	for tarda_en_ver: float in [0.1, 0.3, 0.5]:
		var paso := [0]
		await _ataque("salto", Vector3(0, 0, -10), func(ondas: Array) -> void:
			arana.corriendo = true
			arana.direccion = Vector2(1, 0) if sapo._volando else Vector2.ZERO
			if paso[0] == 0 and sapo._volando and sapo._t > Sapo.SALTO_AVISO / Sapo.FURIA_RAPIDEZ + tarda_en_ver:
				paso[0] = 1
				arana.salto.pedir(Vector3.RIGHT)
			for o: Node3D in ondas:
				if o is OndaRedonda and paso[0] == 1 and arana.global_position.distance_to(o.global_position) - o.radio - OndaRedonda.ANCHO / 2.0 < 0.25 * (OndaRedonda.VELOCIDAD - arana.velocity.x):
					paso[0] = 2
					arana.salto.pedir())
		_ver("  mojada, con un dash %.1f s después de que despega se salva" % tarda_en_ver, golpes == 0, [golpes, arana.mojada])
	arana.corriendo = false
	arana.vida.inmortal = false


func _parte_pelea() -> void:
	# solo: usa los cuatro ataques, vence y para
	arana.vida.inmortal = true
	arana.colocar(Vector3(0, 0, -10))
	sapo.azar.seed = 5
	sapo.ataca = true
	var usados := {}
	var antes := ""
	for i in 100 * 120:
		await physics_frame
		if sapo.ataque != antes and sapo.ataque != "":
			usados[sapo.ataque] = usados.get(sapo.ataque, 0) + 1
		antes = sapo.ataque
		if sapo.estomago.adentro:
			_buscar_la_llaga()
		elif i % 600 == 0 and not sapo._volando and not sapo._agarrada:  # vuelve a media distancia: a lo lejos no hay lengua
			arana.colocar(sapo.global_position + (Vector3.ZERO - sapo.global_position).normalized() * 14.0)
		elif i % 240 == 0:
			arana.direccion = Vector2.from_angle(i * 0.37) if i % 480 else Vector2.ZERO
	arana.direccion = Vector2.ZERO
	_ver("usa todos sus ataques, y sin enojarse no redobla", usados.size() >= 5 and usados.has("tragar") and not usados.has("redoble"), usados)
	_ver("nadie quedó afuera ni enterrado", Terrario.INTERIOR.grow(0.1).has_point(arana.global_position) and sapo.global_position.y >= 0.0, arana.global_position)
	while sapo.estomago.adentro:
		_buscar_la_llaga()
		await physics_frame
	arana.direccion = Vector2.ZERO
	sapo._espera_tragar = INF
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
	_ver("vencido el sapo, se corta el golpe y se van las ondas", sapo.ataque == "" and _ondas().is_empty() and sapo.modelo.animacion.current_animation == "vencido")
