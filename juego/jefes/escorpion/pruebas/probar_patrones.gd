extends SceneTree
## Los patrones del escorpión: siempre los mismos golpes en el mismo orden, y se desvían enteros
## sin que eso lo frene.
## Y la postura: los desvíos lo dejan al borde (los golpes chicos cuentan medio), y la llave lo descubre (probar_llaves.gd).
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_patrones.gd

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")
## Cuánto antes de que pegue aprieta F la araña de la prueba, en segundos.
const ANTES := 0.08

var arana: Arana
var esc: CharacterBody3D
var fallas := 0
var golpes := 0
var desvios := 0
var cortes := 0
var hechos: Array[String] = []


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _armar(fase: int, nombre: String) -> void:
	esc.objetivo = null
	esc.fase = fase
	esc.colocar(Vector3.ZERO, 0.0)
	esc.get_node("ChoquePinzas").disabled = false
	var lejos: float = Ataques.ARANA + 3.4 * Ataques.TAMANO
	if Ataques.PATRONES[fase - 1][nombre].pasos[0] == "embestida":
		lejos = 16.0
		esc._espera_embestida = 0.0
	var primero: String = Ataques.PATRONES[fase - 1][nombre].pasos[0]
	var atras := primero == "coletazo"
	var donde := Vector3(0, 0, -lejos if atras else lejos)
	if primero == "vuelta" or primero == "codazo_L":
		donde = Vector3(4.6, 0, 0)
	elif primero == "codazo_R":
		donde = Vector3(-4.6, 0, 0)
	var mira := atan2(-donde.x, -donde.z)
	arana.direccion = Vector2.ZERO
	arana.colocar(donde)
	arana.rotation.y = mira
	await _pasar(150)
	arana.colocar(donde)
	# si venía girando de un corte, quedaría de costado: la guardia solo cubre el frente
	arana.rotation.y = mira
	arana.vida.actual = arana.vida.maxima
	esc.vida.actual = esc.vida.maxima
	golpes = 0
	desvios = 0
	cortes = 0
	hechos.clear()
	esc.objetivo = arana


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
	esc.azar.seed = 5
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)
	arana.vida.desviado.connect(func(_g: Golpe) -> void: desvios += 1)
	esc.vida.golpeada.connect(func(_g: Golpe) -> void: cortes += 1)
	esc.ataco.connect(func(n: String) -> void: hechos.append(n))

	for fase in [1, 2]:
		for nombre: String in Ataques.PATRONES[fase - 1]:
			await _un_patron(fase, nombre)

	# si la araña se va, no sigue pegándole al aire
	await _armar(1, "uno_dos_aguijon")
	esc.ataca = true
	esc.hacer_patron("uno_dos_aguijon")
	esc.ataca = true
	await _pasar(20)
	arana.colocar(Vector3(0, 0, 17))
	while esc.ataque: await _pasar(1)
	_comprobar(hechos.size() == 1, "si la araña se aleja, corta el patrón (%s)" % [hechos])

	# la que se le pone atrás se come la cola, aunque él esté descansando
	await _armar(1, "cola")
	esc.ataca = true
	esc._pausa = Ataques.DESCANSO[0]
	for i in 300:
		if hechos.size() < 2: await _pasar(1)
	_comprobar(hechos == Array(["coletazo", "vuelta"], TYPE_STRING, "", null), "si se le pone atrás, responde con la cola y se da vuelta")
	while esc.ataque: await _pasar(1)
	esc.ataca = false

	await _esquivar_embestida()
	await _perder_postura()
	await _tenaza_con_crias()
	await _suelto(1)
	await _suelto(2)
	await _brotar_colas()
	for nombre: String in Ataques.PATRONES[2]:
		await _un_patron(3, nombre)
	await _suelto(3)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Quieta le pega y la tira; con un dash al costado cuando ya viene, pasa de largo.
func _esquivar_embestida() -> void:
	for con_dash: bool in [false, true]:
		await _armar(1, "embestida_zurda")
		esc.ataca = true
		esc.atacar("embestida")
		var listo := not con_dash
		for i in 400:
			if not listo and esc._falta_embestida() < 0.15:
				listo = true
				arana.salto.pedir(Vector3.RIGHT)
			await _pasar(1)
			if esc.estado != esc.Estado.EMPUJANDO: break
		esc.ataca = false
		_comprobar(golpes == int(not con_dash), "la embestida %s (%d)" % ["pasa de largo con un dash al costado" if con_dash else "alcanza a la que se queda quieta", golpes])


## La tercera fase de verdad, con las dos colas ya crecidas.
func _brotar_colas() -> void:
	esc._fase_tres()
	esc._crias_pendientes = 0  # una cría que muerde arruina los desvíos
	esc._espera_crias = 9999.0
	while esc.colas.crecida < 1.0: await _pasar(1)


## Una araña que se queda en el lugar y desvía cada golpe a tiempo.
func _un_patron(fase: int, nombre: String) -> void:
	var pasos: Array = Ataques.PATRONES[fase - 1][nombre].pasos
	await _armar(fase, nombre)
	esc.ataca = true
	esc.hacer_patron(nombre)
	var pedido := -1
	var dados := 0
	var cuando: Array[float] = []
	var freno := false
	var t := 0
	var latigos := Ataques.LATIGOS * pasos.count("latigos")
	var rasantes := pasos.count("latigos")  # el último de cada tanda va al ras y no se desvía
	while (esc.estado in [esc.Estado.ATACANDO, esc.Estado.LATIGANDO, esc.Estado.EMPUJANDO]) and t < 1200:
		esc._solo_f = 0
		esc._t_pinza = -1.0
		esc.modelo.pinza_derecha = maxf(esc.modelo.pinza_derecha, 1.0)
		esc.postura.reponer()  # acá se miran los golpes; perderla se prueba aparte
		if esc.estado == esc.Estado.LATIGANDO:
			# el latigazo tarda 0,16 s en bajar; se desvía cuando está por llegar
			var n_antes := desvios
			if esc._hechos > dados and esc._t_accion >= esc._cuando_pega(esc._hechos - 1) + 0.02:
				dados = esc._hechos
				arana.desvio.pedir()
			await _pasar(1)
			t += 1
			if desvios > n_antes:
				cuando.append(snappedf(t / 120.0, 0.01))
				freno = freno or esc.estado == esc.Estado.DESVIADO
			continue
		if esc.estado == esc.Estado.EMPUJANDO:
			if not esc._empujo and pedido != hechos.size() - 1 and esc._falta_embestida() < ANTES:
				pedido = hechos.size() - 1
				arana.desvio.pedir()
			var iban := desvios
			await _pasar(1)
			t += 1
			if desvios > iban:
				cuando.append(snappedf(t / 120.0, 0.01))
			continue
		var a: Dictionary = Ataques.LISTA[esc.ataque]
		if hechos.size() - 1 != pedido and esc.cuadro >= a.pega.x + (2.0 if esc.ataque == "barrida" else 0.0) - ANTES * Ataques.CUADROS:  # la cola llega más tarde
			pedido = hechos.size() - 1
			arana.desvio.pedir()
		var n := desvios
		await _pasar(1)
		t += 1
		if desvios > n:
			cuando.append(snappedf(t / 120.0, 0.01))
			freno = freno or esc.estado == esc.Estado.DESVIADO
	var con_nombre := pasos.filter(func(p: String) -> bool: return p != "latigos")
	_comprobar(hechos == Array(pasos, TYPE_STRING, "", null) and dados == latigos, "fase %d, %s: hace %s" % [fase, nombre, hechos])
	var rojos := con_nombre.filter(func(p: String) -> bool: return Ataques.LISTA.has(p) and not Ataques.LISTA[p].desviable).size()
	var desviables := con_nombre.size() - rojos + latigos - rasantes
	rojos += rasantes
	_comprobar(desvios == desviables and golpes == rojos, "  desvía %d de %d, a los %s s" % [desvios, desviables, cuando])
	if desvios != desviables:
		print("  dato: golpes %d, araña en %s mirando a %.2f, jefe a %.2f, pedido %d" % [golpes, arana.global_position, arana.rotation.y, esc.rotation.y, pedido])
	_comprobar(not freno, "  desviarlos no lo frena")
	if pasos.size() > 1 and Ataques.PATRONES[fase - 1][nombre].has("descansa") and rojos == 0:
		_comprobar(absf(esc._pausa - Ataques.PATRONES[fase - 1][nombre].descansa) < 0.05, "  y al final se cansa (%.2f s)" % esc._pausa)
	esc.ataca = false


## Dos combos enteros desviados lo dejan al borde, sin romperla: los dos primeros golpes cuentan medio, y el último uno. Si lo dejan en
## paz la recupera.
func _perder_postura() -> void:
	await _armar(1, "uno_dos_aguijon")
	esc._pausa = 99.0
	esc.ataca = true
	for nombre: String in ["uno_dos_aguijon", "uno_dos_aguijon"]:
		_comprobar(esc.estado != esc.Estado.DESVIADO, "con %d desvíos sigue entero" % desvios)
		esc.hacer_patron(nombre)
		var pedido := -1
		while esc.estado == esc.Estado.ATACANDO:
			if esc._paso != pedido and esc.cuadro >= Ataques.LISTA[esc.ataque].pega.x - ANTES * Ataques.CUADROS:
				pedido = esc._paso
				arana.desvio.pedir()
			await _pasar(1)
		arana.rotation.y = PI
	_comprobar(desvios == 6 and esc.al_borde() and esc.estado != esc.Estado.DESVIADO, "con %d desvíos queda al borde, pero de pie" % desvios)
	esc._perder_postura()
	esc.postura.reponer()
	var pasados := 0
	while esc.estado == esc.Estado.DESVIADO:
		var d := esc.global_position - arana.global_position
		arana.direccion = Vector2(d.x, d.z).normalized() if pasados < 60 else Vector2.ZERO
		if pasados >= 40: arana.katana.atacar()
		await _pasar(1)
		pasados += 1
	arana.direccion = Vector2.ZERO
	_comprobar(cortes >= 4 and esc.postura.gastada == 0, "  descubierto %.2f s, entran %d cortes" % [pasados / 120.0, cortes])
	esc.ataca = false
	esc.objetivo = null
	esc.postura.gastada = 1
	esc.postura._t = 0.0
	await _pasar(int(Postura.VUELVE * 120.0) - 60)
	var antes: int = esc.postura.gastada
	await _pasar(120)
	_comprobar(antes == 1 and esc.postura.gastada == 0, "recupera un desvío a los %.0f s" % Postura.VUELVE)
	var maxima: float = esc.vida.maxima
	esc.vida.maxima = maxima * 2.0
	_comprobar(esc.vida.postura() == 8, "con el doble de vida máxima aguantaría %d desvíos" % esc.vida.postura())
	esc.vida.maxima = maxima
	var veneno := Golpe.new(12.0, 1.0, esc)
	veneno.de_lejos = true
	esc.estado = esc.Estado.LATIGANDO
	esc.al_ser_desviado(veneno)
	_comprobar(esc.postura.gastada == 0, "desviar el veneno no le gasta la postura")
	for i in roundi(esc.vida.postura() / Ataques.POSTURA_CHICO):
		esc.al_ser_desviado(Golpe.new(16.0, 1.0, esc))
	_comprobar(esc.al_borde(), "los látigos también le gastan la postura")


## La roja no se frena con nada: ni con F, ni con una cría en el medio, ni porque una cría la acabe de morder.
func _tenaza_con_crias() -> void:
	const Cria := preload("res://jefes/escorpion/cria_escorpion.gd")
	for caso: String in ["una cría en el medio", "una cría que la acaba de morder"]:
		await _armar(1, "tenaza")
		var cria := Cria.new()
		esc.get_parent().add_child(cria)
		cria.global_position = arana.global_position.lerp(esc.global_position, 0.25)
		var danos: Array[float] = []
		var anotar := func(g: Golpe) -> void: danos.append(g.dano)
		arana.vida.golpeada.connect(anotar)
		esc.ataca = true
		esc.hacer_patron("tenaza")
		var pega: Vector2 = Ataques.LISTA.tenaza.pega
		var mordio := caso == "una cría en el medio"
		var pidio := false
		while esc.estado == esc.Estado.ATACANDO:
			if not mordio and esc.cuadro >= pega.x - 6:
				mordio = true
				arana.vida.recibir(Golpe.new(7.0, 0.1, cria))
			if not pidio and esc.cuadro >= pega.x - 2:
				pidio = true
				arana.desvio.pedir()
			await _pasar(1)
		esc.ataca = false
		arana.vida.golpeada.disconnect(anotar)
		_comprobar(danos.count(Ataques.LISTA.tenaza.dano) == 1 and not cria.muerta(), "la tenaza entra igual con %s, y a la cría no la toca (%s)" % [caso, danos])
		cria.queue_free()


## Suelto un rato en cada fase: todo lo que hace es un patrón, entero o cortado.
func _suelto(fase: int) -> void:
	await _armar(fase, Ataques.PATRONES[fase - 1].keys()[0])
	var vistos := {}
	var actual := [[]]
	var mal := [0]
	var empezo := func(n: String) -> void:
		vistos[n] = vistos.get(n, 0) + 1
		actual[0] = Ataques.PATRONES[fase - 1][n].pasos.duplicate()
	var pego := func(n: String) -> void:
		var tocaba: String = "" if actual[0].is_empty() else actual[0].pop_front()
		if n in ["codazo_L", "codazo_R", "vuelta"] and tocaba != n:  # se le fue al costado: el combo se dobla y termina ahí
			actual[0] = []
			return
		if n == "tenaza" and tocaba != "" and fase == 1:  # solo le contestaban con F
			return
		mal[0] += int(tocaba != n and not (tocaba == "barrida" and n == "aguijonazo"))  # sin lugar para la cola cierra con el aguijón
	esc.empezo_patron.connect(empezo)
	esc.ataco.connect(pego)
	esc.ataca = true
	for i in 120 * 60:
		if i % 120 == 0:
			arana.direccion = Vector2.from_angle(i / 120 * 1.3) * 0.6
		await _pasar(1)
	esc.ataca = false
	esc.empezo_patron.disconnect(empezo)
	esc.ataco.disconnect(pego)
	_comprobar(mal[0] == 0 and vistos.size() >= 2, "fase %d, un minuto suelto: %s, y ningún golpe fuera de un patrón" % [fase, vistos])
