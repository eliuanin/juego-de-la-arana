extends SceneTree
## Las frases del sapo: que los golpes caigan parejos sobre el pulso, que avise siempre igual, que todo se pueda desviar, y que
## solo la llave bien contestada le rompa la postura.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/sapo/pruebas/probar_frases_sapo.gd
## Con "-- pulso", "-- contestar", "-- llaves", "-- avisos", "-- bobo" o "-- solo_f" corre solo esa parte.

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
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _probar() -> void:
	var partes := OS.get_cmdline_user_args()
	for parte: String in ["pulso", "contestar", "llaves", "avisos", "solo_f", "bobo"]:
		if partes.is_empty() or parte in partes:
			print("-- ", parte)
			var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
			root.add_child(e)
			await _esperar(0.3)
			arana = e.get_node("Arana")
			sapo = e.get_node("Sapo")
			arana.controlada = false
			arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)
			arana.vida.desviado.connect(func(_g: Golpe) -> void: desvios += 1)
			sapo.ataca = false
			await call("_parte_" + parte)
			e.free()
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _enojar() -> void:
	sapo.vida.actual = sapo.vida.maxima * Sapo.FURIA_DESDE + 1.0
	sapo.vida.recibir(Golpe.new(5.0, 1.0, null))
	await _esperar(3.0)


## La deja quieta a esa distancia, con el sapo mirándola y sin nada a medio hacer.
func _acomodar(lejos: float) -> void:
	sapo.ataca = false
	sapo.ataque = ""
	sapo._combo.clear()
	sapo._combo_largo = false
	sapo._lengua.guardar()
	sapo._espera_inflar = INF
	sapo._espera_tragar = INF
	sapo.global_position = CENTRO
	sapo.rotation.y = PI
	arana.direccion = Vector2.ZERO
	arana.colocar(CENTRO + Vector3(0, 0, -lejos))
	arana.vida.actual = arana.vida.maxima
	arana.estamina.actual = 100.0
	await _esperar(0.9)
	for n in sapo.get_parent().get_children():
		if n is OndaRecta or n is OndaRedonda:
			n.free()
	golpes = 0
	desvios = 0


## Hace la frase con la araña clavada a esa distancia. Devuelve los pasos y cuándo pegó cada uno.
func _frase(frase: Array, lejos: float) -> Dictionary:
	await _acomodar(lejos)
	arana.vida.inmortal = true
	sapo._combo.assign(frase)
	sapo._descanso = 0.0
	sapo.ataca = true
	var d := {"pasos": [], "cuando": []}
	var ultimo := sapo._ultimo_golpe
	var antes := ""
	for i in 15 * 120:
		await physics_frame
		if sapo.ataque != antes and sapo.ataque != "":
			d.pasos.append(sapo.ataque)
		antes = sapo.ataque
		if sapo._ultimo_golpe != ultimo:
			ultimo = sapo._ultimo_golpe
			d.cuando.append(ultimo)
		if not sapo._volando and not sapo._agarrada and sapo.ataque != "lengua":
			arana.global_position = CENTRO + Vector3(0, 0, -lejos)
		if d.pasos and sapo.ataque == "" and sapo._combo.is_empty():
			break
	d.descansa = sapo._descanso
	sapo.ataca = false
	arana.vida.inmortal = false
	return d


func _parte_pulso() -> void:
	for furia: bool in [false, true]:
		if furia:
			await _enojar()
		var pulso: float = sapo.pulso()
		var lista: Dictionary = Sapo.FRASES_LLUVIA if furia else Sapo.FRASES
		for donde: String in lista:
			var lejos: float = {"cerca": 9.0, "media": 15.0, "lejos": 24.0}[donde]
			for o: Array in lista[donde]:
				var frase: Array = o[0]
				if frase[0] in ["salto", "redoble"]:
					continue
				var d := await _frase(frase, lejos)
				var peor := 0.0
				for i in range(1, d.cuando.size()):
					peor = maxf(peor, absf(d.cuando[i] - d.cuando[i - 1] - pulso))
				_ver("%s %s %s: los cuatro caen en el pulso" % ["lluvia" if furia else "ceremonia", donde, frase],
					d.pasos.size() == 4 and d.cuando.size() == 4 and peor < 0.03 and d.descansa > 1.0, [d.pasos, "%.3f" % peor])
	_ver("el pulso con lluvia es más rápido", Sapo.PULSO_LLUVIA < Sapo.PULSO)
	# al costado no hay lugar seguro
	await _acomodar(9.0)
	sapo.enojado = false
	arana.colocar(CENTRO + Vector3(9, 0, 6))
	_ver("de costado, el seco pasa a onda redonda", sapo._resolver("seco", arana) == "grave", sapo._resolver("seco", arana))


## Un ataque suelto, contestado. "como": "f", "salto" o "dash". Contesta "antes" segundos antes de que le llegue.
func _contestar(nombre: String, lejos: float, como: String, antes: float) -> void:
	await _acomodar(lejos)
	sapo.atacar(nombre)
	var listo := false
	for i in 6 * 120:
		await physics_frame
		var falta := INF
		for n in sapo.get_parent().get_children():
			if n is OndaRedonda:
				falta = minf(falta, (arana.global_position.distance_to(n.global_position) - n.radio - OndaRedonda.ANCHO / 2.0) / n.velocidad)
			elif n is OndaRecta:
				falta = minf(falta, (n.global_position.distance_to(arana.global_position) - 1.6) / OndaRecta.VELOCIDAD)
		if nombre == "lengua":
			falta = Sapo.LENGUA_AVISO / sapo._ritmo + (lejos - 4.0) / LenguaSapo.SALE - sapo._t
		elif nombre == "manotazo":
			falta = Sapo.MANOTAZO_PEGA / sapo._ritmo - sapo._t
		elif nombre == "salto" and sapo._volando:
			falta = minf(falta, sapo._dura - (sapo._t - Sapo.SALTO_AVISO / sapo._ritmo))
		if not listo and falta <= antes:
			listo = true
			match como:
				"f":
					arana.desvio.pedir()
				"salto":
					arana.salto.pedir()
				"dash":
					arana.salto.pedir(Vector3.RIGHT)
		if sapo.ataque == "descubierto" or listo and sapo.ataque == "" and falta == INF:
			break
	await _esperar(0.2)


func _parte_contestar() -> void:
	for a: Array in [["manotazo", 9.0], ["golpe_tambor", 14.0], ["golpe_doble", 22.0], ["grave", 9.0], ["grave", 16.0], ["doble", 9.0], ["doble", 16.0], ["lengua", 14.0], ["salto", 14.0]]:
		sapo.postura.reponer()
		await _contestar(a[0], a[1], "f", 0.08)
		_ver("%s a %.0f: se desvía con F" % a, desvios >= 1 and golpes == 0, [desvios, golpes])
	for a: Array in [["grave", 9.0], ["grave", 16.0], ["doble", 9.0], ["doble", 16.0]]:
		sapo.postura.reponer()
		await _contestar(a[0], a[1], "salto", 0.25)
		_ver("%s a %.0f: se salta" % a, desvios == 0 and golpes == 0, [desvios, golpes])


func _parte_llaves() -> void:
	# desviar no alcanza nunca, ni la llave
	for i in 12:
		sapo.al_ser_desviado(Golpe.new(10.0, 1.0, sapo))
	_ver("doce desvíos lo dejan al borde y nada más", sapo.al_borde() and not sapo._sin_postura and sapo.ataque == "", sapo.postura.gastada)
	await _contestar("doble", 12.0, "f", 0.08)
	_ver("la llave desviada tampoco lo tira", desvios == 1 and sapo.ataque != "descubierto", sapo.ataque)
	sapo.postura.gastada = 5.0
	await _contestar("grave", 12.0, "salto", 0.25)
	_ver("saltar una onda que no es la llave, tampoco", golpes == 0 and sapo.ataque != "descubierto", sapo.ataque)
	for borde: bool in [true, false]:
		sapo.postura.reponer()
		if borde:
			sapo.postura.gastada = 5.0
		await _contestar("doble", 12.0, "salto", 0.25)
		_ver("el doble saltado justo %s" % ["al borde: pierde la postura y se remata" if borde else "entero: se abre un rato, sin remate"],
			golpes == 0 and sapo.ataque == "descubierto" and sapo.se_remata() == borde, [sapo.ataque, sapo._t, golpes])
		await _esperar(4.0)
		_ver("  y se repone", sapo.ataque == "", sapo.ataque)
	sapo.postura.gastada = 5.0
	await _contestar("doble", 16.0, "salto", 0.62)
	_ver("saltado temprano no cuenta", sapo.ataque != "descubierto", [sapo.ataque, golpes])

	# la lengua: en la primera fase cuenta como un desvío; con la lluvia se le pega al piso
	sapo.postura.gastada = 1.0
	await _contestar("lengua", 14.0, "dash", 0.18)
	_ver("en la primera fase la lengua esquivada gasta postura", golpes == 0 and sapo.ataque != "descubierto" and sapo.postura.gastada >= 1.9, [sapo.postura.gastada, golpes])
	await _enojar()
	for borde: bool in [true, false]:
		sapo.postura.reponer()
		if borde:
			sapo.postura.gastada = 5.0
		await _contestar("lengua", 14.0, "dash", 0.18)
		var pegada: bool = sapo._lengua.paso == LenguaSapo.Paso.PEGADA and sapo._lengua.visible
		_ver("con lluvia, la lengua se pega al piso%s" % [" y se remata" if borde else ""], golpes == 0 and pegada and sapo.ataque == "descubierto" and sapo.se_remata() == borde,
			[sapo.ataque, golpes, pegada])
		var abierto := 0.2
		while sapo.ataque == "descubierto":
			await physics_frame
			abierto += 1.0 / 120.0
		_ver("  queda abierto lo que tiene que quedar y la guarda", absf(abierto - (Sapo.POSTURA_ROTA if borde else Sapo.PEGADA_ABRE)) < 0.35 and not sapo._lengua.visible, "%.2f s" % abierto)


## Desviarle la lengua con F lo deja bobo, con la lengua colgando: se le puede pegar, pero no clavarle la katana.
func _parte_bobo() -> void:
	for fase: int in [1, 2]:
		if fase == 2:
			await _enojar()
		for borde: bool in [false, true]:
			sapo.postura.gastada = 5.0 if borde else 0.0
			await _contestar("lengua", 14.0, "f", 0.08)
			var bobo: bool = sapo.ataque == "descubierto" and sapo._lengua.paso == LenguaSapo.Paso.COLGANDO and sapo._lengua.visible
			_ver("fase %d%s: desviada con F queda bobo, sin remate" % [fase, " al borde" if borde else ""], bobo and golpes == 0 and desvios == 1 and not sapo.se_remata(), [sapo.ataque, golpes, desvios])
			await _esperar(0.5)
			var punta := sapo._lengua.punta - sapo.global_position
			_ver("  la lengua le cuelga sobre el tambor", punta.y < 2.7 and sapo.to_local(sapo._lengua.punta).z > 7.5, punta)
			var tenia := sapo.vida.actual
			sapo.vida.recibir(Golpe.new(10.0, 1.0, null))
			_ver("  y se le puede pegar", sapo.vida.actual < tenia, tenia - sapo.vida.actual)
			var falta := Sapo.POSTURA_ROTA - sapo._t
			await _esperar(falta - 0.1)
			_ver("  dura lo que tiene que durar", sapo.ataque == "descubierto")
			await _esperar(0.3)
			_ver("  después se la traga y sigue", sapo.ataque == "" and not sapo._lengua.visible and not sapo._bobo, sapo.ataque)
			await _esperar(1.0)


## La piedra y el inflado se tienen que entender.
func _parte_avisos() -> void:
	await _acomodar(9.0)
	var golpe := Golpe.new(20.0, 1.0, arana)
	sapo.rotation.y = -PI / 2  # le queda el costado de piedra
	arana.colocar(CENTRO + sapo.global_basis.x * 8.0)
	await _esperar(0.3)
	golpe.punto = arana.global_position.move_toward(sapo.global_position, 2.0) + Vector3.UP
	var antes := sapo.vida.actual
	sapo.vida.recibir(golpe)
	_ver("en la piedra: duele la mitad, suena a piedra", golpe.duro and golpe.suena == "sapo_piedra" and is_equal_approx(antes - sapo.vida.actual, 10.0), antes - sapo.vida.actual)
	await process_frame
	_ver("  y la araña sale para atrás", arana.velocity.length() > 3.0, arana.velocity.length())
	await _esperar(2.5)
	golpe = Golpe.new(20.0, 1.0, arana)
	arana.colocar(CENTRO - sapo.global_basis.x * 8.0)
	await _esperar(0.3)
	golpe.punto = arana.global_position.move_toward(sapo.global_position, 2.0) + Vector3.UP
	sapo.vida.recibir(golpe)
	_ver("del otro lado entra entero", not golpe.duro)
	sapo.atacar("inflar")
	await _esperar(0.7)
	_ver("inflado: burbuja y colorado", sapo._burbuja.visible and sapo.modelo.alarma == 1.0)
	await _esperar(4.0)
	_ver("  desinflado no queda nada", not sapo._burbuja.visible and sapo.modelo.alarma == 0.0 and sapo.modelo._alarma == 0.0)


## Una araña que solo aprieta F y no se equivoca nunca, un minuto y medio: no lo tira ni una vez, y le llegan los dos graves.
func _parte_solo_f() -> void:
	arana.vida.inmortal = true
	arana.colocar(CENTRO + Vector3(0, 0, -9))
	sapo.azar.seed = 7
	sapo._espera_tragar = INF
	sapo._espera_inflar = INF
	sapo.ataca = true
	var usados := {}
	var antes := ""
	var caidas := 0
	var pedido := {}
	for i in 90 * 120:
		await physics_frame
		if sapo.ataque != antes:
			usados[sapo.ataque] = usados.get(sapo.ataque, 0) + 1
			caidas += int(sapo.ataque == "descubierto")
			antes = sapo.ataque
		for n in sapo.get_parent().get_children():
			var falta := INF
			if n is OndaRedonda:
				falta = (arana.global_position.distance_to(n.global_position) - n.radio - OndaRedonda.ANCHO / 2.0) / n.velocidad
			elif n is OndaRecta:
				falta = (n.global_position.distance_to(arana.global_position) - 1.6) / OndaRecta.VELOCIDAD
			if falta < 0.08 and not pedido.has(n.get_instance_id()):
				pedido[n.get_instance_id()] = true
				arana.desvio.pedir()
		if sapo.ataque == "manotazo" and not sapo._hecho and sapo._t > Sapo.MANOTAZO_PEGA / sapo._ritmo - 0.08:
			if not pedido.get("mano", false):
				pedido["mano"] = true
				arana.desvio.pedir()
		elif sapo.ataque != "manotazo" or sapo._hecho:
			pedido["mano"] = false
	_ver("desvía mucho y no lo tira nunca", desvios > 20 and caidas == 0, [desvios, golpes, caidas, usados])
	_ver("  queda al borde, esperando la llave", sapo.al_borde())
	_ver("  la llave le aparece seguido", usados.get("doble", 0) >= 4, usados)
