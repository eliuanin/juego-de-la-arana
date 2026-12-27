extends SceneTree
## Los cargados especiales le cortan el ataque a los cuatro jefes: con cada ataque, que lo suelte, que no pegue mientras está
## cortado y que después siga peleando. Y con los cuatro especiales de verdad, cargados y soltados.
## godot --headless --path juego --fixed-fps 60 --script res://pruebas/probar_cortar_ataque.gd -- [escorpion|sapo|mantis|gekko|especiales]

const E := preload("res://jefes/escorpion/escorpion.gd").Estado
const ESPECIALES := {"aguijón": "llevar_sombrero", "coletazo": "llevar_tambor", "ráfaga": "llevar_garras", "farolazo": "llevar_farol"}

var TICS := Engine.physics_ticks_per_second
var fallas := 0
var e: Node3D
var arana: Arana
var jefe: Node3D
var cortes := 0
var danos := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, "" if bien else dato])
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in int(s * TICS):
		await physics_frame


func _armar(cual: String, donde := Vector3(0, 0, 5)) -> void:
	if e:
		e.free()
	Engine.time_scale = 1.0
	await physics_frame
	e = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(e)
	await physics_frame
	arana = e.get_node("Arana")
	jefe = e.get_node(cual.capitalize())
	arana.controlada = false
	arana.vida.maxima = 100000.0
	arana.vida.actual = 100000.0
	jefe.ataca = false
	if "se_mueve" in jefe:
		jefe.se_mueve = false
	jefe.azar.seed = 5
	await _esperar(0.3)
	jefe.global_position = Vector3(0, jefe.global_position.y, 0)
	jefe.rotation = Vector3.ZERO
	arana.colocar(jefe.global_position * Vector3(1, 0, 1) + donde)
	danos = 0
	arana.vida.golpeada.connect(func(g: Golpe) -> void: danos += int(g.autor == jefe and not g.de_lejos))


func _especial(dano := 1.0) -> Golpe:
	var g := Golpe.new(dano, 2.6, arana)
	g.corta = true
	g.de_lejos = true
	return g


func _probar() -> void:
	var partes := OS.get_cmdline_user_args()
	for p: String in ["escorpion", "sapo", "mantis", "gekko", "especiales"]:
		if partes.is_empty() or p in partes:
			await call("_" + p)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Le entra justo antes de pegar: un golpe común no lo frena, el especial sí, y al rato ya no está cortado.
func _cortado(que: String, atacando: Callable, abierto: Callable) -> void:
	jefe.vida.recibir(Golpe.new(1.0, 2.6, arana))
	await physics_frame
	await physics_frame
	var sigue: bool = atacando.call()
	danos = 0
	jefe.vida.recibir(_especial())
	await physics_frame
	await physics_frame
	var solto: bool = abierto.call() and not atacando.call()
	await _esperar(Golpe.CORTA_DURA - 0.2)
	_ver(que, sigue and solto and danos == 0, {"el común no lo cortó": sigue, "lo soltó": solto, "daños": danos})
	await _esperar(1.2)
	_ver("   y se repone", not abierto.call(), jefe.get("estado"))


func _escorpion() -> void:
	var atacando := func() -> bool: return jefe.estado in [E.ATACANDO, E.ENTERRANDO, E.ESCUPIENDO, E.LATIGANDO, E.EMPUJANDO]
	var abierto := func() -> bool: return jefe.estado == E.GOLPEADO
	for cual: String in ["pinzazo", "aguijonazo", "tenaza", "coletazo", "barrida", "vuelta"]:
		await _armar("escorpion")
		jefe.atacar(cual)
		await _esperar(0.25)
		await _cortado("escorpión, " + cual, atacando, abierto)
	for cual: String in ["_empezar_empujon", "_empezar_embestida", "_empezar_escupir", "_empezar_enterrar"]:
		await _armar("escorpion")
		jefe.call(cual)
		await _esperar(0.25)
		await _cortado("escorpión, " + cual, atacando, abierto)
		_ver("   sin cola enterrada", jefe.modelo.enterrada == 0.0)
	await _armar("escorpion")
	jefe._fase_dos()
	jefe._fase_tres()
	await _esperar(3.0)
	jefe._empezar_latigo()
	await _esperar(0.3)
	await _cortado("escorpión, látigos", atacando, abierto)


func _sapo() -> void:
	var atacando := func() -> bool: return jefe.ataque not in ["", "descubierto"]
	var abierto := func() -> bool: return jefe.ataque == "descubierto"
	for cual: String in ["golpe_tambor", "golpe_doble", "grave", "redoble", "manotazo", "lengua", "inflar", "salto"]:
		await _armar("sapo", Vector3(0, 0, 9))
		await _esperar(1.0)
		jefe.atacar(cual)
		await _esperar(0.2)
		await _cortado("sapo, " + cual, atacando, abierto)
	await _armar("sapo", Vector3(0, 0, 9))
	await _esperar(1.0)
	jefe.atacar("salto")
	while not jefe._volando:
		await physics_frame
	await _esperar(0.2)
	jefe.vida.recibir(_especial())
	while jefe._volando:
		await physics_frame
	await _esperar(0.3)
	var olas := e.get_children().filter(func(n: Node) -> bool: return n is OndaRedonda).size()
	_ver("sapo en el aire: cae sin aplastar ni ola, y mareado", danos == 0 and olas == 0 and abierto.call() and jefe.global_position.y < 0.6, [danos, olas, jefe.ataque, jefe.global_position.y])
	jefe.ataque = ""
	jefe.atacar("salto")
	await _esperar(2.5)
	_ver("el salto que sigue pega como siempre", danos > 0, danos)


func _mantis() -> void:
	var atacando := func() -> bool: return jefe.estado == "ataque"
	var abierto := func() -> bool: return jefe.estado == "rota"
	for fase in 2:
		for cual: String in Mantis.ATAQUES[fase]:
			await _armar("mantis", Vector3(0, 0, 3))
			if fase == 1:
				jefe.fase = 2
				jefe.vida.actual = jefe.vida.maxima * 0.4
			jefe._pasar("ronda", 9.0)
			jefe._empezar_ataque(cual)
			await _esperar(0.2)
			await _cortado("mantis %d, %s" % [fase + 1, cual], atacando, abierto)


func _gekko() -> void:
	var atacando := func() -> bool: return jefe.estado == "ataque"
	var abierto := func() -> bool: return jefe.estado in ["abierto", "tirado"]
	for cual: String in AtaquesGekko.PISO.keys():
		await _armar("gekko")
		jefe._poner(Vector3.ZERO, Vector3.UP, Vector3.BACK)
		jefe._pasar("ronda", 9.0)
		jefe.atacar(cual)
		await _esperar(0.2)
		await _cortado("gekko, " + cual, atacando, abierto)
	for cual: String in ["pendulo", "pesca", "chasquidos", "salto"]:
		await _armar("gekko")
		var techo := cual in ["pendulo", "pesca"]
		jefe._poner(jefe.sobre(Vector3(0, 7, -4 if techo else -30), Vector3.DOWN if techo else Vector3.BACK), Vector3.DOWN if techo else Vector3.BACK, Vector3.BACK if techo else Vector3.DOWN)
		jefe._pasar("ronda", 9.0)
		jefe.atacar(cual)
		await _esperar(0.3)
		jefe.vida.recibir(Golpe.new(1.0, 2.6, arana))
		await _esperar(0.05)
		var sigue: bool = atacando.call()
		jefe.vida.recibir(_especial())
		await _esperar(0.05)
		var solto: bool = abierto.call()
		await _esperar(1.0)
		_ver("gekko trepado, %s: se cae" % cual, sigue and solto and jefe.global_position.y < 0.5 and danos == 0, [sigue, solto, jefe.estado, jefe.global_position.y, danos])

	for cual: String in Gekko.FASE2:  # sin la cola, a oscuras
		await _armar("gekko")
		jefe._poner(jefe.sobre(Vector3(0, 7, -4), Vector3.DOWN), Vector3.DOWN, Vector3.BACK)
		jefe.estado = "techo"
		jefe.vida.recibir(Golpe.new(5000.0, 1.0, arana))
		while jefe.fase == 1:
			await physics_frame
		await _esperar(0.3)
		var techo := cual == "caida"
		jefe._poner(jefe.sobre(Vector3(0, 7, -4 if techo else -30), Vector3.DOWN if techo else Vector3.BACK), Vector3.DOWN if techo else Vector3.BACK, Vector3.BACK if techo else Vector3.DOWN)
		jefe._pasar("ronda", 9.0)
		danos = 0
		jefe.atacar(cual)
		await _esperar(0.3)
		var sigue: bool = atacando.call()
		jefe.vida.recibir(_especial())
		await _esperar(0.05)
		var solto: bool = abierto.call()
		await _esperar(1.0)
		_ver("gekko a oscuras, %s: se cae" % cual, sigue and solto and jefe.global_position.y < 0.5 and danos == 0, [sigue, solto, jefe.estado, jefe.global_position.y, danos])


## Cada especial de verdad, contra cada jefe en medio de un ataque.
func _especiales() -> void:
	for cual: String in ["escorpion", "sapo", "mantis", "gekko"]:
		for especial: String in ESPECIALES:
			await _armar(cual, Vector3(0, 0, {"escorpion": 6.5, "sapo": 7.5, "mantis": 3.0, "gekko": 4.5}[cual]))
			await _esperar(1.0)
			if cual == "gekko":
				jefe._poner(Vector3.ZERO, Vector3.UP, Vector3.BACK)
			if "estado" in jefe and cual != "escorpion":
				jefe._pasar("ronda", 99.0)
			arana.call(ESPECIALES[especial], true)
			arana.fijado = jefe
			var k := arana.katana
			k.atacar()
			k.apretado = true
			await _esperar(2.4)
			var vio := {"corto": false, "n": 0}
			jefe.vida.golpeada.connect(func(g: Golpe) -> void:
				vio.n += int(g.corta))
			k.apretado = false
			# lo pone a atacar justo antes de que le llegue
			match cual:
				"escorpion": jefe.atacar("aguijonazo")
				"sapo": jefe.atacar("golpe_doble")
				"mantis": jefe._empezar_ataque(Mantis.ATAQUES[0].keys()[0])
				"gekko": jefe.atacar(AtaquesGekko.PISO.keys()[0])
			for i in int(1.5 * TICS):
				await physics_frame
				var libre: bool = jefe.ataque == "descubierto" if cual == "sapo" else (jefe.estado == E.GOLPEADO if cual == "escorpion" else jefe.estado in ["rota", "abierto"])
				vio.corto = vio.corto or libre
			_ver("%s contra %s" % [especial, cual], vio.corto and vio.n > 0, vio)
