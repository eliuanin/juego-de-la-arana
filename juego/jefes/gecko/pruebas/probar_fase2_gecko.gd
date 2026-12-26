extends SceneTree
## La fase 2 de Yamori: el cambio, cada ataque de él y de la cola con su respuesta, y una pelea entera (que nunca ataquen los
## dos a la vez, que no se salga y que use todo).
## godot --headless --path juego --fixed-fps 60 --script res://jefes/gecko/pruebas/probar_fase2_gecko.gd -- cambio|el|cola|pelea [semilla]

var TICS := Engine.physics_ticks_per_second
var fallas := 0
var e: Node3D
var arana: Arana
var gecko: Gecko


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print(("bien   " if bien else "FALLA  ") + que + ("" if bien else "  " + str(dato)))
	fallas += int(not bien)


## Arma la pelea y la lleva a la fase 2 con un golpe. Si desde_arriba, lo agarra en el techo.
func _armar(desde_arriba := false, semilla := 5) -> void:
	Engine.time_scale = 1.0
	if e:
		e.free()
	await physics_frame
	e = load("res://terrarios/pelea_gecko.tscn").instantiate()
	root.add_child(e)
	await physics_frame
	arana = e.get_node("Arana")
	gecko = e.get_node("Gecko")
	arana.controlada = false
	arana.vida.maxima = 100000.0
	arana.vida.actual = 100000.0
	arana.colocar(Vector3(0, 0, 8))
	gecko.ataca = false
	gecko.se_mueve = false
	gecko.azar.seed = semilla
	if desde_arriba:
		gecko._poner(gecko.sobre(Vector3(0, 0, -4), Vector3.DOWN), Vector3.DOWN, Vector3.BACK)
	else:
		gecko._poner(gecko.sobre(Vector3(0, 0, -4), Vector3.UP), Vector3.UP, Vector3.BACK)
	gecko.estado = "techo" if desde_arriba else "ronda"
	gecko.vida.recibir(Golpe.new(5000.0, 1.0, arana))
	for i in TICS * 6:
		await physics_frame
		Engine.time_scale = 1.0
		if gecko.fase == 2:
			break


## Cuánto falta para el golpe que sigue, en segundos.
func _falta(cual: String, van: int) -> float:
	var c := gecko.combate as OscurasGecko
	var t := c.t
	match cual:
		"picotazo":
			return (AtaquesGecko.PICOTAZO_PREPARA + c._vuela - t) / Gecko.RAPIDEZ if c._vuela > 0.0 else INF
		"mordida":
			return (AtaquesGecko.MORDIDA.golpes[van][0] - t) / Gecko.RAPIDEZ if van < 2 else INF
		"lengua":
			return (AtaquesGecko.LENGUA[van] - t) / Gecko.RAPIDEZ if van < 2 else INF
		"caida":
			return (AtaquesGecko.CAIDA_SALE + AtaquesGecko.CAIDA_CAE - t) / Gecko.RAPIDEZ
		"rebote":
			if c._tramo > van or van >= AtaquesGecko.REBOTES:  # la mordida del final
				return (c._empieza + AtaquesGecko.REBOTE_PAUSA + c._vuela - t) / Gecko.RAPIDEZ if c._hecho.has("vuela") else INF
			if not c._hecho.has("tramo %d" % van) or (arana.global_position - gecko.global_position).dot(c._hasta - c._desde) < 0.0:
				return INF
			return maxf((arana.global_position - gecko.global_position).slide(Vector3.UP).length() - 6.0, 0.0) / AtaquesGecko.REBOTE_VUELA / Gecko.RAPIDEZ
		"farolazo":
			return ColaGecko.FAROLAZOS[van] - gecko.cola._t if van < 2 else INF
		"barre":
			return ColaGecko.BARRIDAS[van] - gecko.cola._t if van < 2 else INF
	return INF


func _hacer(cual: String, con: String, lejos := 7.0) -> Dictionary:
	await _armar()
	var cuenta := {"F": 0, "bien": 0, "dano": 0.0}
	arana.desvio.desvio.connect(func(_g: Golpe) -> void: cuenta.F += 1)
	arana.esquivo_rojo.connect(func(_j: Node) -> void: cuenta.bien += 1)
	arana.vida.golpeada.connect(func(g: Golpe) -> void: cuenta.dano += 0.0 if g.de_lejos else g.dano)
	arana.colocar(Vector3(0, 0, 2))
	var de_la_cola := cual in ["farolazo", "barre"]
	if de_la_cola:
		gecko._poner(gecko.sobre(Vector3(-20, 8, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
		gecko.estado = "ronda"
		gecko._dura = INF
		gecko.cola.estado = "ronda"
		gecko.cola.global_position = Vector3(0, 0, 2 - lejos)
		gecko.cola.atacar("barrida" if cual == "barre" else cual)
	else:
		gecko.cola.estado = "ronda"
		gecko.cola.process_mode = Node.PROCESS_MODE_DISABLED
		gecko.cola.global_position = Vector3(18, 0, 14)
		if cual == "caida":
			gecko._poner(gecko.sobre(Vector3(3, 0, -3), Vector3.DOWN), Vector3.DOWN, Vector3.BACK)
		elif cual == "mordida":
			gecko._poner(gecko.sobre(Vector3(0, 0, -4), Vector3.UP), Vector3.UP, Vector3.BACK)
		else:
			gecko._poner(gecko.sobre(Vector3(0, 8, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
		gecko.atacar(cual)
	var van := 0
	var antes: float = {"F": 0.09, "salta": 0.20, "dash": 0.14, "dash antes": 0.27, "costado": 0.2}.get(con, 0.0)
	for i in TICS * 6:
		await physics_frame
		Engine.time_scale = 1.0
		if not (gecko.cola.ocupada() if de_la_cola else gecko.estado == "ataque"):
			break
		if con and _falta(cual, van) <= antes and not (cual == "picotazo" and van > 0):
			van += 1
			match con:
				"F":
					arana.desvio.pedir()
				"salta":
					arana.salto.pedir()
				"dash", "dash antes", "costado":
					arana.salto.pedir(Vector3.RIGHT)
	for i in 10:
		await physics_frame
	return cuenta


func _cambio() -> void:
	await _armar()
	_ver("a media vida pasa a la fase 2, sin morirse", gecko.fase == 2 and gecko.vida.actual >= 1.0, [gecko.fase, gecko.vida.actual, gecko.estado])
	_ver("la cola quedó aparte y viva", gecko.cola != null and gecko.cola.viva())
	_ver("se le fueron la armadura y la cola", ["armadura", "casco", "cola", "farol", "papel", "soga_cola"].all(func(n: String) -> bool: return not gecko.modelo.malla(n).visible))
	_ver("y la cola tiene solo lo suyo", gecko.cola.modelo.malla("farol").visible and not gecko.cola.modelo.malla("cuerpo").visible)
	await _armar(true)
	_ver("también si lo agarran en el techo", gecko.fase == 2 and gecko.global_position.y < 0.1, [gecko.fase, gecko.global_position, gecko.estado])
	# la llave con la postura al borde, y los dos cortes de la cola
	await _armar()
	gecko.gastar(99.0)
	_ver("desviar lo deja al borde", gecko.al_borde() and gecko.estado != "rota")
	gecko.vida.actual = 200.0
	gecko.caer_panza_arriba()
	_ver("y al borde, la caída le rompe la postura", gecko.estado == "rota" and gecko.se_remata(), gecko.estado)
	gecko.cola.estado = "ronda"
	gecko.cola.vida.recibir(Golpe.new(200.0, 1.0, arana))
	_ver("la cola aguanta un corte", gecko.cola.viva())
	gecko.cola.vida.recibir(Golpe.new(10.0, 1.0, arana))
	_ver("y muere con el segundo", not gecko.cola.viva() and not gecko.cola.modelo.farol.prendido)
	for i in TICS * 2:
		await physics_frame
	var arena := get_first_node_in_group("terrario")
	_ver("y se cierra la noche", not "noche" in arena or arena.noche > 0.8)
	gecko.vida.actual = 1.0
	gecko.vida.recibir(Golpe.new(10.0, 1.0, arana))
	for i in TICS:
		await physics_frame
	_ver("y él se muere", gecko.vida.actual <= 0.0 and gecko.global_position.y < 0.1 and gecko.modelo.haciendo() == "cae", [gecko.vida.actual, gecko.modelo.haciendo()])


func _contesta(casos: Array) -> void:
	var c: Dictionary
	for caso: Array in casos:
		c = await _hacer(caso[0], "")
		_ver("%s le pega entero a la que se queda quieta" % caso[0], is_equal_approx(c.dano, caso[1]), c)
		c = await _hacer(caso[0], "F")
		var hasta: int = 1 if caso[0] in ["lengua", "farolazo"] else caso[2]  # desviado, ahí se corta
		_ver("%s se desvía" % caso[0], c.F == hasta and c.dano == 0.0, c)
		if caso[0] in ["picotazo", "rebote", "lengua"]:
			_ver("  y queda abierto", gecko.estado in ["abierto", "tirado"], gecko.estado)
		elif caso[0] == "farolazo":
			_ver("  y la cola queda a mano", gecko.cola.estado == "clavada", gecko.cola.estado)


func _de_el() -> void:
	await _contesta([["picotazo", 16.0, 1], ["mordida", 22.0, 2], ["rebote", 46.0, 3], ["lengua", 28.0, 2]])
	var c := await _hacer("lengua", "costado")
	_ver("la lengua también se esquiva de costado", c.dano <= 14.0, c)
	c = await _hacer("caida", "")
	_ver("la caída le pega fuerte", c.dano >= 30.0, c)
	c = await _hacer("caida", "F")
	_ver("y no se desvía", c.F == 0 and c.dano >= 30.0, c)
	for con: String in ["dash", "dash antes"]:
		c = await _hacer("caida", con)
		_ver("con un %s queda panza arriba" % con, c.dano == 0.0 and c.bien == 1 and gecko.estado == "abierto" and gecko._con_panza, [c, gecko.estado])


func _de_la_cola() -> void:
	await _contesta([["farolazo", 36.0, 2]])
	for lejos: float in [4.5, 7.5]:
		var c := await _hacer("barre", "", lejos)
		_ver("la barrida de la cola pega dos veces, a %s" % lejos, c.dano >= 30.0, c)
		c = await _hacer("barre", "salta", lejos)
		_ver("y se salta, y vale", c.dano == 0.0 and c.bien == 2, c)


func _pelea(semilla: int) -> void:
	await _armar(false, semilla)
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	gecko.ataca = true
	gecko.se_mueve = true
	gecko._trepar()
	var hizo := {}
	var antes := ""
	var antes_cola := ""
	var los_dos := 0
	var afuera := 0
	var sin_nada := 0.0
	var peor := 0.0
	for i in TICS * 90:
		await physics_frame
		Engine.time_scale = 1.0
		var ahora := gecko.combate.nombre if gecko.estado == "ataque" else ""
		var de_cola := gecko.cola.estado if gecko.cola.estado in ["farolazo", "barrida"] else ""
		if ahora and ahora != antes:
			hizo[ahora] = hizo.get(ahora, 0) + 1
		if de_cola and de_cola != antes_cola:
			hizo["cola " + de_cola] = hizo.get("cola " + de_cola, 0) + 1
		antes = ahora
		antes_cola = de_cola
		los_dos += int(ahora != "" and de_cola != "")
		sin_nada = 0.0 if ahora or de_cola else sin_nada + 1.0 / TICS
		peor = maxf(peor, sin_nada)
		if not Terrario.INTERIOR.grow(0.05).has_point(gecko.global_position) or not gecko.global_transform.is_finite() or not Terrario.INTERIOR.has_point(gecko.cola.global_position + Vector3.UP * 0.1):
			afuera += 1
		if i % 100 == 0:
			var al_medio := -arana.global_position * Vector3(1, 0, 1)
			arana.direccion = Vector2.ZERO if azar.randf() < 0.4 else (Vector2(al_medio.x, al_medio.z).normalized() if al_medio.length() > 9.0 else Vector2.from_angle(azar.randf() * TAU))
		if i == TICS * 60:
			gecko.cola.morir()
	print(hizo)
	for cual: String in ["picotazo", "mordida", "rebote", "lengua", "caida", "cola farolazo", "cola barrida"]:
		_ver("hace %s" % cual, hizo.has(cual), hizo)
	_ver("nunca atacan los dos a la vez", los_dos == 0, los_dos)
	_ver("ninguno se sale", afuera == 0, afuera)
	_ver("nunca pasan más de 4 segundos sin que ataque nadie", peor < 4.0, peor)


func _probar() -> void:
	var a := OS.get_cmdline_user_args()
	var que := a[0] if a else ""
	if que in ["", "cambio"]:
		await _cambio()
	if que in ["", "el"]:
		await _de_el()
	if que in ["", "cola"]:
		await _de_la_cola()
	if que in ["", "pelea"]:
		await _pelea(int(a[1]) if a.size() > 1 else 1)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
