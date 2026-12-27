extends SceneTree
## La telaraña sube a la araña a lo que toca de costado, y el corte en el aire espera hasta llegar.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_alturas.gd

var arana: Arana
var fallas := 0
var dano := 0.0
var toques := 0


## Dónde se camina arriba de la rama.
const ALTO_RAMA := 15.0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


func _anotar(g: Golpe) -> void:
	dano += g.dano
	toques += 1


func _colocar(lugar: Vector3, mirando := Vector3.ZERO) -> void:
	arana.katana.cancelar()
	arana.colocar(lugar)
	arana.direccion = Vector2.ZERO
	if mirando != Vector3.ZERO:
		arana.rotation.y = atan2(mirando.x, mirando.z)
	dano = 0.0
	toques = 0
	await _esperar(0.1)


var pegada := false


func _tirar(desde: Vector3, meta: Vector3) -> void:
	await _colocar(desde)
	await _esperar(0.6)
	arana.tirar_telarana(meta)
	await _esperar(2.0)
	pegada = arana.pegada
	if pegada:  # en paredes altas se queda pegada: se suelta para ver dónde cae
		arana.soltarse()
		await _esperar(1.5)


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	arana = e.get_node("Arana")
	arana.controlada = false
	var esc: Node3D = e.get_node("Escorpion")
	esc.set_physics_process(false)
	esc.position = Vector3(0, 0, 9)
	esc.rotation.y = PI / 2.0
	var modelo := e.get_node("Terrario/Modelo")

	# el borde de cada saliente
	for grupo: String in ["Izquierda", "Derecha", "Frente", "Fondo"]:
		var afuera: Vector3 = {"Izquierda": Vector3.LEFT, "Derecha": Vector3.RIGHT, "Frente": Vector3.BACK, "Fondo": Vector3.FORWARD}[grupo]
		for s: Node3D in modelo.get_node("Salientes" + grupo).get_children():
			var techo: float = e.get_node("Terrario").techo_de(s)
			var salida := s.global_position - afuera * 8.0
			salida.y = 0.0
			var borde := s.global_position - afuera * 1.35
			if s.name == "Alto":  # la rama se apoya en una punta: se apunta a la otra
				salida.z += signf(s.global_position.z) * 6.0
				borde.z += signf(s.global_position.z) * 2.0
			if s.name == "CuevaTecho":  # de frente lo tapa el portal: desde el saliente de al lado
				salida = Vector3(9.5, 2.8, -19.4)
				borde = Vector3(5.0, 5.7, -19.0)
			if grupo == "Izquierda" and s.name == "Cima":  # de frente hay un farol
				salida.z -= 3.0
			await _tirar(salida, borde)
			_comprobar(not arana.en_aire and absf(arana.global_position.y - techo) < (0.9 if s.name == "CuevaTecho" else 0.3), "sube al borde de %s/%s: %s" % [grupo, s.name, arana.global_position])
	for x: float in [-6.0, 0.0, 6.0]:
		for lado: float in [-1.0, 1.0]:
			await _tirar(Vector3(x, 0, 6.5 * lado), Vector3(x, 14.6, -x * 0.104 + 1.45 * lado))
			_comprobar(absf(arana.global_position.y - ALTO_RAMA) < 0.3, "sube a la rama: %s" % arana.global_position)
	await _tirar(Vector3(14, 0, -13), Vector3(22, 5.4, -18))
	_comprobar(pegada, "en una roca sin lugar arriba, se queda pegada al costado: %s" % arana.global_position)
	_comprobar(arana.global_position.y < 2.8 and not arana.en_aire, "y al soltarse cae al pie: %s" % arana.global_position)
	await _tirar(Vector3(15, 0, 13), Vector3(26, 5.0, 11.2))
	_comprobar(pegada, "contra la pared lisa se queda pegada")
	_comprobar(arana.global_position.y < 3.0 and Terrario.INTERIOR.grow(0.2).has_point(arana.global_position), "contra la pared lisa no se sale: %s" % arana.global_position)

	# corte cayendo de la rama sobre el escorpión
	esc.position = Vector3(3, 0, -4.5)
	for v: Vida in esc.find_children("*", "Vida", true, false):
		v.golpeada.connect(_anotar)
	await _esperar(0.2)
	await _colocar(Vector3(3, ALTO_RAMA, -0.45), Vector3.FORWARD)
	arana.direccion = Vector2(0, -1)
	for i in 240:
		await physics_frame
		if arana.en_aire:
			break
	_comprobar(arana.en_aire, "al pasarse del borde de la rama, cae")
	arana.direccion = Vector2.ZERO
	arana.katana.atacar()
	await _esperar(2.5)
	_comprobar(toques == 1 and not arana.en_aire, "y si ataca, le pega al de abajo (%d)" % toques)
	# parada justo en el borde, sin moverse
	await _colocar(Vector3(8, ALTO_RAMA, -2.48))
	await _esperar(2.5)
	_comprobar(not arana.en_aire and arana.global_position.y < 0.1, "en el borde no queda trabada: %s" % arana.global_position)
	_comprobar(absf(arana.global_position.x - 8.0) < 3.0, "y cae ahí cerca")
	await _colocar(Vector3(8, ALTO_RAMA, -1.58))
	arana.salto.pedir(Vector3.FORWARD)
	await _esperar(0.25)
	_comprobar(arana.en_aire and arana.global_position.y > 3.0, "el dash desde la rama la deja cayendo (altura %.1f)" % arana.global_position.y)
	await _esperar(1.5)
	await _colocar(Vector3(14, ALTO_RAMA, -2.1), Vector3.FORWARD)
	arana.direccion = Vector2(0, -1)
	arana.salto.pedir()
	await _esperar(0.25)
	arana.katana.atacar()
	await _esperar(0.35)
	_comprobar(arana.katana.golpe == KatanaArana.CLAVADA and arana.katana.en_corte() and toques == 0, "cayendo de alto clava en seguida y baja clavando (altura %.1f, golpe %d, toques %d)" % [arana.global_position.y, arana.katana.golpe, toques])
	await _esperar(1.0)
	# y ahora con el escorpión abajo
	await _colocar(Vector3(3, ALTO_RAMA, -0.24), Vector3.FORWARD)
	arana.direccion = Vector2(0, -1)
	arana.salto.pedir()
	await _esperar(0.25)
	arana.katana.atacar()
	await _esperar(2.6)
	_comprobar(toques == 1 and dano > 15.0, "cae sobre el escorpión y le pega una vez, más fuerte por la altura (%d, %.0f de daño)" % [toques, dano])
	var desde_rama := dano
	_comprobar(not arana.en_aire and not arana.katana.atacando(), "y queda libre en el piso")
	# más alto, más fuerte, con un tope
	var por_altura := {}
	for alto: float in [3.5, 7.4]:
		await _colocar(Vector3(3, alto, -4.5), Vector3.FORWARD)
		esc.vida.actual = esc.vida.maxima
		dano = 0.0
		toques = 0
		arana.katana.atacar()
		await _esperar(3.0)
		por_altura[alto] = dano
	print("  dato: daño cayendo desde la rama %.0f, por altura %s" % [desde_rama, por_altura])
	_comprobar(por_altura[3.5] > 0.0 and por_altura[3.5] < por_altura[7.4], "desde más alto, el corte cayendo pega más (%.0f y %.0f)" % [por_altura[3.5], por_altura[7.4]])
	_comprobar(desde_rama <= 15.0 * Arana.TOPE_CAIDA + 0.1 and por_altura[7.4] <= 15.0 * Arana.TOPE_CAIDA + 0.1, "con un tope (%.0f)" % maxf(desde_rama, por_altura[7.4]))

	# salto común con corte, sin nadie cerca
	await _colocar(Vector3(10, 0, 3))
	await _esperar(0.6)
	var libre := await _medir(false)
	await _colocar(Vector3(10, 0, 3))
	await _esperar(0.6)
	var cortando := await _medir(true)
	_comprobar(absf(libre[0] - cortando[0]) < 0.02 and absf(libre[1] - cortando[1]) < 0.02, "atacar no cambia el salto (%.2f y %.2f de alto, %.2f y %.2f s)" % [libre[0], cortando[0], libre[1], cortando[1]])
	_comprobar(cortando[2] < 0.15, "el corte sale al caer (%.2f s de diferencia)" % cortando[2])
	await _esperar(1.0)
	arana.katana.atacar()
	await _esperar(0.05)
	_comprobar(KatanaArana.COMBOS.any(func(c: Array) -> bool: return c[0] == arana.katana.golpe), "en el piso empieza por el primer corte de un combo")

	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit(mini(fallas, 1))


## [altura, tiempo en el aire, segundos entre el corte y el piso]
func _medir(con_corte: bool) -> Array:
	var alto := 0.0
	var t := 0.0
	var corte := [-1.0]
	arana.salto.pedir()
	await physics_frame
	await physics_frame
	while arana.en_aire:
		if con_corte and is_equal_approx(t, 12.0 / 120):
			arana.katana.atacar()
		alto = maxf(alto, arana.global_position.y)
		t += 1.0 / 120
		if arana.katana.en_corte() and corte[0] < 0.0:
			corte[0] = t
		await physics_frame
	return [alto, t, absf(t - corte[0]) if corte[0] >= 0.0 else 0.0]
