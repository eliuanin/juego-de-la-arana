extends SceneTree
## La pelea de la v1.38: el golpe llave de cada fase, el costado, la pinza tierna, las crías y la furia.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_llaves.gd -- llaves|costado|tierna|crias

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var arana: Arana
var esc: CharacterBody3D
var fallas := 0
var golpes: Array[Golpe] = []
var hizo: Array[String] = []


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


## La pone a esa distancia y ángulo, mirándolo, con el escorpión quieto.
func _armar(lejos: float, angulo := 0.0) -> void:
	esc.ataca = false
	esc.objetivo = null
	esc.colocar(Vector3.ZERO, 0.0)
	arana.direccion = Vector2.ZERO
	var d := Vector3(sin(deg_to_rad(angulo)), 0, cos(deg_to_rad(angulo)))
	arana.colocar(d * lejos)
	await _pasar(150)
	arana.colocar(d * lejos)
	arana.rotation.y = atan2(-d.x, -d.z)
	golpes.clear()
	hizo.clear()
	esc._solo_f = 0
	esc._dolida = -1.0
	esc.objetivo = arana


func _al_borde() -> void:
	esc.postura.gastada = esc.vida.postura() - 1.0
	esc.postura._t = 0.0


func _fase(cual: int) -> void:
	if esc.fase < 2 and cual >= 2:
		esc._fase_dos()
		esc._t_pinza = esc.PINZA_CRECE + 1.0
		await _pasar(30)
	if esc.fase < 3 and cual >= 3:
		esc._fase_tres()
		esc._crias_pendientes = 0
		esc._espera_crias = 9999.0
		while esc.colas.crecida < 1.0: await _pasar(1)


## Hace ese golpe y la araña contesta "antes" segundos antes de que pegue. "como": f, costado, adelante, saltar o nada.
func _contestar(golpe: String, como: String, antes: float) -> void:
	esc.ataca = true
	esc.atacar(golpe)
	var listo := false
	var t := 0
	while esc.estado in [esc.Estado.ATACANDO, esc.Estado.LATIGANDO] and t < 600:
		var falta: float
		if golpe == "latigos":
			falta = esc._cuando_pega(2) + ColasLatigo.RAS_DURA * 0.5 - esc._t_accion
			for k in 2:  # los dos primeros, con F
				if absf(esc._cuando_pega(k) + 0.02 - esc._t_accion) < 0.005: arana.desvio.pedir()
		else:
			var a: Dictionary = Ataques.LISTA[golpe]
			falta = (a.pega.x - esc.cuadro) / Ataques.CUADROS
		if not listo and falta < antes:
			listo = true
			match como:
				"f": arana.desvio.pedir()
				"costado": arana.salto.pedir(Vector3.RIGHT)
				"adelante": arana.salto.pedir((esc.global_position - arana.global_position) * Vector3(1, 0, 1))
				"saltar": arana.salto.pedir()
		await _pasar(1)
		t += 1
	esc.ataca = false


const ColasLatigo := preload("res://jefes/escorpion/colas_latigo.gd")


func _llaves() -> void:
	for i in 12:
		esc.estado = esc.Estado.ATACANDO
		esc.ataque = "coletazo"
		esc.al_ser_desviado(Golpe.new(10.0, 1.0, esc))
	_comprobar(esc.estado == esc.Estado.ATACANDO and esc.al_borde(), "doce desvíos lo dejan al borde, pero no se la rompen")
	for c: Array in [[1, "aguijonazo", "costado", 0.15, 6.0], [2, "tenaza", "adelante", 0.12, 6.2], [3, "latigos", "saltar", 0.3, 7.0]]:
		await _fase(c[0])
		await _armar(c[4])
		_al_borde()
		await _contestar(c[1], "f", 0.08)
		_comprobar(esc.estado != esc.Estado.DESVIADO, "fase %d: a %s con F no se la rompe" % [c[0], c[1]])
		await _armar(c[4])
		esc.postura.reponer()
		await _contestar(c[1], c[2], c[3])
		_comprobar(esc.estado == esc.Estado.DESVIADO and not esc.se_remata() and golpes.is_empty(), "  con %s queda abierto un rato (%d golpes)" % [c[2], golpes.size()])
		await _armar(c[4])
		_al_borde()
		await _contestar(c[1], c[2], c[3])
		_comprobar(esc.estado == esc.Estado.DESVIADO and esc.se_remata() and golpes.is_empty(), "  y al borde pierde la postura (%d golpes)" % golpes.size())
		if c[0] == 1:
			var n := 0
			while esc.estado == esc.Estado.DESVIADO and n < 1200:
				await _pasar(1)
				n += 1
			_comprobar(absf(n / 120.0 - Ataques.POSTURA_ROTA) < 0.1, "  con la cola clavada %.1f s" % (n / 120.0))
	await _armar(7.0)
	await _contestar("latigos", "nada", 0.0)
	_comprobar(golpes.any(func(g: Golpe) -> bool: return not g.desviable), "el tercer látigo le pega a la que no salta")


## Sin contestar nada de otra manera, el combo termina en la tenaza. Y no una vez tras otra.
func _repite_f() -> void:
	await _armar(6.0)
	esc.ataca = true
	esc._pausa = 99.0
	esc._solo_f = Ataques.REPITE_F
	esc.hacer_patron("uno_dos_aguijon")
	for i in 600:
		if esc.estado != esc.Estado.ATACANDO: break
		esc._solo_f = maxi(esc._solo_f, Ataques.REPITE_F if hizo.size() < 3 else 0)
		arana.desvio._t = 0.0
		await _pasar(1)
	_comprobar(hizo.size() == 3 and hizo[2] == "tenaza", "si solo usa F, el combo termina en la tenaza (%s)" % [hizo])


## Acompañándolo pegada al costado no se salva: los golpes la alcanzan.
func _costado() -> void:
	await _repite_f()
	for fase in [1, 2, 3]:
		await _fase(fase)
		for angulo: float in [60.0, -60.0]:
			await _armar(4.0, angulo)
			var tocados := [0]
			var viejo: Callable = arana.vida.defensa
			arana.vida.defensa = func(g: Golpe) -> int:
				tocados[0] += 1
				return Golpe.Resultado.IGNORADO
			esc._espera_enterrar = 99.0
			esc._pausa = 0.0
			esc.ataca = true
			var racha := 0
			var peor := 0
			for i in 120 * 15:
				var r: float = esc.rotation.y + deg_to_rad(angulo)
				var d: Vector3 = esc.global_position + Vector3(sin(r), 0, cos(r)) * 4.0 - arana.global_position
				arana.direccion = Vector2(d.x, d.z).limit_length(1.0)
				var n: int = tocados[0]
				await _pasar(1)
				racha = racha + 1 if tocados[0] == n else 0
				peor = maxi(peor, racha)
			arana.vida.defensa = viejo
			esc.ataca = false
			_comprobar(tocados[0] >= 5 and peor < 120 * 6, "fase %d, acompañándolo al costado (%d°): la alcanza %d veces en 15 s; lo más a salvo, %.1f s" % [fase, angulo, tocados[0], peor / 120.0])
	for lado: String in ["L", "R"]:
		await _armar(4.6, 65.0 if lado == "L" else -65.0)
		esc.ataca = true
		esc.atacar("codazo_" + lado)
		while esc.estado == esc.Estado.ATACANDO: await _pasar(1)
		esc.ataca = false
		_comprobar(golpes.size() == 1, "el codazo %s le pega a la que tiene de ese lado" % lado)


func _cortar(zona: String, dano: float) -> Golpe:
	var g := Golpe.new(dano, 1.0, arana)
	for z: ZonaGolpeable in esc.modelo.zonas:
		if z.name == zona:
			g.zona = z
			g.punto = z.global_position
	esc.vida.recibir(g)
	return g


func _tierna() -> void:
	_comprobar(_cortar("zona_pinza_R", 10.0).dano == 10.0, "en la primera fase la pinza derecha es como las demás")
	await _fase(2)
	await _pasar(60)
	await _armar(5.5)
	esc.vida.inmortal = true
	esc.postura.reponer()
	_comprobar(_cortar("zona_pinza_R", 10.0).dano == 15.0 and esc.postura.gastada == Ataques.TIERNA_POSTURA, "la tierna duele más y le gasta la postura")
	_comprobar(_cortar("zona_pinza_L", 10.0).dano == 10.0 and esc.postura.gastada == Ataques.TIERNA_POSTURA, "  la otra no")
	esc.ataca = true
	esc._pausa = 99.0
	for i in 240:
		if hizo.is_empty(): await _pasar(1)
	_comprobar(hizo == Array(["barrida"], TYPE_STRING, "", null), "y contesta con la barrida (%s)" % [hizo])
	esc.ataca = false
	await _armar(5.5)
	esc._dano_tierna = 0.0
	var n := 0
	while esc.estado != esc.Estado.DESVIADO and n < 30:
		_cortar("zona_pinza_R", 12.0)
		n += 1
	_comprobar(n == ceili(Ataques.TIERNA_AGUANTA / (12.0 * Ataques.TIERNA_DUELE)) and esc.modelo.pinza_derecha < 0.1 and not esc.se_remata(), "con %d cortes se le quiebra y queda abierto, sin remate" % n)
	await _pasar(roundi((esc.PINZA_CRECE + 1.5) * 120))
	_comprobar(esc.modelo.pinza_derecha > 1.0, "  y le vuelve a brotar")
	# de perfil: la sana adelante
	await _armar(5.5)
	await _pasar(240)
	var d := arana.global_position - esc.global_position
	_comprobar(rad_to_deg(angle_difference(esc.rotation.y, atan2(d.x, d.z))) > 15.0, "descansando la cuida: se para con la sana adelante")
	# el amague
	var frenos := 0
	var limpios := 0
	for i in 8:
		await _armar(4.6, 180.0)
		esc.ataca = true
		esc.patron = "cola"
		esc._pasos = ["coletazo", "vuelta"]
		esc._paso = 1
		esc._empezar_golpe("vuelta")
		if esc._amaga:
			frenos += 1
			var t := 0
			while not esc._pegando and esc.estado == esc.Estado.ATACANDO:
				await _pasar(1)
				t += 1
			_comprobar(absf(esc._amagado - Ataques.AMAGA_DURA) < 0.02 and esc._pegando, "amaga %.2f s y después pega" % esc._amagado) if frenos == 1 else null
		elif i < 2:
			limpios += 1
		esc.ataca = false
	_comprobar(limpios == 2 and frenos >= 1 and frenos < 6, "las dos primeras vueltas van limpias; de ocho, amagó %d" % frenos)


func _crias() -> void:
	await _fase(3)
	await _armar(6.0)
	esc._crias_pendientes = esc.CRIAS_AL_EMPEZAR
	esc._espera_crias = 0.0
	await _pasar(240)
	_comprobar(esc.crias.size() == 3, "bajan %d crías" % esc.crias.size())
	for c in esc.crias:
		c.objetivo = null
	esc._descansar()
	_comprobar(is_equal_approx(esc._pausa, Ataques.DESCANSO[2] + Ataques.CRIAS_DESCANSO) and esc._apuro() < 1.0, "con ellas descansa %.2f s y pega más lento" % esc._pausa)
	for i in 2:
		esc.crias[0].vida.recibir(Golpe.new(5.0))
		await _pasar(5)
	_comprobar(not esc._enfurece and esc.crias.size() == 1, "con una viva no se enfurece")
	await _pasar(120 * 3)
	_comprobar(esc.crias.size() == 1, "  y no le bajan más mientras tanto")
	esc.crias[0].vida.recibir(Golpe.new(5.0))
	await _pasar(5)
	_comprobar(esc._enfurece, "al morir la última se enfurece")
	for aguanta: bool in [true, false]:
		await _armar(6.0)
		esc._enfurece = true
		esc._pausa = 0.0
		var viejo: Callable = arana.vida.defensa
		if aguanta:
			arana.vida.defensa = func(g: Golpe) -> int: return Golpe.Resultado.DESVIADO if g.desviable else Golpe.Resultado.IGNORADO
		else:
			arana.vida.defensa = func(_g: Golpe) -> int: return Golpe.Resultado.IGNORADO
		esc.ataca = true
		var n := 0
		while esc.estado != esc.Estado.DESVIADO and n < 120 * 14:
			await _pasar(1)
			n += 1
		_comprobar(hizo.size() == 6 and esc.estado == esc.Estado.DESVIADO, "la furia: %s, en %.1f s" % [hizo, n / 120.0])
		_comprobar(esc.se_remata() == aguanta, "  %s" % ("aguantándola se lo puede rematar" if aguanta else "si no le contestó nada, no"))
		n = 0
		while esc.estado == esc.Estado.DESVIADO:
			await _pasar(1)
			n += 1
		_comprobar(absf(n / 120.0 - (Ataques.FURIA_ABRE if aguanta else Ataques.FURIA_CANSA)) < 0.05, "  queda abierto %.1f s" % (n / 120.0))
		arana.vida.defensa = viejo
		esc.ataca = false


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(30)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.trepa_caminando = false
	arana.vida.inmortal = true
	esc.vida.inmortal = true
	esc.ataca = false
	esc.azar.seed = 4
	arana.vida.golpeada.connect(func(g: Golpe) -> void: golpes.append(g))
	esc.ataco.connect(func(n: String) -> void: hizo.append(n))
	match OS.get_cmdline_user_args()[0]:
		"llaves": await _llaves()
		"costado": await _costado()
		"tierna": await _tierna()
		"crias": await _crias()
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
