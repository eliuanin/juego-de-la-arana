extends SceneTree
## El farol del gekko: se gana, se pone y se deja en el terrario, y con él el cargado que se sigue apretando da la vuelta
## entera con el farol y deja fuego en el piso.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_farol.gd -- [premio|farolazo|jefes]

const ARCHIVO := "user://progreso_farol.cfg"
const GOLPE := 62.0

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
		if is_instance_valid(arana) and arana.katana.atacando():
			for b in arana.patas.brazos:
				peor_brazo = maxf(peor_brazo, arana.patas._estirada(b))


func _anotar(g: Golpe) -> void:
	golpes.append(g)


func _danos() -> Array:
	return golpes.map(func(g: Golpe) -> float: return g.dano)


func _suma() -> float:
	return _danos().reduce(func(a: float, b: float) -> float: return a + b, 0.0)


func _ubicar(blanco: Node3D, lado: Vector3) -> void:
	arana.velocity = Vector3.ZERO
	arana.global_position = blanco.global_position + lado
	arana.rotation.y = atan2(-lado.x, -lado.z)
	arana.patas.apoyar()
	arana.estamina.llenar()
	for f in get_nodes_in_group("fuego_farol"):
		f.queue_free()
	await _esperar(30)
	golpes.clear()


func _apretar(pasos: int) -> void:
	arana.katana.atacar()
	arana.katana.apretado = true
	await _esperar(pasos)
	arana.katana.apretado = false


func _probar() -> void:
	Vida.variar = false
	Progreso.archivo = ARCHIVO
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	var partes := OS.get_cmdline_user_args()
	if partes.is_empty() or "premio" in partes:
		await _premio()
	if partes.is_empty() or "farolazo" in partes:
		await _farolazo()
	if partes.is_empty() or "jefes" in partes:
		await _jefes()
	DirAccess.remove_absolute(ARCHIVO)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _premio() -> void:
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(5)
	_ver("sin vencerlo no hay nada", not current_scene.has_node("PosteFarol") and not current_scene.has_node("PerchaGekko") and not current_scene.has_node("ArmaduraGekko"))
	change_scene_to_file("res://terrarios/pelea_gekko.tscn")
	await _esperar(5)
	current_scene.jefe.vida.agotada.emit()
	_ver("vencerlo queda guardado y el cartel nombra el farol y la armadura", Progreso.vencido("gekko") and "farol" in current_scene.cartel.text and "armadura" in current_scene.cartel.text, current_scene.cartel.text)
	Progreso.vencer("escorpion")
	Progreso.vencer("sapo")
	Progreso.vencer("mantis")
	Progreso.poner_sombrero(true)
	Progreso.olvidar()
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(30)
	arana = current_scene.get_node("Arana")
	arana.controlada = false
	var poste: SoporteTrofeo = current_scene.get_node("PosteFarol")
	_ver("están el farol y la armadura, atrás", poste._objeto.visible and current_scene.get_node("ArmaduraGekko").find_children("armadura_gekko", "MeshInstance3D", true, false).size() == 1 and current_scene.get_node("ArmaduraGekko").position.z < poste.position.z - 2.0)
	var perchas := current_scene.find_children("Percha*", "StaticBody3D", false, false)
	var separadas := perchas.size() == 4
	for a: Node3D in perchas:
		separadas = separadas and absf(a.position.x) + 6.3 < 26.0
		for b: Node3D in perchas:
			separadas = separadas and (a == b or absf(a.position.x - b.position.x) > 12.0)
	_ver("las cuatro perchas entran sin tocarse", separadas)
	_ver("de lejos no se lo pone", not poste.usar())
	arana.colocar(poste.position + Vector3(0, 0, 3))
	await _esperar(10)
	_ver("al lado, sí", poste.usar())
	await _esperar(80)
	_ver("queda puesto y se saca el sombrero", arana.farol != null and arana.sombrero == null and arana.katana.con_farol and not arana.katana.venenosa)
	_ver("queda guardado solo ese", Progreso.farol_puesto() and not Progreso.sombrero_puesto())
	arana.llevar_garras(true)
	_ver("ponerse las garras lo saca", arana.farol == null and not arana.katana.con_farol)
	arana.llevar_farol(true)
	_ver("y al revés", arana.garras == null and not arana.katana.con_garras)
	_ver("lo deja en el poste", poste.usar())
	await _esperar(80)
	_ver("y ahí queda", arana.farol == null and poste._objeto.visible and not Progreso.farol_puesto())
	current_scene.queue_free()
	await _esperar(2)


func _farolazo() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	arana.controlada = false
	var muneco: Muneco = casa.get_node("Muneco")
	muneco.palo.activo = false
	muneco.vida.golpeada.connect(_anotar)
	var k := arana.katana

	await _ubicar(muneco, Vector3(2.8, 0, 0))
	await _apretar(260)
	await _esperar(130)
	_ver("sin farol, un solo golpe", _danos() == [60.0], _danos())

	arana.llevar_farol(true)
	await _ubicar(muneco, Vector3(2.8, 0, 0))
	await _apretar(150)
	await _esperar(130)
	_ver("con farol, soltado apenas se llena es el cargado de siempre", _danos() == [60.0], _danos())

	await _ubicar(muneco, Vector3(6, 0, 0))
	await _esperar(120)
	_ver("quieta, el farol queda atrás de ella, en el piso", _a_la_rastra(), arana.to_local(arana.farol._peso))
	for i in 240:
		arana.global_position.x -= 0.035 if i < 120 else -0.035
		await _esperar(1)
	_ver("caminando lo lleva a la rastra", _a_la_rastra(), arana.to_local(arana.farol._peso))
	for i in 180:
		arana.global_position.y = 6.0
		arana.velocity = Vector3.ZERO
		await _esperar(1)
	_ver("en el aire cuelga", arana.farol._peso.y > 3.0 and arana.farol._cuelga.y < -0.8, arana.farol._cuelga)
	await _ubicar(muneco, Vector3(6, 0, 0))
	await _esperar(120)
	_ver("a la rastra no quema ni pega", golpes.is_empty() and get_nodes_in_group("fuego_farol").is_empty())
	k.atacar()
	k.apretado = true
	await _esperar(240)
	_ver("aguantado un poco más, junta el farol atrás y crece", k.cargando and k.golpe == KatanaArana.FAROLAZO and arana.farol.va == FarolArana.Va.JUNTA and arana.farol.tamano() > FarolArana.CHICO * 1.4, arana.farol.tamano())
	var atras := arana.to_local(arana.farol._nudo)
	_ver("lo espera atrás de ella, en el piso", atras.z < -0.8 and atras.y < 1.0, atras)
	_ver("y gasta lo mismo", absf(arana.estamina.actual - 75.0) < 1.0, arana.estamina.actual)
	_ver("cargando no pega ni quema", golpes.is_empty() and get_nodes_in_group("fuego_farol").is_empty(), _danos())
	var abdomen := func() -> float: return arana.to_local(arana.lugar_farol().origin).x
	var antes: float = abdomen.call()
	var farol_antes := k.farol_lugar
	k.apretado = false
	await _esperar(14)
	_ver("tira la cola al costado, y el farol sale después", antes > 0.3 and abdomen.call() < -0.3 and k.farol_lugar.distance_to(farol_antes) < 1.2, [antes, abdomen.call(), k.farol_lugar.distance_to(farol_antes)])
	await _esperar(36)
	_ver("la cadena sale del lomo, no de la katana, y llega al farol", arana.farol._cadena._puntos[0].distance_to(arana.lugar_farol().origin) < 1.6 and arana.farol._cadena._puntos[0].distance_to(k.filo.punta()) > 1.0 and arana.farol._cadena._puntos[-1].distance_to(arana.farol._nudo) < 0.01)
	await _esperar(55)
	_ver("al soltar le pega a 6 metros, una vez", _danos().count(GOLPE) == 1, _danos())
	_vuelta()
	await _esperar(520)
	_ver("el fuego lo quema cuatro veces aunque pise varias manchas, y se apaga", _suma() == 90.0 and get_nodes_in_group("fuego_farol").is_empty(), _danos())
	_ver("el farol vuelve atrás de ella, chico", arana.farol.va == FarolArana.Va.SUELTO and is_equal_approx(arana.farol.tamano(), FarolArana.CHICO) and not k.atacando())

	await _ubicar(muneco, Vector3(2.6, 0, 0))
	await _apretar(800)
	_ver("de cerca, por más que aguante, cargando no quema", golpes.is_empty(), _danos())
	await _esperar(90)
	_ver("de cerca también pega, una vez", _danos().count(GOLPE) == 1, _danos())
	await _esperar(520)
	_ver("nunca suma más de 90", _suma() <= 90.0, _danos())
	_ver("a ella no la quema", arana.vida.actual == arana.vida.maxima)

	await _ubicar(muneco, Vector3(2.8, 0, 0))
	k.atacar()
	k.apretado = true
	while k.golpe != KatanaArana.FAROLAZO:
		await _esperar(1)
	k.apretado = false
	await _esperar(80)
	_ver("soltado justo cuando se arma, también pega", GOLPE in _danos(), _danos())

	# un dash mientras lo revolea lo corta
	await _ubicar(muneco, Vector3(6, 0, 0))
	k.atacar()
	k.apretado = true
	await _esperar(230)
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(5)
	k.apretado = false
	await _esperar(150)
	_ver("un dash lo corta y el farol vuelve", golpes.is_empty() and not k.atacando() and arana.farol.va == FarolArana.Va.SUELTO, _danos())

	# contra el vidrio no se va afuera
	arana.colocar(Vector3(23.5, 0, 0))
	arana.rotation.y = PI / 2
	arana.estamina.llenar()
	await _esperar(20)
	await _apretar(240)
	var adentro := true
	for i in 70:
		await _esperar(1)
		adentro = adentro and Terrario.INTERIOR.grow(0.1).has_point(k.farol_lugar)
	for f: Node3D in get_nodes_in_group("fuego_farol"):
		adentro = adentro and Terrario.INTERIOR.grow(0.1).has_point(f.global_position + Vector3.UP * 0.5)
	_ver("contra el vidrio no sale, ni el fuego", adentro)

	arana.vida.inmortal = false
	arana.vida.recibir(Golpe.new(1000.0))
	await _esperar(240)
	_ver("si muere, el farol cae y se apaga", arana.farol.va == FarolArana.Va.APAGADO and arana.farol._nudo.y < 1.0 and not arana.farol._luz.visible, arana.farol._nudo)
	arana.llevar_farol(false)
	_ver("al sacárselo se pierde", not k.con_farol)
	_ver("las manos no se sueltan de la katana", peor_brazo <= 1.0, peor_brazo)
	casa.queue_free()
	await process_frame


func _a_la_rastra() -> bool:
	var p := arana.to_local(arana.farol._peso)
	return p.z < -2.0 and p.length() < 4.5 and arana.farol._peso.y < arana.global_position.y + 0.8


## El fuego la rodea: hay manchas para los ocho lados.
func _vuelta() -> void:
	var lados := {}
	var manchas := get_nodes_in_group("fuego_farol")
	for f: Node3D in manchas:
		var p := arana.to_local(f.global_position)
		lados[posmod(roundi(atan2(p.x, p.z) / (TAU / 8.0)), 8)] = true
	_ver("y deja fuego en toda la vuelta", lados.size() == 8, manchas.size())


func _jefes() -> void:
	for jefe: Array in [["pelea_escorpion", "Escorpion"], ["pelea_sapo", "Sapo"], ["pelea_mantis", "Mantis"], ["pelea_gekko", "Gekko"]]:
		var e: Node3D = load("res://terrarios/%s.tscn" % jefe[0]).instantiate()
		root.add_child(e)
		await process_frame
		arana = e.get_node("Arana")
		arana.controlada = false
		arana.llevar_farol(true)
		var j: Node3D = e.get_node(jefe[1])
		j.set("ataca", false)
		j.set("se_mueve", false)
		j.vida.golpeada.connect(_anotar)
		await _esperar(60)
		await _ubicar(j, j.global_basis.z.normalized() * 6.5)
		await _apretar(240)
		await _esperar(520)
		_ver("%s: le entran el golpe y el fuego" % jefe[1], GOLPE in _danos() and _danos().count(FuegoFarol.QUEMA) >= 3, _danos())
		if jefe[1] == "Gekko":
			j._poner(j.sobre(Vector3(0, 0, -5), Vector3.BACK) + Vector3.UP * 4.5, Vector3.BACK, Vector3.DOWN)
			await _ubicar(j, Vector3(0, -j.global_position.y, 6))
			await _apretar(240)
			await _esperar(80)
			_ver("Gekko trepado a la pared: lo alcanza", GOLPE in _danos(), [_danos(), j.global_position, arana.katana.farol_lugar])
		e.queue_free()
		await process_frame
