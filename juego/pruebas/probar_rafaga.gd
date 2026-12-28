extends SceneTree
## Las garras de la mantis: se ganan, se ponen y se dejan en el terrario, y con ellas el cargado que se sigue apretando se
## vuelve una ráfaga de cuatro cortes.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_rafaga.gd -- [premio|rafaga|jefes]

const ARCHIVO := "user://progreso_rafaga.cfg"
const DANOS := [18.0, 18.0, 20.0, 34.0]

var arana: Arana
var golpes: Array[Golpe] = []
var fallas := 0
var peor_brazo := 0.0


func _initialize() -> void:
	Vida.variar = false  # se cuenta el daño exacto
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


func _probar() -> void:
	Progreso.archivo = ARCHIVO
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	var partes := OS.get_cmdline_user_args()
	if partes.is_empty() or "premio" in partes:
		await _premio()
	if partes.is_empty() or "rafaga" in partes:
		await _rafaga()
	if partes.is_empty() or "jefes" in partes:
		await _jefes()
	DirAccess.remove_absolute(ARCHIVO)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _premio() -> void:
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(5)
	_ver("sin vencerla no hay nada", not current_scene.has_node("Tatami") and not current_scene.has_node("PerchaMantis") and not current_scene.has_node("BrazosMantis"))
	change_scene_to_file("res://terrarios/pelea_mantis.tscn")
	await _esperar(5)
	current_scene.jefe.vida.agotada.emit()
	_ver("vencerla queda guardado y el cartel nombra las garras y los brazos", Progreso.vencido("mantis") and "garras" in current_scene.cartel.text and "brazos" in current_scene.cartel.text, current_scene.cartel.text)
	Progreso.vencer("escorpion")
	Progreso.vencer("sapo")
	Progreso.poner_sombrero(true)
	Progreso.olvidar()
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(30)
	arana = current_scene.get_node("Arana")
	arana.controlada = false
	var tatami: SoporteTrofeo = current_scene.get_node("Tatami")
	_ver("están las garras y los dos brazos", tatami._objeto.visible and current_scene.get_node("BrazosMantis").find_children("brazos", "MeshInstance3D", true, false).size() == 1)
	_ver("los brazos cuelgan atrás de las garras", current_scene.get_node("BrazosMantis").position.z < tatami.position.z - 2.0)
	_ver("arranca con el sombrero", arana.sombrero != null and arana.garras == null)
	_ver("de lejos no se la pone", not tatami.usar())
	arana.colocar(tatami.position + Vector3(0, 0, 3))
	await _esperar(10)
	_ver("al lado, sí", tatami.usar())
	await _esperar(80)
	_ver("queda puesta y se saca el sombrero", arana.garras != null and arana.sombrero == null and arana.katana.con_garras and not arana.katana.venenosa)
	_ver("queda guardada solo esa", Progreso.garras_puestas() and not Progreso.sombrero_puesto() and not Progreso.tambor_puesto())
	arana.llevar_tambor(true)
	_ver("ponerse el tambor la saca", arana.garras == null and not arana.katana.con_garras)
	arana.llevar_garras(true)
	_ver("y al revés", arana.tambor == null and not arana.katana.con_tambor)
	_ver("la deja en el tatami", tatami.usar())
	await _esperar(80)
	_ver("y ahí queda", arana.garras == null and tatami._objeto.visible and not Progreso.garras_puestas())
	current_scene.queue_free()  # la parte que sigue arma su propia casa
	await _esperar(2)


func _rafaga() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	arana.controlada = false
	var muneco: Muneco = casa.get_node("Muneco")
	muneco.palo.activo = false
	muneco.vida.golpeada.connect(_anotar)
	var k := arana.katana
	var lado := Vector3(2.8, 0, 0)

	await _ubicar(muneco, lado)
	await _apretar(260)
	await _esperar(130)
	_ver("sin garras, un solo golpe", _danos() == [60.0], _danos())

	arana.llevar_garras(true)
	await _ubicar(muneco, lado)
	await _apretar(150)
	await _esperar(130)
	_ver("con garras, soltado apenas se llena es el cargado de siempre", _danos() == [60.0], _danos())

	await _ubicar(muneco, lado)
	k.atacar()
	k.apretado = true
	await _esperar(260)
	_ver("aguantado un poco más, se arma la ráfaga y las garras crecen a más del doble", k.cargando and k.en_rafaga() and arana.garras.tamano() > GarrasArana.CHICAS * 2.0)
	_ver("y gasta lo mismo", absf(arana.estamina.actual - 75.0) < 1.0, arana.estamina.actual)
	k.apretado = false
	var cuando: Array[float] = []
	for i in 160:
		await _esperar(1)
		if golpes.size() > cuando.size():
			cuando.append(snappedf(i / 120.0, 0.01))
	_ver("pega cuatro veces seguidas", _danos() == DANOS, [_danos(), cuando])
	_ver("en menos de un segundo y medio", cuando.size() == 4 and cuando[3] - cuando[0] < 1.5, cuando)
	await _esperar(110)
	_ver("termina sola y no queda nada cargado", not k.atacando() and not k.aura.encendida() and k.carga_de_veneno() == 0.0 and not k.filo.fantasma)
	await _esperar(60)
	_ver("y las garras vuelven a ser chicas", is_equal_approx(arana.garras.tamano(), GarrasArana.CHICAS), arana.garras.tamano())
	await _ubicar(muneco, lado)
	k.atacar()
	await _esperar(110)
	_ver("el corte común que sigue es el de siempre", _danos() == [12.0], _danos())

	# soltada justo cuando se arma
	await _ubicar(muneco, lado)
	k.atacar()
	k.apretado = true
	while not k.en_rafaga():
		await _esperar(1)
	k.apretado = false
	await _esperar(200)
	_ver("soltada justo cuando se arma, también salen los cuatro", _danos() == DANOS, _danos())

	# se puede cortar por la mitad con un dash
	await _ubicar(muneco, lado)
	await _apretar(260)
	while golpes.size() < 2:
		await _esperar(1)
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(150)
	_ver("un dash la corta por la mitad", golpes.size() < 4 and not k.atacando(), golpes.size())

	arana.llevar_garras(false)
	_ver("al sacársela se pierde", not k.con_garras)
	_ver("las manos no se sueltan de la katana", peor_brazo <= 1.0, peor_brazo)
	casa.queue_free()
	await process_frame


func _jefes() -> void:
	for jefe: Array in [["pelea_escorpion", "Escorpion", 5.0], ["pelea_sapo", "Sapo", 5.0], ["pelea_mantis", "Mantis", 3.0]]:
		var e: Node3D = load("res://terrarios/%s.tscn" % jefe[0]).instantiate()
		root.add_child(e)
		await process_frame
		arana = e.get_node("Arana")
		arana.controlada = false
		arana.llevar_garras(true)
		var j: Node3D = e.get_node(jefe[1])
		j.set("ataca", false)
		j.set("se_mueve", false)
		j.vida.golpeada.connect(_anotar)
		await _esperar(60)
		await _ubicar(j, Vector3(jefe[2], 0, 0))
		await _apretar(250)
		arana.global_position = j.global_position + j.global_basis.z.normalized() * float(jefe[2])
		arana.rotation.y = j.global_rotation.y + PI
		await _esperar(160)
		_ver("%s: le entran los cuatro" % jefe[1], _danos() == DANOS, _danos())
		e.queue_free()
		await process_frame
