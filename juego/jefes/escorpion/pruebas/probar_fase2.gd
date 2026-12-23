extends SceneTree
## La segunda fase del escorpión: a mitad de vida pierde el sombrero, se apura y entierra la cola.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_fase2.gd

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


## Pone a los dos quietos, la araña a esta distancia adelante, y arranca la cola enterrada.
func _enterrar(lejos: float) -> void:
	esc.objetivo = null
	esc.colocar(Vector3.ZERO, 0.0)
	arana.colocar(Vector3(0, 0, _a(lejos)))
	arana.vida.actual = arana.vida.maxima
	await _pasar(120)
	golpes = 0
	esc.objetivo = arana
	esc._empezar_enterrar()


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(30)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.vida.inmortal = true
	esc.ataca = false
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)
	var velocidad: float = esc.velocidad

	_comprobar(esc.fase == 1 and esc.modelo.sombrero_nodo.is_inside_tree(), "empieza con el sombrero puesto")
	esc.vida.recibir(Golpe.new(esc.vida.maxima * 0.49))
	await _pasar(10)
	esc.vida.recibir(Golpe.new(esc.vida.maxima * 0.02))
	await _pasar(120)
	var sombrero: Node3D = esc.modelo.sombrero_nodo
	_comprobar(esc.fase == 2, "a mitad de vida pasa a la segunda fase")
	_comprobar(is_instance_valid(sombrero) and not esc.modelo.esqueleto.is_ancestor_of(sombrero) and sombrero.global_position.y < 0.6, "se le cae el sombrero al piso")
	_comprobar(esc.velocidad > velocidad, "y camina más rápido (%.1f)" % esc.velocidad)

	# quieta encima de la grieta: el aguijón la alcanza
	await _enterrar(6.0)
	await _pasar(roundi((esc.ENTERRAR_BAJA + esc.ENTERRAR_AVISO * 0.5) * 120))
	var grieta: MeshInstance3D = esc._grieta
	_comprobar(grieta != null and Vector2(grieta.global_position.x, grieta.global_position.z).distance_to(Vector2(0, _a(6.0))) < 0.3, "aparece la grieta debajo de la araña")
	await _pasar(roundi(esc.ENTERRAR_AVISO * 0.5 * 120) + 10)
	_comprobar(golpes == 1, "quieta, el aguijón sale del piso y le pega (%d)" % golpes)
	# trabado: los cortes le entran y no se encoge
	var antes: float = esc.vida.actual
	esc._sin_reaccion = 0.0
	esc.vida.recibir(Golpe.new(5.0, 1.0, arana))
	_comprobar(esc.estado == esc.Estado.ENTERRANDO and esc.vida.actual < antes, "con la cola clavada recibe cortes sin encogerse")
	await _pasar(400)
	_comprobar(esc.estado != esc.Estado.ENTERRANDO and esc._grieta == null and esc._pua == null and esc.modelo.enterrada == 0.0, "después saca la cola y sigue")

	# un dash durante el aviso la salva
	await _enterrar(6.0)
	await _pasar(roundi((esc.ENTERRAR_BAJA + 0.1) * 120))
	arana.salto.pedir(Vector3.RIGHT)
	await _pasar(30)
	arana.salto.pedir(Vector3.RIGHT)
	await _pasar(400)
	_comprobar(golpes == 0, "con dos dash al costado durante el aviso se salva (%d)" % golpes)

	# pegada a la pared no la alcanza, y ni lo intenta
	await _enterrar(6.0)
	await _pasar(roundi((esc.ENTERRAR_BAJA + 0.1) * 120))
	arana.pegada = true
	await _pasar(400)
	_comprobar(golpes == 0, "pegada a una pared, el aguijón no la alcanza")
	esc.objetivo = arana
	esc._espera_enterrar = 0.0
	esc._arriba = esc._esta_arriba()
	_comprobar(not esc._quiere_enterrar(), "y con la araña pegada no elige enterrar la cola")
	arana.pegada = false

	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
