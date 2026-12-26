extends SceneTree
## Los ataques de la mantis: cada uno le pega a una araña quieta, se desvían los que se pueden, la roja no, se esquivan,
## ella desvía y contesta, pierde la postura, y una pelea entera no se traba.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/mantis/pruebas/probar_ataques_mantis.gd -- [golpes|desvio|varia|cubre|caida|pegada|lejos|pelea]

const LEJOS := {"combo": 3.6, "tijera": 3.6, "rafaga": 6.0, "desenvaine": 7.0, "contesta": 3.0, "contragolpe": 3.0, "combo_largo": 4.5, "gancho": 4.5, "medialunas": 8.0, "clavada": 6.0, "contesta_2": 3.6, "arrebato": 3.0, "arrebato_2": 4.0, "empujon": 2.4, "salto": 2.4}

var fallas := 0
var arana: Arana
var mantis: Mantis
var llegan: Array[Golpe] = []
var desviados: Array[Golpe] = []
var _antes := 0.0


func _initialize() -> void:
	_probar(OS.get_cmdline_user_args())


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _armar(fase: int) -> void:
	if mantis:
		mantis.get_parent().free()
	var e: Node3D = load("res://terrarios/pelea_mantis.tscn").instantiate()
	root.add_child(e)
	await physics_frame
	arana = e.get_node("Arana")
	mantis = e.get_node("Mantis")
	arana.controlada = false
	mantis.azar.seed = 3
	mantis.ataca = false
	mantis.combate.fintas = [0.0, 0.0]
	mantis.combate.finales = [0.0, 0.0]
	if mantis._entrada:
		mantis._entrada.terminar()
	arana.vida.golpeada.connect(func(g: Golpe) -> void: llegan.append(g))
	arana.vida.desviado.connect(func(g: Golpe) -> void: desviados.append(g))
	if fase == 2:
		mantis.fase = 2
		mantis.vida.actual = 220.0
		mantis.modelo.en_fase2()
		mantis.agrandar_choques()
	await physics_frame


## Hace un ataque con la araña a esa distancia. "cada" se llama en cada paso.
func _hacer(nombre: String, cada := Callable()) -> void:
	llegan.clear()
	desviados.clear()
	arana.vida.actual = arana.vida.maxima
	mantis.position = Vector3(0, 0, -4)
	mantis.rotation = Vector3.ZERO
	mantis.modelo.vencido = 0.0
	mantis.modelo.plantar()
	arana.colocar(Vector3(0, 0, -4 + LEJOS[nombre]))
	arana.rotation.y = PI
	await physics_frame
	_antes = 0.0
	mantis._empezar_ataque(nombre)
	for i in 120 * 7:
		await physics_frame
		if cada.is_valid():
			cada.call()
		if mantis.estado != "ataque":
			break
	for i in 60:
		await physics_frame


func _probar(que: PackedStringArray) -> void:
	for parte: String in (que if que else PackedStringArray(["golpes", "desvio", "varia", "cubre", "caida", "pegada", "lejos", "pelea"])):
		await call("_probar_" + parte)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _de_la_fase(fase: int) -> Array:
	return (Mantis.ATAQUES[fase - 1].keys() as Array) + (["contesta", "arrebato", "contragolpe"] if fase == 1 else ["contesta_2", "arrebato_2"])


func _probar_golpes() -> void:
	for lista: Dictionary in Mantis.ATAQUES:
		for nombre: String in lista:
			if nombre not in ["empujon", "salto"]:
				_ver("%s: tiene su anuncio" % nombre, AtaquesMantis.ANUNCIOS.has(nombre))
	for fase: int in [1, 2]:
		await _armar(fase)
		for nombre: String in _de_la_fase(fase):
			var alto := [0.0]
			await _hacer(nombre, func() -> void: alto[0] = maxf(alto[0], arana.global_position.y))
			var saco := arana.vida.maxima - arana.vida.actual
			_ver("%s: le pega a la que se queda quieta" % nombre, llegan.size() >= 1 and saco >= 9.0, [llegan.size(), saco])
			if nombre == "gancho":
				_ver("gancho: la levanta y le pega de nuevo en el aire", alto[0] > 1.8 and llegan.size() >= 3, [alto[0], llegan.size()])
			_ver("%s: queda chocable y adentro" % nombre, mantis.collision_layer == Mantis.CAPA and Terrario.INTERIOR.grow(-3.9).has_point(mantis.position + Vector3.UP * 5))
		if fase == 2:
			await _hacer("clavada", func() -> void:
				if mantis.combate.t > 1.3 and mantis.combate.t < 1.4:
					arana.colocar(mantis.position + Vector3(5, 0, 5)))
			_ver("clavada: si sale de la marca se salva de las del piso", llegan.all(func(g: Golpe) -> bool: return g.dano != AtaquesMantis.cuanto_saca(26.0, 2)), llegan.size())


## Una araña que levanta la katana justo antes de cada golpe.
func _desviar() -> void:
	var c := mantis.combate
	if mantis.estado == "ataque":
		for g: Array in c._datos.golpes:
			var cuando: float = g[0] - 0.12 * Mantis.RAPIDEZ
			if _antes < cuando and c.t >= cuando and c.t < cuando + 0.1:  # una sola vez
				arana.desvio.pedir()
		_antes = c.t


## Cuántos de los que se desvían le entraron. Después de uno rojo no cuentan: queda en el aire o aturdida.
func _malos() -> int:
	var cuantos := 0
	for g in llegan:
		if not g.desviable:
			break
		cuantos += 1
	return cuantos


func _probar_desvio() -> void:
	for fase: int in [1, 2]:
		await _armar(fase)
		for nombre: String in _de_la_fase(fase):
			mantis.postura.reponer()
			await _hacer(nombre, _desviar)
			var a := AtaquesMantis.datos(nombre)
			if a.has("roja"):
				_ver("%s: la roja entra igual" % nombre, llegan.any(func(g: Golpe) -> bool: return not g.desviable), [llegan.size(), desviados.size()])
			elif nombre in ["medialunas", "salto"]:
				_ver("%s: se puede desviar" % nombre, desviados.size() >= 1, [llegan.size(), desviados.size()])
			else:
				_ver("%s: se desvía entero" % nombre, desviados.size() >= a.golpes.size() - 1 and llegan.size() <= 1, "%d desviados de %d, entraron %d" % [desviados.size(), a.golpes.size(), llegan.size()])
	await _armar(1)
	mantis.postura.gastada = 2.0
	await _hacer("contragolpe", _desviar)
	_ver("sin postura queda descubierta", mantis.estado == "rota", mantis.estado)
	var tenia := mantis.vida.actual
	mantis.vida.recibir(Golpe.new(12.0, 1.0, arana))
	_ver("y ahí los cortes le entran", mantis.vida.actual == tenia - 12.0)
	for i in 120 * 3:
		await physics_frame
	_ver("después se recupera", mantis.estado not in ["rota", "ataque"] and mantis.modelo.vencido == 0.0, mantis.estado)


## Con todas las fintas y todos los finales: lo que no es rojo se sigue desviando, y el amague de verdad retrasa el golpe.
func _probar_varia() -> void:
	for fase: int in [1, 2]:
		await _armar(fase)
		for nombre: String in AtaquesMantis.FINTAS:
			if not Mantis.ATAQUES[fase - 1].has(nombre):
				continue
			# la primera vez va limpio, aunque le toque amagar y cambiar el final
			mantis.combate.fintas = [1.0, 1.0]
			mantis.combate.finales = [1.0, 1.0]
			mantis.combate.mostrados.clear()
			var limpio := [true]
			mantis.postura.reponer()
			await _hacer(nombre, func() -> void:
				if mantis.estado == "ataque":
					limpio[0] = limpio[0] and mantis.combate._aguanta <= 0.0 and mantis.combate.nombre == nombre
				_desviar())
			_ver("%s: la primera vez va limpio" % nombre, limpio[0])
			mantis.combate.finales = [0.0, 0.0]
			var dura := [0.0, 0.0]
			for con: int in 2:
				mantis.combate.fintas = [float(con), float(con)]
				mantis.postura.reponer()
				await _hacer(nombre, func() -> void:
					dura[con] += 1.0 / 120.0
					_desviar())
			var malos := _malos()
			_ver("%s con finta: tarda más y se desvía igual" % nombre, absf(dura[1] - dura[0] - CombateMantis.AMAGA) < 0.12 and malos <= (2 if nombre == "medialunas" else 0), "%.2f s más, entraron %d" % [dura[1] - dura[0], malos])
			mantis.combate.fintas = [0.0, 0.0]
			mantis.combate.finales = [1.0, 1.0]
			var vistos := {}
			for vez in 6 if AtaquesMantis.FINALES.has(nombre) else 0:
				mantis.postura.reponer()
				await _hacer(nombre, func() -> void:
					if mantis.combate.nombre != nombre and mantis.combate.nombre:
						vistos[mantis.combate.nombre] = true
					_desviar())
				malos = _malos()
				if malos > (2 if nombre == "medialunas" else 0):
					_ver("%s con otro final %s: se desvía" % [nombre, vistos.keys()], false, llegan.map(func(g: Golpe) -> float: return g.dano))
			if AtaquesMantis.FINALES.has(nombre):
				var otros: Array = AtaquesMantis.FINALES[nombre].map(func(f: Array) -> String: return f[1])
				_ver("%s: termina de otras formas" % nombre, vistos.has_all(otros), vistos.keys())


func _probar_cubre() -> void:
	for fase: int in [1, 2]:
		await _armar(fase)
		mantis.ataca = true
		mantis.position = Vector3(0, 0, -4)
		arana.colocar(Vector3(0, 0, -1))
		await physics_frame
		mantis._empezar_ataque("guardia" if fase == 1 else "guardia_2")
		for i in 30:
			await physics_frame
		var tenia := mantis.vida.actual
		var golpe := Golpe.new(10.0, 1.0, arana)
		mantis.vida.recibir(golpe)
		await physics_frame
		await physics_frame
		_ver("fase %d: cubierta, desvía el corte y contesta" % fase, golpe.resultado == Golpe.Resultado.DESVIADO and mantis.vida.actual == tenia and mantis.combate.nombre.begins_with("contesta"), mantis.combate.nombre)
		await _probar_cadena(fase)
		await _hacer("contesta" if fase == 1 else "contesta_2")
		mantis._empezar_ataque("guardia" if fase == 1 else "guardia_2")
		for i in 30:
			await physics_frame
		arana.colocar(mantis.position - mantis.global_basis.z * 3.0)
		golpe = Golpe.new(10.0, 1.0, arana)
		mantis.vida.recibir(golpe)
		_ver("fase %d: por atrás le entra" % fase, golpe.resultado == Golpe.Resultado.RECIBIDO)
		arana.colocar(mantis.position + mantis.global_basis.z * 3.0)
		mantis._empezar_ataque("guardia" if fase == 1 else "guardia_2")
		for i in 30:
			await physics_frame
		mantis.vida.recibir(Golpe.new(20.0, 2.6, arana))
		_ver("fase %d: el cargado le rompe la guardia" % fase, mantis.estado == "rota", mantis.estado)


## Encadenarle cortes: los tres primeros entran y el cuarto lo para siempre; de a dos con una pausa, entran todos.
func _probar_cadena(fase: int) -> void:
	var paro := 0
	var antes := 0
	for vez in 40:
		mantis._pasar("descanso", 99.0)
		mantis._ultimo_corte = -INF
		for i in 4:
			var g := Golpe.new(0.1, 1.0, arana)
			mantis.vida.recibir(g)
			if g.resultado == Golpe.Resultado.DESVIADO:
				paro += int(i == 3)
				antes += int(i < 3)
		await physics_frame
		await physics_frame
	_ver("fase %d: para siempre el cuarto corte, y ninguno antes" % fase, paro == 40 and antes == 0, "%d de 40" % paro)
	mantis._pasar("descanso", 99.0)
	mantis._ultimo_corte = -INF
	var entraron := 0
	for i in 12:
		if i % 2 == 0:
			mantis._reloj += 2.0
		var g := Golpe.new(0.1, 1.0, arana)
		mantis.vida.recibir(g)
		entraron += int(g.resultado == Golpe.Resultado.RECIBIDO)
	_ver("fase %d: de a dos y esperando, entran todos" % fase, entraron == 12, entraron)
	mantis._cadena = 8
	mantis._ultimo_corte = mantis._reloj
	var cargado := Golpe.new(0.1, 2.6, arana)
	mantis.vida.recibir(cargado)
	_ver("fase %d: el cargado no lo para" % fase, cargado.resultado == Golpe.Resultado.RECIBIDO)


## Pegada a ella no se salva: cada ataque de la fase 2 le pega desde encima, en el medio y con la mantis contra la pared.
func _probar_pegada() -> void:
	await _armar(2)
	for nombre: String in _de_la_fase(2):
		for lejos: float in [1.7, 2.6]:
			for contra_la_pared: bool in [false, true]:
				llegan.clear()
				arana.vida.actual = arana.vida.maxima
				mantis.position = Vector3(0, 0, -4)
				if contra_la_pared:
					mantis.position.z = Terrario.INTERIOR.grow(-Mantis.BORDE).position.z
				mantis.rotation = Vector3.ZERO
				mantis.modelo.plantar()
				arana.colocar(mantis.position + Vector3(0, 0, lejos))
				arana.rotation.y = PI
				await physics_frame
				mantis._empezar_ataque(nombre)
				var hasta := 0.0
				while mantis.estado == "ataque":
					var d := (arana.global_position - mantis.global_position) * Vector3(1, 0, 1)
					hasta = maxf(hasta, d.length())
					if d.length() > lejos and nombre not in ["empujon", "salto"] and arana.global_position.y < 0.3:
						arana.global_position -= d.normalized() * minf(d.length() - lejos, 9.0 / 120.0)  # la sigue de cerca
					await physics_frame
				_ver("%s: le pega a la que está a %.1f%s" % [nombre, lejos, ", contra la pared" if contra_la_pared else ""], llegan.size() >= 1, llegan.map(func(g: Golpe) -> float: return g.dano))
				if nombre in ["empujon", "salto"] and not contra_la_pared:
					_ver("%s: queda con lugar" % nombre, hasta > 4.5, hasta)
				for i in 60:
					await physics_frame
	mantis.position = Vector3(0, 0, -4)
	mantis.rotation = Vector3.ZERO
	mantis.ataca = true
	var veces := {}
	for i in 200:
		mantis._ultimo = ""
		var n := mantis._elegir(2.0)
		veces[n] = veces.get(n, 0) + 1
	_ver("pegada, elige seguido el empujón y el salto", veces.get("empujon", 0) + veces.get("salto", 0) > 80, veces)
	mantis.position.z = Terrario.INTERIOR.grow(-Mantis.BORDE).position.z
	_ver("contra la pared no salta", range(100).all(func(_i: int) -> bool: return mantis._elegir(2.0) != "salto"))
	_ver("de lejos no hace ninguno de los dos", range(100).all(func(_i: int) -> bool: return mantis._elegir(5.0) not in ["empujon", "salto"] and mantis._elegir() not in ["empujon", "salto"]))


## El ataque en caída no le entra nunca: ni en un salto común, ni de alto, ni atacando, ni sin postura, ni en un rincón.
func _probar_caida() -> void:
	for fase: int in [1, 2]:
		await _armar(fase)
		mantis.ataca = true
		arana.vida.inmortal = true
		arana.fijado = mantis
		for caso: Array in [["ronda", 3.5, Vector3.ZERO], ["ronda", 9.0, Vector3.ZERO], ["ataque", 3.5, Vector3.ZERO], ["rota", 6.0, Vector3.ZERO], ["ronda", 6.0, Vector3(21, 0, 12)], ["descanso", 1.5, Vector3.ZERO]]:
			var tenia := mantis.vida.actual
			var corrio := 0.0
			var ataco := 0
			for vez in 8:
				mantis.position = caso[2]
				mantis.modelo.vencido = 0.0
				mantis.modelo.plantar()
				var lugar: Vector3 = mantis.position + Vector3(-1, 0, -1).rotated(Vector3.UP, vez * 0.8 if caso[2] == Vector3.ZERO else 0.0) * 1.2
				arana.colocar(lugar + Vector3.UP * float(caso[1]))
				arana.estamina.sumar(999.0)
				if caso[0] == "ataque":
					mantis._empezar_ataque("combo" if fase == 1 else "combo_largo")
				else:
					mantis._pasar(caso[0], 3.0)
				await physics_frame
				arana.katana.atacar()
				for i in 130:
					await physics_frame
					ataco += int(arana.katana.cayendo() and i == 8)
					if mantis.estado == "esquiva":
						corrio = maxf(corrio, mantis.velocity.length())
			_ver("fase %d: cayéndole de %.1f en %s%s, nunca le entra" % [fase, caso[1], caso[0], "" if caso[2] == Vector3.ZERO else " contra un rincón"], mantis.vida.actual == tenia and corrio > 10.0 and ataco > 0, [tenia - mantis.vida.actual, corrio, ataco])
		arana.colocar(mantis.position + Vector3(0, 0, 2.5))
		mantis._pasar("descanso", 9.0)
		mantis._ultimo_corte = -INF
		var corte := Golpe.new(5.0, 1.0, arana)
		mantis.vida.recibir(corte)
		_ver("fase %d: el corte desde el piso le entra igual" % fase, corte.resultado == Golpe.Resultado.RECIBIDO)


## Una pelea larga contra una araña que camina: usa todos los ataques, cambia de fase, se la vence y no se traba.
func _probar_pelea() -> void:
	await _armar(1)
	mantis.ataca = true
	mantis.combate.fintas = [0.3, 0.4]
	mantis.combate.finales = [0.2, 0.3]
	mantis.azar.seed = 9
	arana.vida.inmortal = true
	var usados := {}
	var quieta := 0.0
	var mas_quieta := 0.0
	var antes := ""
	for i in 120 * 110:
		await physics_frame
		if i % 90 == 0:
			var hacia := mantis.position - arana.global_position
			arana.direccion = Vector2(hacia.x, hacia.z).rotated(1.2).normalized() * (0.0 if i % 360 == 0 else 1.0)
		if mantis.estado == "ataque":
			usados[mantis.combate.nombre] = usados.get(mantis.combate.nombre, 0) + 1.0 / 120.0
		quieta = quieta + 1.0 / 120.0 if mantis.estado == antes else 0.0
		antes = mantis.estado
		mas_quieta = maxf(mas_quieta, quieta)
		if i == 120 * 50:
			mantis.vida.recibir(Golpe.new(230.0))
	var de_siempre := (Mantis.ATAQUES[0].keys() + Mantis.ATAQUES[1].keys()).filter(func(n: String) -> bool: return n not in ["empujon", "salto"])  # estos dos, solo pegada
	_ver("usa los cuatro ataques de cada fase", usados.has_all(de_siempre), usados.keys())
	_ver("no se queda trabada", mas_quieta < 9.0, mas_quieta)
	_ver("le pega a la que solo camina", llegan.size() > 10, llegan.size())
	arana.vida.inmortal = false
	var ultimo := Golpe.new(999.0)
	ultimo.remata = true
	arana.vida.recibir(ultimo)
	for i in 120 * 12:
		await physics_frame
	_ver("si la vence, la despide con una reverencia", mantis.estado == "despide", mantis.estado)
	mantis.vencer()
	for i in 120 * 2:
		await physics_frame
	_ver("vencida, deja todo en su lugar", not mantis.modelo._hoces.visible and mantis.collision_layer == Mantis.CAPA)


## Alejarse caminando no la deja afuera de la pelea: en la fase 1 cruza la arena.
func _probar_lejos() -> void:
	await _armar(1)
	mantis.position = Vector3(-18, 0, 0)
	arana.colocar(Vector3(-2, 0, 0))
	arana.vida.inmortal = true
	mantis.ataca = true
	mantis._rondar()
	var ataco := ""
	for i in 120 * 6:
		var d := arana.global_position - mantis.global_position
		arana.direccion = Vector2(1, 0) if arana.global_position.x < 18.0 and d.length() < 18.0 else Vector2.ZERO
		await physics_frame
		if mantis.estado == "ataque":
			ataco = mantis.combate.nombre
			break
	_ver("a más de %.0f se le tira igual" % Mantis.RONDA_LEJOS, ataco == "desenvaine", ataco)
