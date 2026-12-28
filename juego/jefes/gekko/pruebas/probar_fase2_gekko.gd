extends SceneTree
## La fase 2 de Yamori: el cambio, la cola tirada con el farol prendido, cada ataque de él con su respuesta, y una pelea entera
## (que no se salga, que use todo y que no se quede sin atacar).
## godot --headless --path juego --fixed-fps 60 --script res://jefes/gekko/pruebas/probar_fase2_gekko.gd -- cambio|el|techo|tandas|cola|camuflaje|pelea [semilla]

var TICS := Engine.physics_ticks_per_second
var fallas := 0
var e: Node3D
var arana: Arana
var gekko: Gekko


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print(("bien   " if bien else "FALLA  ") + que + ("" if bien else "  " + str(dato)))
	fallas += int(not bien)


## Arma la pelea y la lleva a la fase 2 con un golpe. Si desde_arriba, lo agarra en el techo.
func _armar(desde_arriba := false, semilla := 5, donde := Vector3(0, 0, -4), mira := Vector3.BACK) -> void:
	Engine.time_scale = 1.0
	if e:
		e.free()
	await physics_frame
	e = load("res://terrarios/pelea_gekko.tscn").instantiate()
	root.add_child(e)
	await physics_frame
	arana = e.get_node("Arana")
	gekko = e.get_node("Gekko")
	arana.controlada = false
	arana.vida.maxima = 100000.0
	arana.vida.actual = 100000.0
	arana.colocar(Vector3(0, 0, 8))
	gekko.ataca = false
	gekko.se_mueve = false
	gekko.azar.seed = semilla
	if desde_arriba:
		gekko._poner(gekko.sobre(donde, Vector3.DOWN), Vector3.DOWN, mira)
	else:
		gekko._poner(gekko.sobre(donde, Vector3.UP), Vector3.UP, mira)
	gekko.estado = "techo" if desde_arriba else "ronda"
	gekko.vida.recibir(Golpe.new(5000.0, 1.0, arana))
	for i in TICS * 6:
		await physics_frame
		Engine.time_scale = 1.0
		if gekko.fase == 2:
			break


## Cuánto falta para el golpe que sigue, en segundos.
func _falta(cual: String, van: int) -> float:
	var c := gekko.combate as OscurasGekko
	var t := c.t
	match cual:
		"picotazo":
			return (AtaquesGekko.PICOTAZO_PREPARA + c._vuela - t) / Gekko.RAPIDEZ if c._vuela > 0.0 else INF
		"mordida":
			return (AtaquesGekko.MORDIDA.golpes[van][0] - t) / Gekko.RAPIDEZ if van < 2 else INF
		"lengua":
			return (AtaquesGekko.LENGUA[van] - t) / Gekko.RAPIDEZ if van < 2 else INF
		"caida":
			return (AtaquesGekko.CAIDA_SALE + AtaquesGekko.CAIDA_CAE - t) / Gekko.RAPIDEZ
		"rebote":
			if c._tramo > van or van >= AtaquesGekko.REBOTES:  # la mordida del final
				return (c._empieza + AtaquesGekko.REBOTE_PAUSA + c._vuela - t) / Gekko.RAPIDEZ if c._hecho.has("vuela") else INF
			if c._tramo < van or not c._hecho.has("vuela%d" % van):
				return INF
			return ((AtaquesGekko.PICOTAZO_PREPARA if van == 0 else c._empieza + AtaquesGekko.REBOTE_PAUSA) + c._vuela - t) / Gekko.RAPIDEZ
	return INF


func _hacer(cual: String, con: String) -> Dictionary:
	await _armar()
	var cuenta := {"F": 0, "bien": 0, "dano": 0.0}
	arana.desvio.desvio.connect(func(_g: Golpe) -> void: cuenta.F += 1)
	arana.esquivo_rojo.connect(func(_j: Node) -> void: cuenta.bien += 1)
	arana.vida.golpeada.connect(func(g: Golpe) -> void: cuenta.dano += 0.0 if g.de_lejos else g.dano)
	arana.colocar(Vector3(0, 0, 2))
	if cual == "caida":
		gekko._poner(gekko.sobre(Vector3(3, 0, -3), Vector3.DOWN), Vector3.DOWN, Vector3.BACK)
	elif cual == "mordida":
		gekko._poner(gekko.sobre(Vector3(0, 0, -4), Vector3.UP), Vector3.UP, Vector3.BACK)
	else:
		gekko._poner(gekko.sobre(Vector3(0, 8, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
	gekko.atacar(cual)
	var van := 0
	var antes: float = {"F": 0.09, "salta": 0.20, "dash": 0.14, "dash antes": 0.27, "dash con tiempo": 0.45, "dash apenas avisa": 0.62, "costado": 0.2}.get(con, 0.0)
	for i in TICS * 6:
		await physics_frame
		Engine.time_scale = 1.0
		if gekko.estado != "ataque":
			break
		if con and _falta(cual, van) <= antes and not (cual in ["picotazo", "caida"] and van > 0):
			van += 1
			match con:
				"F":
					arana.desvio.pedir()
				"salta":
					arana.salto.pedir()
				"dash", "dash antes", "dash con tiempo", "dash apenas avisa", "costado":
					arana.salto.pedir(Vector3.RIGHT)
	for i in 10:
		await physics_frame
	return cuenta


func _cambio() -> void:
	await _armar()
	_ver("gastada la primera parte pasa a la fase 2, sin morirse", gekko.fase == 2 and gekko.vida.actual >= 1.0, [gekko.fase, gekko.vida.actual, gekko.estado])
	_ver("la cola quedó aparte", gekko.cola != null)
	_ver("se le fueron la armadura y la cola", ["armadura", "casco", "cola", "farol", "papel", "soga_cola"].all(func(n: String) -> bool: return not gekko.modelo.malla(n).visible))
	_ver("y la cola tiene solo lo suyo", gekko.cola.modelo.malla("farol").visible and not gekko.cola.modelo.malla("cuerpo").visible)
	await _armar(true)
	_ver("también si lo agarran en el techo", gekko.fase == 2 and gekko.global_position.y < 0.1, [gekko.fase, gekko.global_position, gekko.estado])
	# la llave con la postura al borde
	await _armar()
	gekko.gastar(99.0)
	_ver("desviar lo deja al borde", gekko.al_borde() and gekko.estado != "rota")
	gekko.vida.actual = 200.0
	gekko.caer_panza_arriba()
	_ver("y al borde, la caída le rompe la postura", gekko.estado == "rota" and gekko.se_remata(), gekko.estado)
	gekko.vida.actual = 1.0
	gekko.vida.recibir(Golpe.new(10.0, 1.0, arana))
	for i in TICS:
		await physics_frame
	_ver("y al morir él se apaga el farol", not gekko.cola.modelo.farol.prendido)
	_ver("y él se muere", gekko.vida.actual <= 0.0 and gekko.global_position.y < 0.1 and gekko.modelo.haciendo() == "cae", [gekko.vida.actual, gekko.modelo.haciendo()])


func _contesta(casos: Array) -> void:
	var c: Dictionary
	for caso: Array in casos:
		c = await _hacer(caso[0], "")
		_ver("%s le pega entero a la que se queda quieta" % caso[0], is_equal_approx(c.dano, caso[1]), c)
		c = await _hacer(caso[0], "F")
		_ver("%s se desvía" % caso[0], c.F == caso[2] and c.dano == 0.0, c)
		if caso[0] in ["rebote", "lengua"]:
			_ver("  y con el último queda abierto", gekko.estado in ["abierto", "tirado"], gekko.estado)
		elif caso[0] == "picotazo":
			_ver("  y no lo tira", gekko.estado not in ["abierto", "tirado"], gekko.estado)


## Qué le sigue a cada ataque, y cuánto queda abierto.
func _de_las_tandas() -> void:
	for caso: Array in [["rebote", ["lengua"]], ["lengua", ["picotazo", "mordida"]], ["picotazo", ["mordida"]]]:
		await _armar()
		arana.colocar(Vector3(0, 0, 2))
		gekko.ataca = true
		gekko.se_mueve = true
		gekko._sin_camuflar = 99
		if caso[0] == "picotazo":
			gekko._poner(gekko.sobre(Vector3(0, 8, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
			gekko._van = 1
		else:
			gekko._poner(gekko.sobre(Vector3(0, 8, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
		gekko.atacar(caso[0])
		var salen := []
		var antes: String = caso[0]
		var descanso := 0.0
		var quieto := 0.0
		for i in TICS * 12:
			await physics_frame
			Engine.time_scale = 1.0
			var ahora := gekko.combate.nombre if gekko.estado == "ataque" else ""
			quieto = quieto + 1.0 / TICS if gekko.estado == "descanso" else 0.0
			descanso = maxf(descanso, quieto)
			if ahora and ahora != antes:
				salen.append(ahora)
				if salen.size() == caso[1].size():
					break
			antes = ahora
		_ver("después de %s sigue %s sin descansar" % [caso[0], caso[1]], salen == caso[1] and descanso < 0.4, [salen, descanso])
	await _armar()
	gekko.derribar(Gekko.ABRE)
	var abierto := 0
	for i in TICS * 3:
		await physics_frame
		Engine.time_scale = 1.0
		abierto += int(gekko.estado == "abierto")
	_ver("abierto dura 1,1 s", absf(float(abierto) / TICS - 1.1) < 0.1, float(abierto) / TICS)


## Trepada contra la pared de la derecha: camina un rato para arriba (con mucho rato llega al techo).
func _trepar(rato: float, donde_z: float) -> void:
	await _armar()
	arana.vida.maxima = 1000.0
	arana.vida.actual = 1000.0
	arana.colocar(Vector3(Terrario.INTERIOR.end.x - 3.0, 0, donde_z))
	arana.rotation.y = PI / 2
	arana.direccion = Vector2(1, 0)
	for i in TICS * 8:
		await physics_frame
		Engine.time_scale = 1.0
		if arana.pegada:
			break
	for i in int(TICS * rato):
		await physics_frame
		Engine.time_scale = 1.0
	arana.direccion = Vector2.ZERO


func _del_techo() -> void:
	for caso: Array in [["abajo en la pared", 0.2, 0.0], ["arriba en la pared", 1.6, 0.0], ["en el techo", 4.0, 0.0], ["en un rincón del techo", 4.0, Terrario.INTERIOR.position.z + 2.0], ["en un rincón de la pared", 0.8, Terrario.INTERIOR.position.z + 2.0]]:
		for con: String in ["", "F"]:
			await _trepar(caso[1], caso[2])
			var donde := arana.global_position
			var trepada := arana.pegada
			gekko._poner(gekko.sobre(Vector3(0, 0, -4), Vector3.UP), Vector3.UP, Vector3.BACK)
			gekko.ataca = true
			gekko.se_mueve = true
			gekko._pasar("ronda", 0.3)
			var dano := [0.0]
			var paradas := [0]
			arana.vida.golpeada.connect(func(g: Golpe) -> void: dano[0] += 0.0 if g.de_lejos else g.dano)
			arana.desvio.desvio.connect(func(_g: Golpe) -> void: paradas[0] += 1)
			var hizo := ""
			var apretado := false
			for i in TICS * 6:
				await physics_frame
				Engine.time_scale = 1.0
				if gekko.estado == "ataque":
					hizo = gekko.combate.nombre
					var c := gekko.combate as OscurasGekko
					if con == "F" and not apretado and c._vuela > 0.0 and (AtaquesGekko.CAZADA_PREPARA + c._vuela - c.t) / Gekko.RAPIDEZ <= 0.09:
						apretado = true
						arana.desvio.pedir()
				elif hizo:
					break
			for i in TICS / 2:
				await physics_frame
			var dato := [trepada, donde, hizo, dano[0], paradas[0], arana.pegada, gekko.global_position]
			if con == "":
				_ver("%s: salta, le pega y la baja" % caso[0], trepada and hizo == "cazada" and dano[0] >= 24.0 and not arana.pegada, dato)
			else:
				_ver("  y desviada no le entra ni se cae", trepada and hizo == "cazada" and dano[0] == 0.0 and paradas[0] == 1 and arana.pegada, dato)


func _de_el() -> void:
	await _contesta([["picotazo", 16.0, 1], ["mordida", 22.0, 2], ["rebote", 46.0, 3], ["lengua", 28.0, 2]])
	var c := await _hacer("lengua", "costado")
	_ver("la lengua también se esquiva de costado", c.dano <= 14.0, c)
	c = await _hacer("caida", "")
	_ver("la caída le pega fuerte", c.dano >= 30.0, c)
	c = await _hacer("caida", "F")
	_ver("y no se desvía", c.F == 0 and c.dano >= 30.0, c)
	for con: String in ["dash", "dash antes", "dash con tiempo", "dash apenas avisa"]:
		c = await _hacer("caida", con)
		_ver("con un %s queda panza arriba" % con, c.dano == 0.0 and c.bien == 1 and gekko.estado == "abierto" and gekko._con_panza, [c, gekko.estado])


## Se borra contra la pared, se corre a otro lado y vuelve a verse al atacar. Una telaraña o un solo corte lo tiran.
func _del_camuflaje() -> void:
	for con: String in ["", "tela", "corte"]:
		await _armar()
		gekko._poner(gekko.sobre(Vector3(-8, 7, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
		arana.colocar(Vector3(0, 0, -8))
		gekko.ataca = true
		gekko.se_mueve = true
		var de := gekko.global_position
		var camara: CamaraArana = e.get_node("CamaraArana")
		camara.fijar(gekko)
		for i in 3:
			await process_frame
		var fijado := camara.fijado == gekko and arana.fijado == gekko
		gekko._camuflarse()
		for i in TICS:
			await physics_frame
			Engine.time_scale = 1.0
		_ver("la cámara lo tenía fijado y lo suelta", fijado and not camara.fijado and not arana.fijado, [fijado, camara.fijado])
		_ver("  y no se lo puede volver a fijar", camara._mas_cercano() != gekko)
		_ver("camuflado no se ve la piel, y los ojos sí", gekko.modelo.camufla == 1.0 and gekko.modelo.ojos.visible and gekko.modelo.malla("ojos").visible, gekko.modelo.camufla)
		if con == "tela":
			arana.telarana.pegada.emit(gekko.global_position, gekko.cara, gekko)
		elif con == "corte":
			gekko.vida.recibir(Golpe.new(5.0, 1.0, arana))
		for i in TICS * 4:
			await physics_frame
			Engine.time_scale = 1.0
			if gekko.estado == ("ataque" if con == "" else "tirado"):
				break
		var a_donde := gekko.global_position
		for i in TICS:
			await physics_frame
		if con:
			_ver("  una %s lo tira y se lo vuelve a ver" % con, gekko.cara == Vector3.UP and gekko.modelo.camufla == 0.0, [gekko.estado, gekko.modelo.camufla])
		else:
			_ver("  y de vuelta a la vista, sí", camara._mas_cercano() == gekko)
			_ver("  se corrió, y al atacar se lo vuelve a ver", a_donde.distance_to(de) > 5.0 and gekko.modelo.camufla == 0.0, [a_donde, gekko.modelo.camufla])


## Cae y no se mueve más, entera adentro, apoyada en el piso y con el farol prendido, la suelte donde la suelte.
func _de_la_cola() -> void:
	for donde: Array in [["en el medio", Vector3(0, 0, -4), Vector3.BACK], ["contra la pared", Vector3(0, 0, -20), Vector3.BACK], ["en un rincón", Vector3(-26, 0, -20), Vector3(1, 0, 1).normalized()]]:
		await _armar(false, 5, donde[1], donde[2])
		for i in TICS * 3:
			await physics_frame
			Engine.time_scale = 1.0
		var m := gekko.cola.modelo
		var antes := _puntos(m)
		var mueve := 0.0
		for i in TICS * 2:
			await physics_frame
			var ahora := _puntos(m)
			for k in ahora.size():
				mueve = maxf(mueve, ahora[k].distance_to(antes[k]))
		_ver("suelta %s, la cola queda quieta" % donde[0], mueve < 0.05, mueve)
		_ver("  acostada en el piso", antes.slice(0, 8).all(func(p: Vector3) -> bool: return p.y > 0.05 and p.y < 0.8), antes)
		_ver("  adentro de la arena", antes.all(func(p: Vector3) -> bool: return Terrario.INTERIOR.has_point(p)), antes)
		_ver("  y el farol sigue prendido, en el piso", m.farol.prendido and m.farol._luz.light_energy > 1.0 and antes[-1].y < 0.8, [m.farol._luz.light_energy, antes[-1]])


func _puntos(m: ModeloGekko) -> Array:
	return range(1, 8).map(func(i: int) -> Vector3: return m.hueso("cola%d" % i)) + [m.farol.nace(), m.farol.centro()]


func _pelea(semilla: int) -> void:
	await _armar(false, semilla)
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	gekko.ataca = true
	gekko.se_mueve = true
	gekko._trepar()
	var hizo := {}
	var camuflado := 0
	var antes := ""
	var afuera := 0
	var sin_nada := 0.0
	var peor := 0.0
	for i in TICS * 90:
		await physics_frame
		Engine.time_scale = 1.0
		var ahora := gekko.combate.nombre if gekko.estado == "ataque" else ""
		if ahora and ahora != antes:
			hizo[ahora] = hizo.get(ahora, 0) + 1
		antes = ahora
		camuflado += int(gekko.modelo.camufla == 1.0)
		sin_nada = 0.0 if ahora or gekko.estado == "camufla" else sin_nada + 1.0 / TICS
		peor = maxf(peor, sin_nada)
		if not Terrario.INTERIOR.grow(0.05).has_point(gekko.global_position) or not gekko.global_transform.is_finite():
			afuera += 1
		if i % 100 == 0:
			var al_medio := -arana.global_position * Vector3(1, 0, 1)
			arana.direccion = Vector2.ZERO if azar.randf() < 0.4 else (Vector2(al_medio.x, al_medio.z).normalized() if al_medio.length() > 9.0 else Vector2.from_angle(azar.randf() * TAU))
	print(hizo)
	for cual: String in ["picotazo", "mordida", "rebote", "lengua", "caida"]:
		_ver("hace %s" % cual, hizo.has(cual), hizo)
	_ver("se camufla cada tanto", camuflado > TICS * 5 and camuflado < TICS * 45, camuflado / TICS)
	_ver("ninguno se sale", afuera == 0, afuera)
	_ver("nunca pasan más de 4 segundos sin que ataque o aceche camuflado", peor < 4.0, peor)


func _probar() -> void:
	var a := OS.get_cmdline_user_args()
	var que := a[0] if a else ""
	if que in ["", "cambio"]:
		await _cambio()
	if que in ["", "el"]:
		await _de_el()
	if que in ["", "techo"]:
		await _del_techo()
	if que in ["", "tandas"]:
		await _de_las_tandas()
	if que in ["", "cola"]:
		await _de_la_cola()
	if que in ["", "camuflaje"]:
		await _del_camuflaje()
	if que in ["", "pelea"]:
		await _pelea(int(a[1]) if a.size() > 1 else 1)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
