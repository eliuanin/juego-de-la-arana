extends SceneTree
## La marca y los cascotes que dejan los golpes fuertes de los jefes contra el piso (combate/piso_roto.gd).
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_piso_roto.gd

var fallas := 0
var escena: Node3D
var arana: Arana


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _abrir(jefe: String) -> Node3D:
	if escena:
		escena.free()
	escena = load("res://terrarios/pelea_%s.tscn" % jefe).instantiate()
	root.add_child(escena)
	arana = escena.get_node("Arana")
	arana.controlada = false
	await _pasar(30)
	arana.vida.inmortal = true
	return escena.get_node(jefe.capitalize())


## Las marcas más cerca que esto de un lugar.
func _marcas(donde: Vector3, cerca: float) -> int:
	return PisoRoto._marcas.filter(func(m: PisoRoto) -> bool: return m.global_position.distance_to(donde) < cerca).size()


func _probar() -> void:
	var esc := await _abrir("escorpion")
	esc.ataca = false
	esc.colocar(Vector3.ZERO, 0.0)
	arana.colocar(Vector3(0, 0, 9))
	await _pasar(60)
	esc.atacar("aguijonazo")
	await _pasar(200)
	_comprobar(PisoRoto.cuantas() == 1, "el aguijonazo del escorpión deja su marca (%d)" % PisoRoto.cuantas())
	esc._descansar()
	esc.fase = 2
	esc.objetivo = arana
	esc._empezar_enterrar()
	await _pasar(roundi((esc.ENTERRAR_BAJA + esc.ENTERRAR_AVISO * 0.5) * 120))
	_comprobar(PisoRoto.cuantas() == 2 and esc._grieta.visible, "al enterrar la cola queda el agujero, y el aviso se ve")
	await _pasar(roundi(esc.ENTERRAR_AVISO * 0.5 * 120) + 10)
	_comprobar(_marcas(esc._donde_sale, 0.2) == 1 and not esc._grieta.visible, "el aguijón que sale del piso lo revienta")
	var marca: PisoRoto = PisoRoto._marcas[-1]
	_comprobar(marca.find_children("*", "CollisionObject3D", true, false).is_empty() and marca._marca.global_position.y < 0.08, "es solo dibujo: plana y sin choque")
	esc._terminar_enterrar()
	esc._descansar()
	esc.objetivo = null
	await _pasar(roundi((PisoRoto.QUEDA + PisoRoto.SE_BORRA) * 120) + 20)
	_comprobar(PisoRoto.cuantas() == 0 and not is_instance_valid(marca), "a los pocos segundos se borra sola")
	for i in PisoRoto.MAXIMO + 5:
		PisoRoto.golpear(escena, Vector3(i - 7, 0, 6), 1.5)
	await _pasar(2)
	_comprobar(PisoRoto.cuantas() == PisoRoto.MAXIMO, "nunca hay más de %d" % PisoRoto.MAXIMO)
	_comprobar(escena.get_node("Arena").suelo_en(Vector3.ZERO) == &"arena" if escena.has_node("Arena") else true, "el piso del escorpión es arena")

	var sapo := await _abrir("sapo")
	_comprobar(PisoRoto.cuantas() == 0, "al cambiar de pelea no queda ninguna")
	sapo._cae_en = sapo.global_position
	sapo._caer()
	await _pasar(3)
	_comprobar(_marcas(sapo.global_position, 0.6) == 1, "el sapo raja el piso al caer del salto")
	var jardin: Terrario = get_first_node_in_group("terrario")
	_comprobar(jardin.suelo_en(Vector3(28, 0, -3.6)) == &"agua", "sabe dónde está el estanque")
	var antes := PisoRoto.cuantas()
	PisoRoto.golpear(escena, Vector3(28, 0, -3.6), 2.0)
	_comprobar(PisoRoto.cuantas() == antes, "y en el agua no quedan grietas, solo salpica")

	await _abrir("mantis")
	arana.colocar(Vector3(0, 0, 6))
	EfectoHoz.del_piso(escena, Vector3(0, 0, 6))
	await _pasar(roundi(EfectoHoz.AVISA * 120) - 6)
	_comprobar(PisoRoto.cuantas() == 0, "las hoces de la mantis avisan antes de romper")
	await _pasar(12)
	_comprobar(_marcas(Vector3(0, 0, 6), 0.3) == 1, "y al salir rajan el tatami")
	var tatami: Terrario = get_first_node_in_group("terrario")
	_comprobar(tatami.suelo_en(Vector3.ZERO) == &"tatami" and tatami.suelo_en(Vector3(19.5, 0, 0)) == &"agua" and tatami.suelo_en(Vector3(23, 0, 0)) == &"musgo", "distingue tatami, río y musgo")
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	escena.free()
	quit(mini(fallas, 1))
