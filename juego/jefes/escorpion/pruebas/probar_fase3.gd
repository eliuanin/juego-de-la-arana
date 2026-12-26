extends SceneTree
## Lo que lo hace más difícil: veneno que baja a la araña de las paredes, la pinza que se le corta y
## le vuelve a crecer, y la tercera fase con la cola partida en dos látigos y las crías.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_fase3.gd

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var arana: Arana
var esc: CharacterBody3D
var fallas := 0
var golpes := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


## Las distancias de estas pruebas están pensadas con el escorpión del tamaño original: acá crecen con él.
func _a(lejos: float) -> float:
	return Ataques.ARANA + (lejos - Ataques.ARANA) * Ataques.TAMANO


func _acomodar(lejos: float) -> void:
	esc.objetivo = null
	esc.colocar(Vector3.ZERO, 0.0)
	arana.colocar(Vector3(0, 0, _a(lejos)))
	arana.vida.actual = arana.vida.maxima
	await _pasar(60)
	golpes = 0
	esc.objetivo = arana


## Cuántos chorros hubo en un segundo.
func _contar_veneno() -> int:
	var vistos := {}
	for i in 120:
		await physics_frame
		for n in esc.get_parent().get_children():
			if n.get_script() == esc.Veneno:
				vistos[n.get_instance_id()] = true
	return vistos.size()


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(30)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.trepa_caminando = false
	arana.vida.inmortal = true
	esc.ataca = false
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)

	_comprobar(esc.vida.maxima >= 500.0, "tiene más vida: %.0f" % esc.vida.maxima)

	# ---- veneno en la primera fase
	await _acomodar(10.0)
	esc._empezar_escupir()
	_comprobar(await _contar_veneno() == 3, "ya en la primera escupe tres chorros en abanico")
	await _pasar(30)
	_comprobar(golpes == 1, "quieta lejos, el veneno le pega (%d)" % golpes)

	await _acomodar(6.0)
	esc.ataca = true
	esc._espera_veneno = 0.0
	arana.pegada = true
	await _pasar(roundi((esc.VENENO_ARRIBA + esc.VENENO_AVISO) * 120) + 90)
	_comprobar(golpes == 1 and not arana.pegada, "trepada, le escupe veneno, le pega y la despega (%d)" % golpes)
	arana.pegada = false
	esc.ataca = false

	await _acomodar(10.0)
	esc._empezar_escupir()
	await _pasar(roundi((esc.VENENO_AVISO - 0.08) * 120))
	arana.salto.pedir(Vector3.RIGHT)
	await _pasar(120)
	_comprobar(golpes == 0, "un dash justo cuando escupe la salva (%d)" % golpes)

	# ---- segunda fase: se le corta la pinza y le crece otra más grande
	var hijos := e.get_child_count()
	esc.vida.recibir(Golpe.new(esc.vida.maxima * 0.35))
	await _pasar(30)
	_comprobar(esc.fase == 2 and esc.modelo.pinza_derecha < 0.1, "a dos tercios pasa a la segunda y pierde la pinza (%.2f)" % esc.modelo.pinza_derecha)
	_comprobar(e.get_child_count() > hijos, "la pinza cortada queda tirada en el piso")
	_comprobar(not esc._puede("pinzazo") and not esc._puede("tenaza"), "sin pinza no hace pinzazos ni tenazas")
	await _pasar(roundi((esc.PINZA_CRECE + 1.5) * 120))
	_comprobar(esc.modelo.pinza_derecha >= esc.PINZA_NUEVA - 0.01 and esc._puede("pinzazo"), "le brota una nueva más grande (%.2f)" % esc.modelo.pinza_derecha)

	_comprobar(esc.modelo.esqueleto.has_node("PinzaNueva") and esc.modelo.esqueleto.has_node("DedoNuevo"), "la que le brota es la tierna, no la de antes")

	await _acomodar(10.0)
	esc._empezar_escupir()
	var veneno := await _contar_veneno()
	_comprobar(veneno == 3, "en la segunda escupe tres chorros en abanico (%d)" % veneno)

	# ---- tercera fase
	esc.vida.recibir(Golpe.new(esc.vida.maxima * 0.35))
	await _pasar(10)
	_comprobar(esc.fase == 3 and esc.modelo.cola_entera < 0.01 and esc.colas != null, "a un tercio se le parte la cola y le salen dos colas látigo")
	_comprobar(esc.modelo.zonas.all(func(z: Node) -> bool: return z.name != "zona_aguijon"), "el aguijón viejo ya no recibe golpes")
	_comprobar(not esc._puede("aguijonazo") and not esc._puede("coletazo"), "y ya no hace aguijonazos ni coletazos")
	while esc._toca_aire or esc.estado == esc.Estado.AIRE:  # ruge y toma aire: las crías bajan después
		await _pasar(1)
	await _pasar(240)
	_comprobar(esc.crias.size() == esc.CRIAS_AL_EMPEZAR, "le bajan %d crías del lomo" % esc.crias.size())

	# las crías la persiguen y la muerden
	golpes = 0
	esc.objetivo = null
	for c in esc.crias:
		c.objetivo = arana
	arana.colocar(Vector3(0, 0, _a(6.0)))
	await _pasar(540)  # bajan de más lejos que con el tamaño original
	_comprobar(golpes >= 2, "las crías corren hacia ella y la muerden (%d mordidas)" % golpes)
	var peor := 99.0
	for i in esc.crias.size():
		for j in range(i + 1, esc.crias.size()):
			peor = minf(peor, esc.crias[i].global_position.distance_to(esc.crias[j].global_position))
	_comprobar(peor > 1.0, "no se apilan: entre crías hay al menos %.2f" % peor)
	# aguanta un golpe, por más fuerte que sea; con el segundo muere
	var dura: Node3D = esc.crias[-1]
	dura.vida.recibir(Golpe.new(60.0, 2.0, arana))
	_comprobar(not dura.muerta() and dura.vida.actual > 0.0, "una cría aguanta un golpe, aunque sea el más fuerte")
	dura.vida.recibir(Golpe.new(5.0, 1.0, arana))
	_comprobar(dura.muerta(), "  y con el segundo muere")
	# un espadazo de verdad, de frente, le entra; con otro la mata
	var cria: Node3D = esc.crias[0]
	for c in esc.crias:
		c.objetivo = null  # quietas, para apuntarle a una
	await _pasar(90)  # que terminen de frenar
	cria.global_position = Vector3(-8, cria.global_position.y, 8)  # lejos de él y de las otras: ahí no la empuja nadie
	arana.colocar(cria.global_position * Vector3(1, 0, 1) + Vector3(0, 0, -1.6))
	arana.rotation.y = 0.0
	await _pasar(10)
	arana.katana.atacar()
	var crias_antes: Array[Node3D] = esc.crias.duplicate()
	await _pasar(90)
	var tocadas: int = crias_antes.filter(func(c: Node3D) -> bool: return is_instance_valid(c) and c._golpes == 1).size()
	_comprobar(tocadas >= 1 and crias_antes.all(func(c: Node3D) -> bool: return is_instance_valid(c) and (not c.muerta() or c == dura)), "un espadazo no la mata, pero la despide (%d)" % tocadas)
	for c in crias_antes:
		if is_instance_valid(c) and c._golpes == 1:
			cria = c
	arana.colocar(cria.global_position + Vector3(0, 0, -1.6))
	arana.rotation.y = 0.0
	await _pasar(60)
	arana.katana.atacar()
	await _pasar(90)
	var muertas: int = crias_antes.filter(func(c: Node3D) -> bool: return (not is_instance_valid(c) or c.muerta()) and c != dura).size()
	_comprobar(muertas >= 1, "y el segundo espadazo la mata (%d)" % muertas)
	for c in esc.crias:
		c.vida.recibir(Golpe.new(15.0))
	await _pasar(150)

	# latigazos
	await _acomodar(5.5)
	esc.objetivo = arana
	for c in esc.crias:
		c.vida.recibir(Golpe.new(15.0))
	esc.atacar("latigos")
	await _pasar(roundi((esc._cuando_pega(1) + 0.5) * 120))
	_comprobar(golpes >= 1, "quieta enfrente, el latigazo le pega (%d)" % golpes)
	var p0: Vector3 = esc.colas.punta(0)
	_comprobar(p0.is_finite() and p0.distance_to(esc.global_position) < 12.0 * Ataques.TAMANO, "las colas látigo quedan pegadas al escorpión")

	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
