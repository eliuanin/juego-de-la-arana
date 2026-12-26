extends SceneTree
## La defensa: frenar a destiempo gasta estamina, y a cada golpe rojo se le contesta de una manera que abre al jefe.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_defensa.gd -- [guardia|tenaza|enterrada|tijera|clavada|salto]
## Sin parte, las corre todas. Son independientes: se pueden correr a la vez.

var fallas := 0
var arana: Arana
var jefe: Node3D
var escena: Node3D
var premios := 0
var golpes := 0


func _initialize() -> void:
	_probar()


func _ver(texto: String, bien: bool, valor: Variant = "") -> void:
	print(("bien: " if bien else "FALLA: ") + texto + ("" if bien else " (dio %s)" % [valor]))
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


func _abrir(cual: String) -> void:
	escena = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(escena)
	await physics_frame
	arana = escena.get_node("Arana")
	arana.controlada = false
	arana.esquivo_rojo.connect(func(_j: Node) -> void: premios += 1)
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)
	jefe = escena.get_node(cual.capitalize())
	jefe.ataca = false
	await _esperar(9.0)
	arana.vida.inmortal = true


func _acomodar(lejos: float) -> void:
	arana.colocar(jefe.global_position + jefe.global_basis.z * lejos)
	arana.rotation.y = jefe.rotation.y + PI
	jefe.postura.reponer()
	premios = 0
	golpes = 0


func _hacia() -> Vector3:
	return ((jefe.global_position - arana.global_position) * Vector3(1, 0, 1)).normalized()


## Compara lo que pasó con lo esperado: si la premiaron, si el jefe quedó abierto y si no la tocaron.
func _acerto(texto: String, si: bool) -> void:
	var gastada: float = jefe.postura.gastada
	if si:
		_ver(texto + ": premia una vez, sin que la toque, y gasta postura", premios == 1 and golpes == 0 and gastada == 1.0, [premios, golpes, gastada])
	else:
		_ver(texto + ": no premia", premios == 0 and gastada == 0.0, [premios, golpes, gastada])


func _guardia() -> void:
	await _abrir("escorpion")
	_acomodar(8.0)
	arana.desvio.pedir()
	await _esperar(0.05)
	arana.estamina.actual = 50.0
	arana.vida.recibir(Golpe.new(20.0, 1.0, jefe))
	_ver("el desvío justo no gasta: devuelve", arana.estamina.actual == 50.0 + EstaminaArana.DESVIO, arana.estamina.actual)
	await _esperar(1.5)
	arana.desvio.pedir()
	await _esperar(0.3)
	arana.estamina.llenar()
	var antes := arana.estamina.actual
	var golpe := Golpe.new(20.0, 1.0, jefe)
	arana.vida.recibir(golpe)
	_ver("frenar tarde gasta según el daño", golpe.resultado == Golpe.Resultado.GUARDIA and antes - arana.estamina.actual == 20.0 * EstaminaArana.GUARDIA_POR_DANO, antes - arana.estamina.actual)
	await _esperar(1.5)
	arana.desvio.pedir()
	await _esperar(0.3)
	arana.estamina.actual = 10.0
	golpe = Golpe.new(20.0, 1.0, jefe)
	arana.vida.recibir(golpe)
	_ver("sin estamina le rompen la guardia: entra entero y la aturde", golpe.resultado == Golpe.Resultado.RECIBIDO and golpe.dano == 20.0 and arana.aturdida() and arana.estamina.actual == 0.0, [golpe.resultado, golpe.dano, arana.estamina.actual])

	await _esperar(1.5)
	arana.estamina.llenar()
	arana.desvio.pedir()
	await _esperar(0.35)
	_ver("un toque solo no gasta", arana.estamina.actual == EstaminaArana.MAXIMO, arana.estamina.actual)
	for i in 6:
		arana.desvio.pedir()
		await _esperar(0.35)
	_ver("apretar sin parar sí", arana.estamina.actual == EstaminaArana.MAXIMO - 6 * EstaminaArana.DESVIO_SIN_PARAR, arana.estamina.actual)


## Lanza el ataque y tira el dash (o salta) justo antes de que pegue.
func _tenaza() -> void:
	await _abrir("escorpion")
	for caso: Array in [["la tenaza, con un dash para adelante", 1.0, true], ["la tenaza, con un dash para atrás", -1.0, false], ["la tenaza, quieta", 0.0, false]]:
		_acomodar(6.0)
		await _esperar(0.3)
		jefe.atacar("tenaza")
		while jefe.ataque == "tenaza" and jefe.cuadro < 17.5:
			await physics_frame
		if caso[1] != 0.0:
			arana.salto.pedir(_hacia() * caso[1])
		await _esperar(0.45)
		_acerto(caso[0], caso[2])
		if caso[2]:
			_ver("  queda abierto, sin remate", jefe.estado == jefe.Estado.DESVIADO and not jefe.se_remata(), jefe.estado)
			await _esperar(Respuesta.ABRE)
			_ver("  y después sigue", jefe.estado != jefe.Estado.DESVIADO, jefe.estado)
		else:
			await _esperar(3.0)
	_acomodar(6.0)
	await _esperar(0.3)
	jefe.postura.gastada = jefe.vida.postura() - 1.0
	jefe.fase = 2  # ahí la tenaza es la llave: la única que se la termina de romper
	jefe.atacar("tenaza")
	while jefe.ataque == "tenaza" and jefe.cuadro < 17.5:
		await physics_frame
	arana.salto.pedir(_hacia())
	await _esperar(0.45)
	_ver("si era lo último que le quedaba, pierde la postura entera y hay remate", jefe.se_remata())
	jefe.fase = 1


func _enterrada() -> void:
	await _abrir("escorpion")
	for caso: Array in [["la cola enterrada, saliendo a último momento", 0.18, true], ["la cola enterrada, saliendo mucho antes", 0.62, false]]:
		_acomodar(12.0)
		await _esperar(0.3)
		jefe._empezar_enterrar()
		await _esperar(jefe.ENTERRAR_BAJA + jefe.ENTERRAR_AVISO - caso[1])
		arana.salto.pedir(Vector3.RIGHT)
		await _esperar(caso[1] + 0.1)
		_acerto(caso[0], caso[2])
		await _esperar(3.5)


func _tijera() -> void:
	await _abrir("mantis")
	jefe.se_mueve = false
	jefe.combate.fintas = [0.0, 0.0]
	jefe.combate.finales = [0.0, 0.0]
	for caso: Array in [["la tijera, saltando", true], ["la tijera, quieta", false]]:
		_acomodar(3.0)
		await _esperar(0.3)
		jefe._empezar_ataque("tijera")
		arana.vida.defensa = func(_g: Golpe) -> int: return Golpe.Resultado.IGNORADO  # los dos primeros no importan
		while jefe.estado == "ataque" and jefe.combate.t < 1.72:
			await physics_frame
		arana.vida.defensa = arana._defender
		golpes = 0
		jefe.postura.reponer()
		if caso[1]:
			arana.salto.pedir()
		await _esperar(0.4)
		_acerto(caso[0], caso[1])
		await _esperar(2.5)


func _clavada() -> void:
	await _abrir("mantis")
	jefe.fase = 2
	jefe.vida.actual = 200.0
	jefe.modelo.en_fase2()
	jefe.agrandar_choques()
	jefe.se_mueve = false
	for caso: Array in [["las hoces del piso, saliendo a último momento", 0.16, true], ["las hoces del piso, saliendo mucho antes", 0.55, false]]:
		_acomodar(9.0)
		await _esperar(0.3)
		var hoz := EfectoHoz.del_piso(jefe.get_parent(), arana.global_position)
		var golpe := Golpe.new(26.0, 1.2, jefe)
		golpe.desviable = false
		golpe.de_lejos = true
		hoz.lleva(golpe, arana)
		await _esperar(EfectoHoz.AVISA - caso[1])
		arana.salto.pedir(Vector3.RIGHT)
		await _esperar(caso[1] + 0.1)
		_acerto(caso[0], caso[2])
		await _esperar(2.5)


func _salto() -> void:
	await _abrir("sapo")
	for caso: Array in [["el salto del sapo, saliendo a último momento", 0.12, true], ["el salto del sapo, saliendo mucho antes", 0.6, false]]:
		jefe.global_position = Vector3(0, 0, 8)
		await _esperar(0.05)
		_acomodar(16.0)
		await _esperar(0.3)
		jefe.atacar("salto")
		while not jefe._volando:
			await physics_frame
		await _esperar(0.3)
		var cae: Vector3 = jefe._cae_en
		arana.colocar(Vector3(cae.x + 5.2, 0, cae.z))
		var dura: float = jefe._dura
		await _esperar(dura - 0.3 - caso[1])
		arana.salto.pedir(Vector3.RIGHT)
		await _esperar(caso[1] + 0.1)
		_acerto(caso[0], caso[2])
		if caso[2]:
			_ver("  no larga la onda", escena.get_children().filter(func(n: Node) -> bool: return n is OndaRedonda).is_empty())
			_ver("  queda descubierto", jefe.ataque == "descubierto" and not jefe.se_remata(), jefe.ataque)
		await _esperar(3.5)


func _probar() -> void:
	var partes := OS.get_cmdline_user_args()
	for parte: String in ["guardia", "tenaza", "enterrada", "tijera", "clavada", "salto"]:
		if partes.is_empty() or parte in partes:
			print("== " + parte)
			await call("_" + parte)
			escena.free()
			await process_frame
	print("TODO BIEN" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
