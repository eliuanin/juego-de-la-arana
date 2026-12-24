extends SceneTree
## Los patrones del escorpión: siempre los mismos golpes en el mismo orden, se desvían enteros, y solo
## el último lo deja descubierto.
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
	var atras: bool = Ataques.PATRONES[fase - 1][nombre].pasos[0] == "coletazo"
	arana.direccion = Vector2.ZERO
	arana.colocar(Vector3(0, 0, -lejos if atras else lejos))
	arana.rotation.y = 0.0 if atras else PI
	await _pasar(150)
	arana.colocar(Vector3(0, 0, -lejos if atras else lejos))
	# si venía girando de un corte, quedaría de costado: la guardia solo cubre el frente
	arana.rotation.y = 0.0 if atras else PI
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

	for fase in [1, 2, 3]:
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
	for i in 90:
		if hechos.is_empty(): await _pasar(1)
	_comprobar(hechos == Array(["coletazo"], TYPE_STRING, "", null), "si se le pone atrás, responde con la cola")
	while esc.ataque: await _pasar(1)
	esc.ataca = false

	await _suelto()
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Una araña que se queda en el lugar y desvía cada golpe a tiempo.
func _un_patron(fase: int, nombre: String) -> void:
	var pasos: Array = Ataques.PATRONES[fase - 1][nombre].pasos
	await _armar(fase, nombre)
	esc.ataca = true
	esc.hacer_patron(nombre)
	var pedido := -1
	var cuando: Array[float] = []
	var freno_antes := false
	var t := 0
	while esc.estado == esc.Estado.ATACANDO and t < 1200:
		var a: Dictionary = Ataques.LISTA[esc.ataque]
		if hechos.size() - 1 != pedido and esc.cuadro >= a.pega.x - ANTES * Ataques.CUADROS:
			pedido = hechos.size() - 1
			arana.desvio.pedir()
		var n := desvios
		await _pasar(1)
		t += 1
		if desvios > n:
			cuando.append(snappedf(t / 120.0, 0.01))
			freno_antes = freno_antes or (esc.estado == esc.Estado.DESVIADO and desvios < pasos.size())
	_comprobar(hechos == Array(pasos, TYPE_STRING, "", null), "fase %d, %s: hace %s" % [fase, nombre, hechos])
	var ultimo: Dictionary = Ataques.LISTA[pasos.back()]
	var desviables := pasos.filter(func(p: String) -> bool: return Ataques.LISTA[p].desviable).size()
	_comprobar(desvios == desviables and golpes == pasos.size() - desviables, "  desvía %d de %d, a los %s s" % [desvios, desviables, cuando])
	if desvios != desviables:
		print("  dato: golpes %d, araña en %s mirando a %.2f, jefe a %.2f, pedido %d" % [golpes, arana.global_position, arana.rotation.y, esc.rotation.y, pedido])
	_comprobar(not freno_antes, "  los golpes del medio no lo frenan")
	if ultimo.desviable:
		_comprobar(esc.estado == esc.Estado.DESVIADO, "  el último lo deja descubierto")
		var pasados := 0
		while esc.estado == esc.Estado.DESVIADO:
			# la cola llega más lejos que la katana: hay que arrimarse
			var d := esc.global_position - arana.global_position
			arana.direccion = Vector2(d.x, d.z).normalized() if pasados < 60 else Vector2.ZERO
			if pasados >= 40: arana.katana.atacar()
			await _pasar(1)
			pasados += 1
		arana.direccion = Vector2.ZERO
		_comprobar(cortes >= (1 if pasos.back() == "coletazo" else 2), "  y entran %d cortes en %.2f s" % [cortes, pasados / 120.0])
	esc.ataca = false


## Suelto un rato en cada fase: todo lo que hace es un patrón, entero o cortado.
func _suelto() -> void:
	for fase in [1, 2, 3]:
		await _armar(fase, Ataques.PATRONES[fase - 1].keys()[0])
		var vistos := {}
		var actual := [[]]
		var mal := [0]
		var empezo := func(n: String) -> void:
			vistos[n] = vistos.get(n, 0) + 1
			actual[0] = Ataques.PATRONES[fase - 1][n].pasos.duplicate()
		var pego := func(n: String) -> void:
			mal[0] += int(actual[0].is_empty() or actual[0].pop_front() != n)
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
