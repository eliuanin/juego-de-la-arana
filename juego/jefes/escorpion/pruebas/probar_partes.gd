extends SceneTree
## La araña le corta la pinza y la cola a golpes: pasa de fase antes, con bastante vida, y queda abierto un rato. Si le
## pega en otro lado se le caen solas al llegar a esa vida, y ahí no queda abierto.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_partes.gd

var arana: Arana
var esc: CharacterBody3D
var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _golpear(zona: String, dano: float) -> void:
	var g := Golpe.new(dano, 1.0, arana)
	for z: ZonaGolpeable in esc.modelo.zonas:
		if z.name == zona:
			g.zona = z
			g.punto = z.global_position
	esc.vida.recibir(g)


func _armar() -> Node3D:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(30)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.trepa_caminando = false
	arana.vida.inmortal = true
	esc.ataca = false
	return e


func _cuanto_abierto() -> float:
	var n := 0
	while esc.estado == esc.Estado.DESVIADO and n < 1200:
		await _pasar(1)
		n += 1
	return n / 120.0


func _probar() -> void:
	var e := await _armar()
	# un corte de verdad sabe en qué parte entró
	esc.colocar(Vector3.ZERO, 0.0)
	esc.objetivo = null
	arana.colocar(Vector3(0, 0, 6.5))
	arana.rotation.y = PI
	await _pasar(60)
	var zona := [""]
	var mirar := func(g: Golpe) -> void: zona[0] = str(g.zona.name) if g.zona else ""
	esc.vida.golpeada.connect(mirar)
	arana.katana.atacar()
	await _pasar(80)
	_comprobar(zona[0].begins_with("zona_"), "el corte dice dónde entró (%s)" % zona[0])
	esc.vida.golpeada.disconnect(mirar)
	esc._dano_parte = 0.0

	var aguanta: Array = esc.PARTE_AGUANTA
	_golpear("zona_pinza_R", aguanta[0] - 1.0)
	_golpear("zona_cuerpo", 20.0)
	_comprobar(esc.fase == 1, "con un poco menos la pinza sigue")
	_golpear("zona_pinza_R", 5.0)
	_comprobar(esc.fase == 2 and esc.modelo.pinza_derecha < 0.1 and esc.vida.actual > esc.vida.maxima * esc.FASE2_DESDE, "a golpes se la corta antes (vida %.0f de %.0f)" % [esc.vida.actual, esc.vida.maxima])
	_comprobar(esc.estado == esc.Estado.DESVIADO and not esc.se_remata(), "  queda abierto, sin remate en el lomo")
	var abierto := await _cuanto_abierto()
	_comprobar(absf(abierto - esc.PARTE_ABRE) < 0.05, "  durante %.2f s" % abierto)
	_golpear("zona_pinza_L", 100.0)
	_comprobar(esc.fase == 2, "en la segunda la pinza no cuenta")
	for i in 4:
		_golpear("zona_cola3", aguanta[1] / 4.0)
	_comprobar(esc.fase == 3 and esc.colas != null and esc.vida.actual > esc.vida.maxima * esc.FASE3_DESDE and esc.estado == esc.Estado.DESVIADO, "la cola también, y queda abierto (vida %.0f)" % esc.vida.actual)
	await _cuanto_abierto()
	_golpear("zona_cuerpo", 9999.0)
	await _pasar(30)
	_comprobar(esc.estado == esc.Estado.MUERTO, "y se lo puede vencer")
	e.free()

	e = await _armar()
	_golpear("zona_cuerpo", esc.vida.maxima * 0.35)
	_comprobar(esc.fase == 2 and esc.estado != esc.Estado.DESVIADO, "pegándole en otro lado cambia por la vida, sin quedar abierto")
	_golpear("zona_cuerpo", esc.vida.maxima * 0.33)
	_comprobar(esc.fase == 3 and esc.estado != esc.Estado.DESVIADO, "  y la cola igual")
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
