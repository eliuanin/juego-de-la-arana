extends SceneTree
## El abanico de Kuroyama: se gana, se pone y se deja en el terrario; seguir cargando vuelve la katana abanico y suelta el
## Vendaval, que gasta postura sin romperla, corre a los jefes y se lleva lo que tiren; los desvíos juntan viento.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_abanico.gd -- [premio|soplido|jefes|tiros]

const ARCHIVO := "user://progreso_abanico_%s.cfg"

var arana: Arana
var golpes: Array[Dictionary] = []
var fallas := 0
var seguido: Node3D        # a quién se le mide cuánto se corre
var lejos := 0.0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _anotar(g: Golpe) -> void:
	golpes.append({"dano": snappedf(g.dano, 0.01), "postura": g.postura, "corta": g.corta})


func _probar() -> void:
	Vida.variar = false
	var partes := OS.get_cmdline_user_args()
	Progreso.archivo = ARCHIVO % "_".join(partes)
	DirAccess.remove_absolute(Progreso.archivo)
	Progreso.olvidar()
	for p: String in ["premio", "soplido", "jefes", "tiros"]:
		if partes.is_empty() or p in partes:
			await call("_" + p)
	DirAccess.remove_absolute(Progreso.archivo)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _ubicar(donde: Vector3, mira: Vector3) -> void:
	arana.katana.cancelar()
	arana.velocity = Vector3.ZERO
	arana.global_position = donde
	arana.rotation.y = atan2(mira.x, mira.z)
	arana.patas.apoyar()
	arana.estamina.llenar()
	await _esperar(30)
	golpes.clear()


## Mantiene hasta que es abanico, suelta, y espera a que termine.
func _vendaval() -> void:
	var k := arana.katana
	k.atacar()
	k.apretado = true
	for i in 600:
		if k.golpe == KatanaArana.VENDAVAL:
			break
		await _esperar(1)
	await _esperar(30)
	k.apretado = false
	lejos = 0.0
	var desde := seguido.global_position if seguido else Vector3.ZERO
	for i in 150:
		await _esperar(1)
		if seguido:  # lo más lejos que llegó: el escorpión después vuelve caminando
			lejos = maxf(lejos, (seguido.global_position - desde).dot(arana.global_basis.z))


func _premio() -> void:
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(5)
	_ver("sin vencerlo no hay nada", not current_scene.has_node("Almohadon") and not current_scene.has_node("PerchaKuroyama") and not current_scene.has_node("DelantalKuroyama"))
	change_scene_to_file("res://terrarios/pelea_kuroyama.tscn")
	await _esperar(5)
	current_scene.jefe.vida.agotada.emit()
	var texto: String = current_scene.cartel.text
	_ver("vencerlo queda guardado y el cartel nombra las tres cosas", Progreso.vencido("kuroyama") and "abanico" in texto and "cinto" in texto and "delantal" in texto, texto)
	Progreso.vencer("gekko")
	Progreso.poner_farol(true)
	Progreso.olvidar()
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(30)
	arana = current_scene.get_node("Arana")
	arana.controlada = false
	var mueble: SoporteTrofeo = current_scene.get_node("Almohadon")
	_ver("están el abanico con el cinto, y el delantal colgado", mueble._objeto.visible and current_scene.has_node("DelantalKuroyama") and current_scene.has_node("PerchaKuroyama"))
	arana.colocar(mueble.position + Vector3(3, 0, 0))
	await _esperar(10)
	_ver("al lado, se lo pone", mueble.usar())
	await _esperar(80)
	_ver("queda puesto, se saca el farol y el delantal sigue", arana.abanico != null and arana.farol == null and arana.katana.con_abanico and not arana.katana.con_farol and current_scene.has_node("DelantalKuroyama"))
	_ver("queda guardado solo ese", Progreso.abanico_puesto() and not Progreso.farol_puesto())
	arana.llevar_obi(true)
	_ver("ponerse el obi lo saca", arana.abanico == null and not arana.katana.con_abanico)
	arana.llevar_abanico(true)
	_ver("y al revés", arana.obi == null and not arana.katana.con_obi and arana.abanico != null)
	_ver("lo deja en el almohadón", mueble.usar())
	await _esperar(80)
	_ver("y ahí queda", arana.abanico == null and mueble._objeto.visible and not Progreso.abanico_puesto())
	current_scene.queue_free()
	await _esperar(2)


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


func _desviar(cuantos: int) -> void:
	for i in cuantos:
		arana.desvio.desvio.emit(Golpe.new(1.0))


func _soplido() -> void:
	var muneco: Muneco = await _casa()
	var k := arana.katana
	var al_lado := func(d: float) -> void: await _ubicar(muneco.global_position + Vector3(d, 0, 0), Vector3.LEFT)
	_desviar(2)
	_ver("sin el abanico, desviar no junta nada", k.viento == 0)
	arana.llevar_abanico(true)
	_ver("al ponérselo es la katana de siempre", arana.patas.tamano_katana == 1.0 and not arana.abanico._abanico.visible)
	await al_lado.call(2.8)
	k.atacar()
	k.apretado = true
	while k.carga() < 1.0:
		await _esperar(1)
	k.apretado = false
	await _esperar(150)
	_ver("soltado apenas se llena, es el cargado de siempre", golpes.size() == 1 and golpes[0].dano == 60.0, golpes)

	await al_lado.call(7.0)
	k.atacar()
	k.apretado = true
	while k.golpe != KatanaArana.VENDAVAL:
		await _esperar(1)
	await _esperar(60)
	_ver("manteniendo, la katana es el abanico y espera", k.cargando and arana.patas.tamano_katana == 0.0 and arana.abanico._abanico.visible and golpes.is_empty(), arana.patas.tamano_katana)
	k.apretado = false
	await _esperar(150)
	_ver("al soltar, el viento le pega de lejos una sola vez", golpes.size() == 1 and golpes[0].dano == 26.0 and golpes[0].postura == Vendaval.POSTURA.x, golpes)
	_ver("y vuelve a ser la katana", arana.patas.tamano_katana == 1.0 and not arana.abanico._abanico.visible and k.golpe < 0)

	_desviar(5)
	_ver("los desvíos juntan hasta tres", k.viento == 3)
	arana.vida.inmortal = false
	arana.vida.recibir(Golpe.new(1.0))
	await _esperar(90)
	_ver("un golpe de lleno le saca uno", k.viento == 2, k.viento)
	_desviar(1)
	await al_lado.call(7.0)
	await _vendaval()
	_ver("con los tres pega más y gasta el doble de postura", golpes.size() == 1 and golpes[0].dano == snappedf(26.0 * Vendaval.DANO_POR.y, 0.01) and golpes[0].postura == Vendaval.POSTURA.y, golpes)
	_ver("y los gasta", k.viento == 0)
	_desviar(3)
	await _esperar(roundi((KatanaArana.VIENTO_ESPERA - 0.5) * 120.0))
	var quieto := k.viento
	await _esperar(roundi((KatanaArana.VIENTO_SE_VA * 3.0 + 1.0) * 120.0))
	_ver("sin desviar nada, al rato se va", quieto == 3 and k.viento == 0, [quieto, k.viento])

	await al_lado.call(7.0)
	k.atacar()
	k.apretado = true
	while k.golpe != KatanaArana.VENDAVAL:
		await _esperar(1)
	await _esperar(20)
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(5)
	k.apretado = false
	await _esperar(150)
	_ver("un dash lo corta y vuelve la katana", golpes.is_empty() and arana.patas.tamano_katana == 1.0, golpes)
	arana.vida.recibir(Golpe.new(10000.0))
	await _esperar(240)
	_ver("si muere, no queda el abanico en la mano", not arana.abanico._abanico.visible)
	arana.llevar_abanico(false)
	_ver("al sacárselo no queda viento", not k.con_abanico and k.viento == 0 and arana.patas.tamano_katana == 1.0)
	muneco.get_parent().queue_free()
	await process_frame


func _jefes() -> void:
	for jefe: Array in [["escorpion", "Escorpion"], ["sapo", "Sapo"], ["mantis", "Mantis"], ["gekko", "Gekko"], ["serpiente", "Kiyohime"], ["kuroyama", "Kuroyama"]]:
		var e: Node3D = load("res://terrarios/pelea_%s.tscn" % jefe[0]).instantiate()
		root.add_child(e)
		await process_frame
		arana = e.get_node("Arana")
		arana.controlada = false
		arana.vida.inmortal = true
		arana.llevar_abanico(true)
		var j: Node3D = e.get_node(jefe[1])
		j.set("ataca", false)
		j.set("se_mueve", false)
		j.vida.golpeada.connect(_anotar)
		seguido = j
		await _esperar(60)
		var tope: float = j.vida.postura() - 1.0
		if jefe[0] == "kuroyama":  # la suya es el terreno: no tiene de la otra
			await _corre_a_kuroyama(j)
			seguido = null
			e.queue_free()
			await process_frame
			continue
		j.postura.reponer()
		var empujado := 0.0
		for i in 5:
			var lado: Vector3 = (-j.global_position * Vector3(1, 0, 1)).normalized() if (j.global_position * Vector3(1, 0, 1)).length() > 3.0 else Vector3.BACK
			await _ubicar(j.global_position * Vector3(1, 0, 1) + lado * 7.5 + Vector3.UP * arana.global_position.y, -lado)
			var vida: float = j.vida.actual
			var gastada: float = j.postura.gastada
			_desviar(3 if i == 1 else 0)
			await _vendaval()
			if i == 0:
				_ver("%s: le entra una vez, y corta" % jefe[1], golpes.size() == 1 and golpes[0].corta and j.vida.actual < vida, [golpes, vida, j.vida.actual])
				_ver("%s: le gasta la postura" % jefe[1], j.postura.gastada > gastada, [gastada, j.postura.gastada, tope])
			empujado = maxf(empujado, lejos)
		_ver("%s: lo deja al borde y no se la rompe" % jefe[1], j.postura.gastada <= tope + 0.01 and j.postura.gastada > tope - 1.01, [j.postura.gastada, tope])
		print("       corrido hasta ", snappedf(empujado, 0.01))
		if jefe[0] in ["escorpion", "sapo", "mantis"]:
			_ver("%s: lo corre" % jefe[1], empujado > 1.0, empujado)
		seguido = null
		e.queue_free()
		await process_frame


func _corre_a_kuroyama(j: Kuroyama) -> void:
	var corrido: Array[float] = []
	for juntos: int in [0, 3]:
		await _ubicar(j.global_position * Vector3(1, 0, 1) + Vector3(0, arana.global_position.y, 7.5), Vector3.FORWARD)
		var antes := j.global_position
		var vida := j.vida.actual
		_desviar(juntos)
		await _vendaval()
		corrido.append(antes.z - j.global_position.z)
		_ver("Kuroyama: le entra una vez, y corta", golpes.size() == 1 and golpes[0].corta and j.vida.actual < vida, golpes)
	_ver("Kuroyama: lo corre, y el doble con todo el viento", corrido[0] > 0.8 and corrido[1] > corrido[0] * 1.6, corrido)


func _tiros() -> void:
	var muneco: Muneco = await _casa()
	var casa: Node3D = muneco.get_parent()
	arana.llevar_abanico(true)
	muneco.position = Vector3(-14, 0, 12)
	await _ubicar(Vector3(8, arana.global_position.y, 0), Vector3.LEFT)
	arana.vida.inmortal = false
	var tenia := arana.vida.actual
	var en := arana.global_position + Vector3(-7, 1.0, 0)
	var g := Golpe.new(5.0, 1.0, muneco)
	var tiro := TiroKuroyama.tirar(casa, en, arana.global_position + Vector3.UP, g)
	var luna := EfectoHoz.medialuna(casa, en, Vector3.RIGHT)
	_ver("lo que tiran está anotado", tiro.is_in_group("tiros") and luna.is_in_group("tiros"))
	Vendaval.soltar(arana, 26.0, 2.4, 0.0)
	await _esperar(40)
	_ver("el viento se lo lleva", (not is_instance_valid(tiro) or not tiro.is_in_group("tiros")) and (not is_instance_valid(luna) or not luna.is_in_group("tiros")))
	await _esperar(120)
	_ver("y no le pega nada", arana.vida.actual == tenia, [tenia, arana.vida.actual])
	var cria: Node3D = load("res://jefes/escorpion/cria_escorpion.gd").new()
	casa.add_child(cria)
	cria.global_position = arana.global_position + Vector3(-5, 0, 0)
	await _esperar(5)
	var antes := cria.global_position
	Vendaval.soltar(arana, 26.0, 2.4, 0.0)
	await _esperar(60)
	_ver("barre a la cría", not is_instance_valid(cria) or cria.vida.actual <= 0.0 or antes.x - cria.global_position.x > 1.5, [antes, cria.global_position if is_instance_valid(cria) else null])
	casa.queue_free()
	await process_frame
