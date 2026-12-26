extends SceneTree
## El muñeco le pega a la araña y se comprueba desvío, guardia y golpe.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_desvio.gd

const R := Golpe.Resultado

var arana: Arana
var muneco: Muneco
var fallas := 0
var contacto := 0.0        # desde que el muñeco empieza a avisar hasta que toca
var ultimo: Golpe
var cuantos := 0
var peor_brazo := 0.0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _paso() -> void:
	await physics_frame
	for b in arana.patas.brazos:
		peor_brazo = maxf(peor_brazo, arana.patas._estirada(b))


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await _paso()


func _anotar(g: Golpe) -> void:
	ultimo = g
	cuantos += 1


## Araña al lado del muñeco, con la cuenta de toques en cero y el muñeco por empezar.
func _ubicar(distancia := 2.4, giro := 0.0) -> void:
	muneco.palo.activo = false
	await _esperar(2.6)
	arana.colocar(muneco.global_position + Vector3(distancia, 0, 0))
	arana.rotation.y = -PI / 2 + giro
	arana.vida.actual = arana.vida.maxima
	await _esperar(0.8)
	ultimo = null
	cuantos = 0
	muneco.palo.activo = true
	while muneco.palo.parte != PaloMuneco.Parte.AVISO:
		await _paso()
	muneco.palo.activo = false  # un solo golpe


## Aprieta tantos segundos antes del contacto y devuelve cómo terminó.
func _tocar_antes(antes: float) -> int:
	await _ubicar()
	await _esperar(contacto - antes)
	arana.estamina.actual = 50.0  # para ver si el desvío le devuelve
	arana.desvio.pedir()
	await _esperar(antes + 0.25)
	return ultimo.resultado if ultimo else -1


## A cuántos grados de su frente le queda el muñeco.
func _mira_al_muneco() -> float:
	var d := muneco.global_position - arana.global_position
	return absf(rad_to_deg(angle_difference(arana.rotation.y, atan2(d.x, d.z))))


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	muneco = casa.get_node("Muneco")
	arana.controlada = false
	_comprobar(arana.vida.inmortal, "en la casa los golpes no sacan vida")
	arana.vida.inmortal = false
	arana.vida.golpeada.connect(_anotar)
	arana.vida.desviado.connect(_anotar)

	await _ubicar()
	var lugar := arana.global_position
	while not ultimo and contacto < 2.0:
		await _paso()
		contacto += 1.0 / 120
	_comprobar(ultimo != null and ultimo.resultado == R.RECIBIDO, "sin apretar, el golpe entra (%.2f s después de empezar el aviso)" % contacto)
	print("     el destello sale %.2f s antes del contacto" % (contacto - PaloMuneco.AVISO + PaloMuneco.DESTELLO))
	_comprobar(arana.vida.actual == 85.0, "saca todo el daño (queda %.1f)" % arana.vida.actual)
	_comprobar(arana.aturdida(), "la araña queda aturdida")
	arana.katana.atacar()
	await _esperar(0.2)
	_comprobar(not arana.katana.atacando(), "aturdida no puede atacar")
	await _esperar(0.5)
	_comprobar(not arana.aturdida(), "se le pasa")
	_comprobar(arana.global_position.distance_to(lugar) > 0.3, "el golpe la empuja (%.2f)" % arana.global_position.distance_to(lugar))

	for caso: Array in [[0.03, R.DESVIADO], [0.10, R.DESVIADO], [0.17, R.DESVIADO], [0.24, R.GUARDIA], [0.40, R.GUARDIA], [0.52, R.RECIBIDO]]:
		arana.estamina.recarga = 0.0  # que no se recargue sola mientras tanto
		var r := await _tocar_antes(caso[0])
		_comprobar(r == caso[1] and cuantos == 1, "tocando %.2f s antes: %s, vida %.1f" % [caso[0], R.keys()[r] if r >= 0 else "nada", arana.vida.actual])
		if caso[1] == R.DESVIADO:
			_comprobar(is_equal_approx(arana.estamina.actual, 50.0 + EstaminaArana.DESVIO), "  y el desvío le devuelve estamina (de 50 a %.0f)" % arana.estamina.actual)
		elif caso[1] == R.GUARDIA:
			_comprobar(arana.estamina.actual <= 50.0 - EstaminaArana.GUARDIA_MINIMO, "  frenarlo a medias gasta (de 50 a %.0f)" % arana.estamina.actual)
	arana.estamina.recarga = 30.0

	# después de desviar queda libre y el muñeco, descubierto
	await _ubicar()
	var golpes_al_muneco := [0]
	muneco.vida.golpeada.connect(func(_g: Golpe) -> void: golpes_al_muneco[0] += 1)
	await _esperar(contacto - 0.10)
	arana.desvio.pedir()
	while not ultimo:
		await _paso()
	arana.katana.atacar()
	await _esperar(0.05)
	_comprobar(arana.katana.atacando(), "después de desviar contraataca en el acto")
	await _esperar(0.35)
	arana.katana.atacar()
	await _esperar(0.35)
	_comprobar(golpes_al_muneco[0] == 2, "entran dos cortes antes de que el muñeco se reponga (%d)" % golpes_al_muneco[0])
	_comprobar(muneco.palo.parte == PaloMuneco.Parte.VUELTA, "el muñeco sigue descubierto después de los dos cortes")

	# apretar sin parar, muchas veces y con distinto arranque
	var cuenta := {R.DESVIADO: 0, R.GUARDIA: 0, R.RECIBIDO: 0}
	for n in 16:
		await _ubicar()
		await _esperar(n * 0.019)
		for i in 30:
			if ultimo:
				break
			arana.desvio.pedir()
			await _esperar(0.05)
		if ultimo:
			cuenta[ultimo.resultado] += 1
	print("     sin parar: %d desvíos, %d guardias, %d golpes" % cuenta.values())
	_comprobar(cuenta[R.DESVIADO] <= 6, "apretar sin parar casi no desvía")

	# la pose: de perfil acierte o no, y de frente otra vez para contraatacar
	for acierta: bool in [false, true]:
		await _ubicar()
		if acierta:
			await _esperar(contacto - 0.10)
		var frente := arana.rotation.y
		arana.desvio.pedir()
		await _esperar(0.15)
		_comprobar(absf(arana.patas.rotation.y) > deg_to_rad(60), "%s: se pone de costado (%d grados)" % ["acierta" if acierta else "erra", absf(rad_to_deg(arana.patas.rotation.y))])
		_comprobar(absf(angle_difference(frente, arana.rotation.y)) < 0.05, "y sigue defendiendo hacia el mismo frente")
		if acierta:
			arana.katana.atacar()
			while not arana.katana.en_corte():
				await _paso()
			_comprobar(absf(arana.patas.rotation.y) < deg_to_rad(5), "el contraataque sale derecho")
		else:
			await _esperar(0.65)
			_comprobar(absf(arana.patas.rotation.y) < deg_to_rad(8), "y se endereza sola")

	# de cualquier lado: de costado, de espaldas y corriendo para el otro lado
	for giro: float in [PI / 2, -PI / 2, PI]:
		for antes: float in [0.10, 0.30]:
			await _ubicar(2.4, giro)
			await _esperar(contacto - antes)
			arana.desvio.pedir()
			await _esperar(antes + 0.10)
			var que := "a %d grados, tocando %.2f s antes" % [roundi(rad_to_deg(giro)), antes]
			_comprobar(ultimo and ultimo.resultado == (R.DESVIADO if antes < 0.2 else R.GUARDIA), "%s: %s" % [que, "desvía" if antes < 0.2 else "frena a medias"])
			_comprobar(_mira_al_muneco() < 10.0, "  y queda mirando al que le pegó (a %.0f grados)" % _mira_al_muneco())
	await _ubicar(2.4, PI)
	await _esperar(contacto - 0.10)
	arana.direccion = Vector2(1, 0)
	arana.desvio.pedir()
	await _esperar(0.12)
	_comprobar(ultimo and ultimo.resultado == R.DESVIADO, "escapando con el muñeco atrás también desvía")
	_comprobar(ultimo and ultimo.punto.x < arana.global_position.x, "  y las chispas salen del lado del golpe")
	await _esperar(0.8)
	_comprobar(_mira_al_muneco() > 150.0, "  y después sigue de largo para donde iba (a %.0f grados)" % _mira_al_muneco())
	arana.direccion = Vector2.ZERO
	await _ubicar(2.4, PI)
	await _esperar(contacto + 0.05)
	_comprobar(ultimo and ultimo.resultado == R.RECIBIDO, "de espaldas y sin apretar, entra")

	# a mitad de un corte
	await _ubicar()
	arana.katana.atacar()
	await _esperar(0.05)
	arana.desvio.pedir()
	await _esperar(0.03)
	_comprobar(arana.desvio.activo() and not arana.katana.atacando(), "corta la preparación del golpe para defender")
	await _ubicar()
	arana.katana.atacar()
	await _esperar(0.18)
	arana.desvio.pedir()
	await _esperar(0.03)
	_comprobar(arana.katana.en_corte() and not arana.desvio.activo(), "en pleno corte espera")
	for i in 60:  # el corte pega en el muñeco y hay una pausa corta
		if not arana.katana.en_corte():
			break
		await _paso()
	await _esperar(0.02)
	_comprobar(arana.desvio.activo(), "y levanta la katana apenas termina")

	# golpe que no se puede desviar, y golpes seguidos
	await _esperar(1.5)
	arana.vida.actual = 100.0
	arana.desvio.pedir()
	await _esperar(0.05)
	var g := Golpe.new(45, 1, muneco)
	g.desviable = false
	arana.vida.recibir(g)
	arana.vida.recibir(Golpe.new(45, 1, muneco))
	_comprobar(arana.vida.actual == 55.0, "lo que no se desvía entra igual, y no la golpean dos veces seguidas (%.0f)" % arana.vida.actual)

	# con la telaraña baja la katana
	await _esperar(1.0)
	arana.desvio.pedir()
	await _esperar(0.05)
	arana.tirar_telarana(arana.global_position + Vector3(4, 0, 0))
	_comprobar(not arana.desvio.activo(), "tirar la telaraña baja la katana")
	await _esperar(2.0)
	_comprobar(not arana.en_aire, "y vuelve al piso")

	# lejos no pega
	muneco.palo.activo = true
	arana.colocar(muneco.global_position + Vector3(6.5, 0, 0))
	ultimo = null
	await _esperar(1.5)
	ultimo = null
	await _esperar(3.0)
	_comprobar(ultimo == null and muneco.palo.parte == PaloMuneco.Parte.PAUSA, "si la araña está lejos, el muñeco descansa")

	_comprobar(peor_brazo <= 1.0, "las manos no se sueltan de la katana (%.0f%%)" % (peor_brazo * 100))
	_comprobar(Engine.time_scale == 1.0, "el tiempo vuelve a la normalidad")
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
