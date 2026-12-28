extends SceneTree
## Con el sombrero del escorpión, el cargado que se sigue apretando después de llenarse se vuelve aguijón y envenena.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_aguijon.gd

var arana: Arana
var golpes: Array[Golpe] = []
var fallas := 0
var peor_brazo := 0.0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(pasos: int) -> void:
	for i in pasos:
		await physics_frame
		if not arana.katana.atacando():
			continue
		for b in arana.patas.brazos:
			peor_brazo = maxf(peor_brazo, arana.patas._estirada(b))


func _ubicar(blanco: Node3D, lado: Vector3) -> void:
	arana.velocity = Vector3.ZERO
	arana.global_position = blanco.global_position + lado
	arana.rotation.y = atan2(-lado.x, -lado.z)
	arana.patas.apoyar()
	arana.estamina.llenar()
	await _esperar(30)
	golpes.clear()


func _apretar(pasos: int) -> void:
	arana.katana.atacar()
	arana.katana.apretado = true
	await _esperar(pasos)
	arana.katana.apretado = false
	await _esperar(30)


func _probar() -> void:
	Vida.variar = false
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	arana.controlada = false
	var muneco: Muneco = casa.get_node("Muneco")
	muneco.palo.activo = false
	var anotar := func(g: Golpe) -> void: golpes.append(g)
	muneco.vida.golpeada.connect(anotar)
	var k := arana.katana
	var lado := Vector3(2.4, 0, 0)

	await _ubicar(muneco, lado)
	await _apretar(320)
	_ver("sin sombrero, aguantarlo no envenena", golpes.size() == 1 and golpes[0].veneno == 0.0 and golpes[0].dano == 60.0)
	await _esperar(130)

	arana.llevar_sombrero(true)
	await _ubicar(muneco, lado)
	await _apretar(150)
	_ver("con sombrero, soltado apenas se llena es el cargado de siempre", golpes.size() == 1 and golpes[0].veneno == 0.0 and golpes[0].dano == 60.0)
	await _esperar(130)

	await _ubicar(muneco, lado)
	k.atacar()
	k.apretado = true
	await _esperar(260)
	_ver("aguantado un poco más, se vuelve aguijón", k.cargando and k.golpe == KatanaArana.AGUIJON)
	_ver("y gasta lo mismo", absf(arana.estamina.actual - 75.0) < 1.0, arana.estamina.actual)
	k.apretado = false
	await _esperar(30)
	_ver("pega una vez, 60 y con veneno", golpes.size() == 1 and golpes[0].dano == 60.0 and golpes[0].veneno == KatanaArana.VENENO, golpes.size())
	_ver("al muñeco se le ven las burbujas", muneco.vida.veneno > 0.0 and muneco.find_children("*", "Envenenado", true, false).size() == 1)
	_ver("y no pierde vida", muneco.vida.actual == muneco.vida.maxima)
	await _esperar(130)
	_ver("termina solo y no queda nada cargado", not k.atacando() and not k.aura.encendida() and k.carga_de_veneno() == 0.0 and not k.filo.veneno)
	await _ubicar(muneco, lado)
	k.atacar()
	await _esperar(110)
	_ver("el corte común que sigue no envenena", golpes.size() == 1 and golpes[0].veneno == 0.0)
	await _esperar(60 * 14)
	_ver("al irse el veneno se van las burbujas", muneco.vida.veneno <= 0.0 and muneco.find_children("*", "Envenenado", true, false).is_empty())

	# la lanza llega más lejos que el cargado
	var llega := {}
	for tarda: int in [150, 260]:
		llega[tarda] = 0.0
		for i in 9:
			var lejos := 3.5 + 0.5 * i
			await _ubicar(muneco, Vector3(lejos, 0, 0))
			await _apretar(tarda)
			if golpes:
				llega[tarda] = lejos
			await _esperar(110)
	_ver("llega bastante más lejos que el cargado", llega[260] >= llega[150] + 1.5, llega)

	await _ubicar(muneco, lado)
	k.atacar()
	k.apretado = true
	while k.golpe != KatanaArana.AGUIJON:
		await _esperar(1)
	k.apretado = false
	await _esperar(60)
	_ver("soltado justo cuando se arma, también pega", golpes.size() == 1 and golpes[0].veneno > 0.0, golpes.size())
	await _esperar(100)

	await _ubicar(muneco, lado)
	k.atacar()
	k.apretado = true
	await _esperar(260)
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(5)
	_ver("el dash lo corta", not k.atacando() and k.carga_de_veneno() == 0.0)
	k.apretado = false
	await _esperar(100)
	_ver("y no sale nada después", golpes.is_empty())

	arana.llevar_sombrero(false)
	_ver("al sacarse el sombrero se pierde", not k.venenosa)
	casa.queue_free()
	await process_frame

	for jefe: Array in [["pelea_escorpion", "Escorpion", 5.0], ["pelea_sapo", "Sapo", 5.0]]:
		var e: Node3D = load("res://terrarios/%s.tscn" % jefe[0]).instantiate()
		root.add_child(e)
		await process_frame
		arana = e.get_node("Arana")
		arana.controlada = false
		arana.llevar_sombrero(true)
		var j: Node3D = e.get_node(jefe[1])
		j.set("ataca", false)
		var vida: Vida = j.get("vida")
		vida.golpeada.connect(anotar)
		await _esperar(60)
		await _ubicar(j, Vector3(jefe[2], 0, 0))
		arana.katana.atacar()
		arana.katana.apretado = true
		await _esperar(250)
		# el jefe se pudo haber corrido mientras cargaba
		arana.global_position = j.global_position + j.global_basis.z.normalized() * float(jefe[2])
		arana.rotation.y = j.global_rotation.y + PI
		for i in 2:  # sin medir: recién mudada, las manos siguen donde estaban hasta el paso que viene
			await physics_frame
		arana.katana.apretado = false
		await _esperar(30)
		_ver("%s: el aguijón le entra" % jefe[1], golpes.size() == 1 and vida.veneno > 0.0, [golpes.size(), arana.global_position - j.global_position, arana.global_basis.z])
		await _esperar(60 * 13)
		_ver("  y el veneno le saca %d de a poco" % KatanaArana.VENENO, golpes and vida.veneno <= 0.0 and absf(vida.maxima - golpes[0].dano - KatanaArana.VENENO - vida.actual) < 0.5, vida.actual)
		e.queue_free()
		await process_frame
	_ver("las manos no se sueltan de la katana", peor_brazo <= 1.0, peor_brazo)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
