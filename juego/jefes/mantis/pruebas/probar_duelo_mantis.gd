extends SceneTree
## La pelea por turnos de la mantis (v1.42): tres cortes y el cuarto lo para, el contragolpe, los combos de dos respuestas,
## el robo de turno, la clavada con las hoces enterradas y el último cruce.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/mantis/pruebas/probar_duelo_mantis.gd -- [turnos|contragolpe|baja|gancho|robo|clavada|cruce|solo_f]

const PARTES := ["turnos", "contragolpe", "baja", "gancho", "robo", "clavada", "cruce", "solo_f"]

var fallas := 0
var arana: Arana
var mantis: Mantis
var llegan: Array[Golpe] = []
var desviados: Array[Golpe] = []
var _antes := 0.0
var _hace := 0.0


func _initialize() -> void:
	_probar(OS.get_cmdline_user_args())


func _probar(que: PackedStringArray) -> void:
	for parte: String in (que if que else PackedStringArray(PARTES)):
		await call("_probar_" + parte)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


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


func _poner(lejos: float) -> void:
	llegan.clear()
	desviados.clear()
	arana.vida.actual = arana.vida.maxima
	mantis.position = Vector3(0, 0, -4)
	mantis.rotation = Vector3.ZERO
	mantis.modelo.vencido = 0.0
	mantis.modelo.plantar()
	mantis._cadena = 0
	mantis._enterrada = false
	arana.colocar(Vector3(0, 0, -4 + lejos))
	arana.rotation.y = PI
	_antes = 0.0
	await physics_frame


func _esperar(segundos: float) -> void:
	for i in roundi(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _corte() -> Golpe:
	var g := Golpe.new(10.0, 1.0, arana)
	mantis.vida.recibir(g)
	return g


## Levanta la katana justo antes de lo que se desvía.
func _desviar() -> void:
	var c := mantis.combate
	if mantis.estado == "ataque" and not c._datos.is_empty() and c.espera <= 0.0:
		for g: Array in c._datos.golpes:
			var cuando: float = g[0] - 0.12 * Mantis.RAPIDEZ
			if not c._roja(g) and _antes < cuando and c.t >= cuando and c.t < cuando + 0.15:
				arana.desvio.pedir()
		_antes = c.t
	for e: Node in mantis.get_parent().get_children():  # la medialuna alta, cuando está por llegar
		if e is EfectoHoz and e._golpe and e._golpe.desviable and not e.has_meta("pedida") and e.global_position.distance_to(arana.global_position + Vector3.UP) < 3.8:
			e.set_meta("pedida", true)
			arana.desvio.pedir()


func _probar_turnos() -> void:
	for fase: int in [1, 2]:
		await _armar(fase)
		mantis.se_mueve = true
		var siempre := true
		var antes := 0
		for vez in 20:
			await _poner(3.2)
			mantis._pasar("descanso", 1.5)
			for i in 4:
				var g := _corte()
				if i < 3:
					antes += int(g.resultado == Golpe.Resultado.DESVIADO)
				else:
					siempre = siempre and g.resultado == Golpe.Resultado.DESVIADO
				if i < 3:
					await _esperar(0.33)
			await physics_frame
			await physics_frame
			siempre = siempre and mantis.combate.nombre.begins_with("arrebato")
			mantis.combate.cortar()
			mantis._pasar("descanso", 1.0)
			mantis.vida.actual = 400.0 if fase == 1 else 220.0
		_ver("fase %d: tres cortes entran y el cuarto lo para siempre, con un arrebato" % fase, siempre and antes == 0)
		await _poner(3.2)
		mantis._pasar("descanso", 0.3)
		var estuvo := true
		for i in 3:
			_corte()
			await _esperar(0.40)
			estuvo = estuvo and mantis.estado == "descanso"
		_ver("fase %d: mientras le da sus tres cortes no la interrumpe" % fase, estuvo, mantis.estado)


func _probar_contragolpe() -> void:
	await _armar(1)
	for al_borde: bool in [false, true]:
		await _poner(3.2)
		mantis.postura.gastada = 2.0 if al_borde else 0.0
		mantis._pasar("descanso", 1.5)
		for i in 3:
			_corte()
			await _esperar(0.33)
		var nombre := ""
		var roto := false
		for i in 120 * 3:
			await physics_frame
			if mantis.combate.nombre:
				nombre = mantis.combate.nombre
			_desviar()
			if mantis.estado == "rota":
				roto = true
				break
		_ver("si para después del tercero, tira el contragolpe", nombre == "contragolpe", nombre)
		_ver("  %s: desviarlo la abre%s" % ["al borde" if al_borde else "entera", " y se le puede clavar la katana" if al_borde else ", sin clavarle la katana"], roto and mantis.se_remata() == al_borde, [roto, mantis.se_remata(), mantis.postura.gastada])
		await _esperar(3.5)
		mantis._pasar("descanso", 0.1)
	# sin pegarle nunca viene
	await _armar(1)
	arana.vida.inmortal = true
	var vino := false
	for i in 120 * 40:
		await physics_frame
		_desviar()
		vino = vino or mantis.combate.nombre == "contragolpe"
	_ver("si no la atacan, el contragolpe no viene nunca", not vino)
	_ver("y con puros desvíos no pierde la postura: queda al borde", mantis.al_borde() and mantis.vida.actual == mantis.vida.maxima, mantis.postura.gastada)
	await _poner(3.2)
	mantis._empezar_ataque("contragolpe")
	await _esperar(1.5)
	_ver("si no se desvía, pega", llegan.size() == 1, llegan.size())


## Los combos con la medialuna baja: con F sola entra; saltándola, no, y vale como un desvío.
func _probar_baja() -> void:
	for caso: Array in [["combo_largo", 5.2], ["medialunas", 8.0]]:
		for salta: bool in [false, true]:
			await _armar(2)
			mantis.ataca = false
			await _poner(caso[1])
			mantis._empezar_ataque(caso[0])
			var cuando := 0.0
			for s: Array in mantis.combate._datos.suelta:
				if s[1] == "baja":
					cuando = s[0]
			var salto := false
			var premio := [0]
			arana.esquivo_rojo.connect(func(_j: Node) -> void: premio[0] += 1)
			while mantis.estado == "ataque":
				await physics_frame
				_desviar()
				if salta and not salto and mantis.combate.t > cuando - 0.05:
					salto = true
					arana.salto.pedir()
			await _esperar(0.3)
			var rojas := llegan.filter(func(g: Golpe) -> bool: return not g.desviable).size()
			if salta:
				_ver("%s: saltando la baja y con F lo demás, no entra nada" % caso[0], llegan.is_empty() and premio[0] == 1, [llegan.map(func(g: Golpe) -> float: return g.dano), desviados.size(), premio])
			else:
				_ver("%s: solo con F, la baja entra" % caso[0], rojas == 1, [llegan.size(), desviados.size()])


func _probar_gancho() -> void:
	for dash: bool in [false, true]:
		await _armar(2)
		mantis.ataca = false
		await _poner(5.0)
		mantis._empezar_ataque("gancho")
		var hizo := false
		var premio := [0]
		arana.esquivo_rojo.connect(func(_j: Node) -> void: premio[0] += 1)
		while mantis.estado == "ataque":
			await physics_frame
			_desviar()
			if dash and not hizo and mantis.combate.t > 1.33 - 0.15 * Mantis.RAPIDEZ:
				hizo = true
				arana.salto.pedir(Vector3.RIGHT)
		var rojas := llegan.filter(func(g: Golpe) -> bool: return not g.desviable).size()
		if dash:
			_ver("gancho: dash al costado y F para lo demás, no entra nada", llegan.is_empty() and premio[0] == 1, [llegan.map(func(g: Golpe) -> float: return g.dano), desviados.size(), premio])
		else:
			_ver("gancho: solo con F, la levanta", rojas == 1, [llegan.size(), desviados.size()])


func _probar_robo() -> void:
	await _armar(2)
	arana.vida.inmortal = true
	await _poner(4.0)
	var robos := 0
	var sigue := 0
	var antes := ""
	var ataques := 0
	for i in 120 * 60:
		await physics_frame
		var ahora := mantis.combate.nombre if mantis.estado == "ataque" else mantis.estado
		if ahora != antes:
			robos += int(ahora == "guardia_2")
			sigue += int(antes == "guardia_2" and Mantis.ATAQUES[1].has(ahora))
			ataques += int(Mantis.ATAQUES[1].has(ahora))
		antes = ahora
	_ver("cada tanto cruza las hoces y sigue atacando ella", robos >= 3 and sigue >= robos - 1 and ataques > robos * 2, [robos, sigue, ataques])
	await _poner(3.6)
	mantis._robar_turno()
	await _esperar(0.3)
	var g := _corte()
	await physics_frame
	await physics_frame
	_ver("pegarle ahí es darle a las hoces, y contesta", g.resultado == Golpe.Resultado.DESVIADO and mantis.combate.nombre == "contesta_2", mantis.combate.nombre)


func _probar_clavada() -> void:
	for al_borde: bool in [false, true]:
		await _armar(2)
		await _poner(9.0)
		mantis.postura.gastada = 2.0 if al_borde else 0.0
		mantis._empezar_ataque("clavada")
		var brota := 1.25 / Mantis.RAPIDEZ + EfectoHoz.AVISA
		var t := 0.0
		var hizo := false
		for i in 120 * 3:
			await physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
			if not hizo and t > brota - 0.17:
				hizo = true
				arana.salto.pedir(Vector3.RIGHT)
			if mantis.estado == "rota":
				break
		_ver("clavada %s: dejar la marca a último momento le entierra las hoces" % ("al borde" if al_borde else "entera"), mantis.estado == "rota" and mantis._enterrada and mantis.se_remata() == al_borde and llegan.is_empty(), [mantis.estado, mantis._enterrada, mantis.se_remata(), llegan.size()])
		await _esperar(0.4)
		var punta := minf(mantis.modelo.hoja("L")[1].y, mantis.modelo.hoja("R")[1].y)
		_ver("  las puntas están en el piso", punta < 0.5, punta)
		var g := _corte()
		_ver("  y los cortes le entran", g.resultado == Golpe.Resultado.RECIBIDO)
		await _esperar(3.2)
		_ver("  después las arranca y sigue", mantis.estado != "rota" and not mantis._enterrada, mantis.estado)


func _probar_cruce() -> void:
	await _armar(2)
	arana.vida.inmortal = true
	await _poner(3.5)
	mantis._pasar("descanso", 2.0)
	mantis.vida.recibir(Golpe.new(999.0, 1.0, arana))
	await physics_frame
	await physics_frame
	_ver("con el último golpe no cae: queda en un hilo de vida", mantis.vida.actual == 1.0 and mantis._cruce != null, mantis.vida.actual)
	var tajos := 0
	var antes := ""
	var esperas := []
	var quieta := 0.0
	var entraron := 0
	for i in 120 * 25:
		await physics_frame
		var ahora := mantis.combate.nombre if mantis.estado == "ataque" else ""
		if ahora == "cruce" and mantis.combate.espera > 0.0 and mantis.combate.t >= 0.9:
			quieta += 1.0 / Engine.physics_ticks_per_second
			if i % 60 == 0:
				entraron += int(_corte().resultado == Golpe.Resultado.RECIBIDO)
		if ahora == "" and antes == "cruce":
			tajos += 1
			esperas.append(snappedf(quieta, 0.1))
			quieta = 0.0
		antes = ahora
	_ver("repite el tajo y cada vez espera distinto", tajos >= 4 and esperas[0] != esperas[1] and esperas[1] != esperas[2], [tajos, esperas])
	_ver("cada tajo pega fuerte", llegan.size() >= tajos - 1 and llegan.all(func(g: Golpe) -> bool: return g.dano == AtaquesMantis.cuanto_saca(40.0, 2)), llegan.size())
	_ver("los cortes de mientras rebotan", entraron == 0 and mantis.vida.actual == 1.0)
	mantis.vida.recibir(Golpe.new(60.0, 2.6, arana))
	mantis.vida.recibir(Golpe.new(60.0))
	_ver("ni un cargado ni otra cosa la mata", mantis.vida.actual == 1.0)
	# trepada no la puede alcanzar: espera a que baje
	var antes_tajos := llegan.size()
	for i in 120 * 6:
		arana.colocar(Vector3(0, 6, 0))
		await physics_frame
	_ver("si está arriba de algo, espera a que baje", llegan.size() <= antes_tajos + 1)
	arana.colocar(Vector3(0, 0, 0))
	desviados.clear()
	for i in 120 * 12:
		await physics_frame
		_desviar()
		if mantis.vida.actual <= 0.0:
			break
	_ver("desviar el tajo termina la pelea", mantis.vida.actual <= 0.0 and desviados.size() == 1, desviados.size())
	await _esperar(2.0)
	_ver("vencida, la luz vuelve", not is_instance_valid(mantis._cruce))


## Una araña que solo sabe desviar no gana, en ninguna de las dos fases.
func _probar_solo_f() -> void:
	for fase: int in [1, 2]:
		await _armar(fase)
		arana.vida.inmortal = true
		await _poner(4.0)
		var tenia := mantis.vida.actual
		var rota := 0
		for i in 120 * 60:
			await physics_frame
			_desviar()
			rota += int(mantis.estado == "rota")
		_ver("fase %d: solo con F no pierde ni la postura ni vida" % fase, rota == 0 and mantis.vida.actual == tenia, [rota, desviados.size(), llegan.size()])
