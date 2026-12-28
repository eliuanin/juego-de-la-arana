extends SceneTree
## El obi de Kiyohime: se gana, se pone y se deja en el terrario; seguir cargando se lo ata a la katana, y desde ahí los golpes del
## combo dejan marcas que el último descarga.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_obi.gd -- [premio|combo|jefes]

const ARCHIVO := "user://progreso_obi.cfg"

var arana: Arana
var golpes: Array[Dictionary] = []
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
	golpes.append({"dano": snappedf(g.dano, 0.01), "aprieta": g.aprieta, "corta": g.corta, "duro": g.duro})


func _danos() -> Array:
	return golpes.map(func(g: Dictionary) -> float: return g.dano)


func _descargas() -> Array:
	return golpes.filter(func(g: Dictionary) -> bool: return g.aprieta).map(func(g: Dictionary) -> float: return g.dano)


func _ubicar(blanco: Node3D, lado: Vector3) -> void:
	arana.katana.cancelar()
	arana.velocity = Vector3.ZERO
	arana.global_position = blanco.global_position + lado
	arana.rotation.y = atan2(-lado.x, -lado.z)
	arana.patas.apoyar()
	arana.estamina.llenar()
	await _esperar(30)
	golpes.clear()


func _activar() -> void:
	arana.katana.atacar()
	arana.katana.apretado = true
	await _esperar(330)
	arana.katana.apretado = false


## Golpes seguidos del combo, hasta llevar esa cantidad.
func _pegar(cuantos: int, desde := 0) -> void:
	var k := arana.katana
	for i in range(desde, cuantos):
		k.atacar()
		while k.golpe < 0 or k._paso != i or not k.en_corte():
			if k._pedido < 0.1:
				k.atacar()
			await _esperar(1)
		k._pedido = 0.0
		while k.en_corte():
			await _esperar(1)


## Un golpe solo, con el combo ya cortado de antes.
func _suelto(blanco: Node3D) -> void:
	arana.velocity = Vector3.ZERO
	arana.global_position = blanco.global_position + Vector3(2.8, 0, 0)
	arana.rotation.y = -PI / 2.0
	arana.patas.apoyar()
	arana.katana.atacar()
	await _esperar(130)


func _probar() -> void:
	Vida.variar = false
	Progreso.archivo = ARCHIVO
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	var partes := OS.get_cmdline_user_args()
	for p: String in ["premio", "combo", "jefes"]:
		if partes.is_empty() or p in partes:
			await call("_" + p)
	DirAccess.remove_absolute(ARCHIVO)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _premio() -> void:
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(5)
	_ver("sin vencerla no hay nada", not current_scene.has_node("PerchaObi") and not current_scene.has_node("PerchaSerpiente") and not current_scene.has_node("CampanaKiyohime"))
	change_scene_to_file("res://terrarios/pelea_serpiente.tscn")
	await _esperar(5)
	current_scene.jefe.vida.agotada.emit()
	_ver("vencerla queda guardado y el cartel nombra el obi y la campana", Progreso.vencido("serpiente") and "obi" in current_scene.cartel.text and "campana" in current_scene.cartel.text, current_scene.cartel.text)
	Progreso.vencer("gekko")
	Progreso.poner_farol(true)
	Progreso.olvidar()
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(30)
	arana = current_scene.get_node("Arana")
	arana.controlada = false
	var percha: SoporteTrofeo = current_scene.get_node("PerchaObi")
	var campana: Node3D = current_scene.get_node("CampanaKiyohime")
	var quieta: CampanaKiyohime = campana.get_child(0)
	_ver("están el obi y la campana, colgada y sin choque", percha._objeto.visible and quieta.global_position.y > 1.5 and quieta.cuerpo.collision_layer == 0, quieta.global_position)
	_ver("y no se tocan con el portón del gekko", current_scene.get_node("PerchaSerpiente").position.distance_to(current_scene.get_node("PerchaGekko").position) > 10.0)
	arana.colocar(percha.position + Vector3(-3, 0, 0))
	await _esperar(10)
	_ver("al lado, se lo pone", percha.usar())
	await _esperar(80)
	_ver("queda puesto, se saca el farol y la campana sigue", arana.obi != null and arana.farol == null and arana.katana.con_obi and not arana.katana.con_farol and is_instance_valid(campana))
	_ver("queda guardado solo ese", Progreso.obi_puesto() and not Progreso.farol_puesto())
	arana.llevar_garras(true)
	_ver("ponerse las garras lo saca", arana.obi == null and not arana.katana.con_obi)
	arana.llevar_obi(true)
	_ver("lo deja en la percha", percha.usar())
	await _esperar(80)
	_ver("y ahí queda", arana.obi == null and percha._objeto.visible and not Progreso.obi_puesto())
	current_scene.queue_free()
	await _esperar(2)


func _lo_que_suma() -> float:
	var suma := 0.0
	for i in KatanaArana.PASOS.size():
		suma += KatanaArana.PASOS[i].dano * (1.0 + MarcasObi.SUMA * mini(i, MarcasObi.TOPE))
	return suma + MarcasObi.TOPE * MarcasObi.DESCARGA


func _casa() -> Muneco:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	arana.controlada = false
	var muneco: Muneco = casa.get_node("Muneco")
	muneco.palo.activo = false
	muneco.vida.golpeada.connect(_anotar)
	return muneco


func _suma() -> float:
	return _danos().reduce(func(a: float, b: float) -> float: return a + b, 0.0)


func _combo() -> void:
	var muneco: Muneco = await _casa()
	var k := arana.katana
	await _ubicar(muneco, Vector3(2.8, 0, 0))
	await _pegar(6)
	await _esperar(80)
	_ver("sin obi, el combo suma 127 y no deja marcas", _suma() == 127.0 and MarcasObi.de(muneco.vida) == null, _danos())

	arana.llevar_obi(true)
	await _ubicar(muneco, Vector3(2.8, 0, 0))
	k.atacar()
	k.apretado = true
	await _esperar(150)
	k.apretado = false
	await _esperar(130)
	_ver("soltado apenas se llena, es el cargado de siempre", _danos() == [60.0] and not k.obi_activo(), _danos())

	await _ubicar(muneco, Vector3(2.8, 0, 0))
	await _pegar(6)
	await _esperar(80)
	_ver("puesto pero sin activar, el combo es el de siempre", _suma() == 127.0, _danos())

	await _ubicar(muneco, Vector3(2.8, 0, 0))
	k.atacar()
	k.apretado = true
	while k.golpe != KatanaArana.DESATA:
		await _esperar(1)
	_ver("manteniendo se empieza a desatar sola, y todavía no está activo", not k.obi_activo() and not k.cargando)
	await _esperar(45)
	_ver("a mitad de camino la tela va por el aire", arana.obi.pasa > 0.1 and arana.obi.pasa < 0.9 and not k.obi_activo(), arana.obi.pasa)
	await _esperar(130)
	k.apretado = false
	_ver("queda atado, sin haberle pegado a nadie", k.obi_activo() and is_equal_approx(arana.obi.pasa, 1.0) and golpes.is_empty(), [k.obi_queda, _danos()])
	arana.estamina.llenar()
	await _pegar(5)
	var m := MarcasObi.de(muneco.vida)
	_ver("cinco golpes, cinco marcas, y cada uno pega más", m != null and m.cuantas == 5 and str(_danos()) == "[12.0, 12.24, 15.6, 21.2, 28.08]", _danos())
	k.atacar()
	await _esperar(160)
	_ver("el que cierra las descarga juntas, en un número más grande que el suyo", _descargas() == [MarcasObi.TOPE * MarcasObi.DESCARGA] and golpes[-1].corta and golpes[-1].dano > golpes[-2].dano, _danos())
	_ver("el combo suma lo que tiene que sumar", absf(_suma() - _lo_que_suma()) < 0.1, _suma())
	_ver("y no queda ninguna marca", MarcasObi.de(muneco.vida) == null)
	_ver("al descargar, el obi vuelve solo al moño", not k.obi_activo() and arana.obi.pasa == 0.0, arana.obi.pasa)
	await _ubicar(muneco, Vector3(4.6, 0, 0))
	await _activar()
	await _ubicar(muneco, Vector3(2.8, 0, 0))

	arana.estamina.llenar()
	golpes.clear()
	await _pegar(2)
	await _esperar(20)
	_ver("dejado por la mitad, las marcas quedan", MarcasObi.de(muneco.vida) != null and MarcasObi.de(muneco.vida).cuantas == 2 and _descargas().is_empty())
	k.obi_queda = 2.0
	await _esperar(roundi(2.8 * 120.0))
	_ver("se acaba el tiempo: el obi vuelve al cuerpo y las marcas esperan", not k.obi_activo() and MarcasObi.de(muneco.vida) != null and arana.obi.pasa == 0.0, arana.obi.pasa)
	await _ubicar(muneco, Vector3(4.6, 0, 0))
	await _activar()
	await _ubicar(muneco, Vector3(2.8, 0, 0))
	await _pegar(6, 2)
	await _esperar(80)
	_ver("atándolo de nuevo sigue desde las que ya tenía y se descargan", golpes.size() == 5 and _descargas() == [MarcasObi.TOPE * MarcasObi.DESCARGA] and MarcasObi.de(muneco.vida) == null, _danos())
	await _ubicar(muneco, Vector3(4.6, 0, 0))
	await _activar()
	await _ubicar(muneco, Vector3(2.8, 0, 0))
	await _pegar(1)
	await _esperar(60)
	k.obi_queda = 0.05
	await _esperar(roundi((KatanaArana.SEGUIDOS_ESPERAN - 1.5) * 120.0))
	var espera := MarcasObi.de(muneco.vida) != null
	await _esperar(roundi(2.2 * 120.0))
	_ver("si no lo ata, al rato se pierden", espera and MarcasObi.de(muneco.vida) == null, espera)

	await _ubicar(muneco, Vector3(4.6, 0, 0))
	arana.fijado = null
	await _activar()
	_ver("se puede volver a activar", k.obi_activo())
	await _esperar(20)
	golpes.clear()

	# golpes separados: las marcas y el combo van a la par
	k._guardar_obi()
	await _ubicar(muneco, Vector3(2.8, 0, 0))
	await _activar()
	arana.estamina.llenar()
	var a_la_par := true
	for i in 6:
		await _suelto(muneco)
		var van := MarcasObi.de(muneco.vida)
		a_la_par = a_la_par and (van != null and van.cuantas == i + 1 if i < 5 else van == null)
	_ver("seis golpes separados también descargan, y las marcas nunca mienten", a_la_par and _descargas() == [MarcasObi.TOPE * MarcasObi.DESCARGA], _danos())
	await _ubicar(muneco, Vector3(4.6, 0, 0))
	await _activar()
	golpes.clear()
	for i in 3:
		await _suelto(muneco)
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(90)
	_ver("esquivar no las borra", MarcasObi.de(muneco.vida) != null and MarcasObi.de(muneco.vida).cuantas == 3 and k.seguidos == 3)
	await _suelto(muneco)
	_ver("y sigue por donde iba", golpes[-1].dano == snappedf(KatanaArana.PASOS[3].dano * (1.0 + 3 * MarcasObi.SUMA), 0.01), _danos())
	var errado := Vector3(9, 0, 0)
	await _ubicar(muneco, errado)
	k.atacar()
	await _esperar(90)
	_ver("errar no suma", k.seguidos == 4)
	arana.vida.recibir(Golpe.new(1.0))
	await _esperar(5)
	_ver("si le pegan se borran todas", k.seguidos == 0 and MarcasObi.de(muneco.vida) == null)
	await _esperar(90)
	await _suelto(muneco)
	_ver("y vuelve a empezar de una", MarcasObi.de(muneco.vida) != null and MarcasObi.de(muneco.vida).cuantas == 1 and golpes[-1].dano == 12.0, _danos())

	# el muñeco pegando, y ella al lado
	k._guardar_obi()
	muneco.palo.activo = true
	await _ubicar(muneco, Vector3(2.8, 0, 0))
	await _activar()
	_ver("al lado del muñeco, con el palo andando, se activa igual", k.obi_activo())
	await _pegar(3)
	_ver("y lo marca", MarcasObi.de(muneco.vida) != null and MarcasObi.de(muneco.vida).cuantas >= 1)
	muneco.palo.activo = false

	# un dash mientras se lo desata lo corta
	k._guardar_obi()
	await _ubicar(muneco, Vector3(6, 0, 0))
	k.atacar()
	k.apretado = true
	while k.golpe != KatanaArana.DESATA:
		await _esperar(1)
	await _esperar(40)
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(5)
	k.apretado = false
	await _esperar(120)
	_ver("un dash a mitad de camino lo corta, y el obi vuelve", not k.obi_activo() and arana.obi.pasa == 0.0, arana.obi.pasa)

	await _ubicar(muneco, Vector3(2.8, 0, 0))
	await _activar()
	arana.vida.inmortal = false
	arana.vida.recibir(Golpe.new(1000.0))
	await _esperar(240)
	_ver("si muere, el obi le queda enrollado", arana.obi.pasa == 0.0, arana.obi.pasa)
	arana.llevar_obi(false)
	_ver("al sacárselo se pierde", not k.con_obi and not k.obi_activo())
	_ver("las manos no se sueltan de la katana", peor_brazo <= 1.0, peor_brazo)
	muneco.get_parent().queue_free()
	await process_frame


func _jefes() -> void:
	for jefe: Array in [["pelea_escorpion", "Escorpion"], ["pelea_sapo", "Sapo"], ["pelea_mantis", "Mantis"], ["pelea_gekko", "Gekko"], ["pelea_serpiente", "Kiyohime"]]:
		var e: Node3D = load("res://terrarios/%s.tscn" % jefe[0]).instantiate()
		root.add_child(e)
		await process_frame
		arana = e.get_node("Arana")
		arana.controlada = false
		arana.llevar_obi(true)
		var j: Node3D = e.get_node(jefe[1])
		j.set("ataca", false)
		j.set("se_mueve", false)
		j.vida.golpeada.connect(_anotar)
		await _esperar(60)
		golpes.clear()
		var zona: ZonaGolpeable
		for z: Node in get_nodes_in_group("objetivos"):
			if z is ZonaGolpeable and z.vida == j.vida and not zona:
				zona = z
		_ver("%s: tiene dónde marcarlo" % jefe[1], zona != null)
		if not zona:
			continue
		for i in 6:
			var g := Golpe.new(10.0, 1.0, arana)
			g.marca = true
			g.cierra = i == 5
			g.punto = zona.global_position
			MarcasObi.sumar(g)
			arana.katana._acerto = false
			MarcasObi.pegar(arana, zona, g)  # como si ya hubiera entrado de lleno
			await _esperar(5)
		var m: MarcasObi = get_nodes_in_group("marcas_obi").filter(func(q: MarcasObi) -> bool: return q._envuelve != null)[0]
		_ver("%s: la tela le va a medida" % jefe[1], _a_medida(m._envuelve, j), [m._envuelve.grande, m._envuelve.medios.size()])
		var tenia: float = j.vida.actual
		await _esperar(roundi((MarcasObi.APRIETA + 0.3) * 120.0))
		_ver("%s: la descarga le entra y corta" % jefe[1], _descargas().size() == 1 and golpes[-1].corta and j.vida.actual < tenia, [golpes, tenia, j.vida.actual])
		e.queue_free()
		await process_frame


## Tiene su medida, y el tubo va por adentro de donde se le pega: a lo largo de sus zonas, no en otro lado.
func _a_medida(e: EnvolturaObi, jefe: Node3D) -> bool:
	if e._medida == EnvolturaObi.UNO_CUALQUIERA:
		return false
	for i in e.medios.size():
		var ancho := maxf(e.costados[i].length(), e.altos[i].length())
		if not e.medios[i].is_finite() or ancho < 0.3 or ancho > 5.6 or e.medios[i].distance_to(jefe.global_position) > 16.0:
			return false
	return true
