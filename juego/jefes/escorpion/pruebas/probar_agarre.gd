extends SceneTree
## La tenaza que entra agarra y tira a la araña, y el escorpión se cubre si le pegan de más.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_agarre.gd -- [agarre|cubierto]

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var escena: Node3D
var arana: Arana
var esc: CharacterBody3D
var golpes: Array[float] = []
var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _probar() -> void:
	var partes := OS.get_cmdline_user_args()
	for parte: String in ["agarre", "cubierto"]:
		if partes.is_empty() or parte in partes:
			escena = load("res://terrarios/pelea_escorpion.tscn").instantiate()
			root.add_child(escena)
			await _pasar(30)
			arana = escena.get_node("Arana")
			esc = escena.get_node("Escorpion")
			arana.controlada = false
			esc.ataca = false
			arana.vida.golpeada.connect(func(g: Golpe) -> void: golpes.append(g.dano))
			await call("_" + parte)
			escena.free()
			Engine.time_scale = 1.0
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _armar(donde: Vector3, angulo: float, lejos: float) -> void:
	esc.ataca = false
	esc.objetivo = null
	esc.colocar(donde, angulo)
	esc._espera_cubrir = 0.0
	esc.vida.actual = esc.vida.maxima
	arana.direccion = Vector2.ZERO
	arana.vida.actual = arana.vida.maxima
	for i in 2:
		arana.colocar(esc.global_position + esc.global_basis.z * lejos)
		arana.rotation.y = angulo + PI
		if i == 0: await _pasar(130)
	golpes.clear()
	esc.objetivo = arana
	esc._pausa = 99.0


func _agarre() -> void:
	var medio := Terrario.INTERIOR.get_center()
	var fin := Terrario.INTERIOR.end
	for c: Array in [["en el medio", Vector3.ZERO, 0.0], ["contra el fondo", Vector3(0, 0, fin.z - 9.0), 0.0], ["contra el frente", Vector3(0, 0, -fin.z + 9.0), PI],
			["contra el costado", Vector3(fin.x - 9.0, 0, 0), PI / 2.0], ["en un rincón", Vector3(-fin.x + 14.0, 0, fin.z - 11.0), -PI * 0.25]]:
		await _armar(c[1], c[2], 6.5)
		esc.atacar("tenaza")
		var alto := 0.0
		var desde := Vector3.ZERO
		var mordida := false
		var n := 0
		while n < 120 * 5 and (esc.estado in [esc.Estado.ATACANDO, esc.Estado.AGARRANDO] or arana.en_aire):
			await _pasar(1)
			n += 1
			if arana.agarrada:
				alto = maxf(alto, arana.global_position.y)
				desde = arana.global_position
				if alto > 2.0 and not mordida:
					mordida = true
					arana.vida.recibir(Golpe.new(7.0, 0.5, null))
		var lejos := Vector2(arana.global_position.x - esc.global_position.x, arana.global_position.z - esc.global_position.z).length()
		_comprobar(golpes == [Ataques.LISTA.tenaza.dano] and mordida, "%s: la agarra, saca %s y mientras tanto nadie más le pega" % [c[0], golpes])
		_comprobar(alto > 2.5 and lejos > 10.0, "  la levanta a %.1f y la tira: queda a %.1f del escorpión" % [alto, lejos])
		_comprobar(not arana.en_aire and arana.global_position.y < 0.6 and Terrario.INTERIOR.grow(0.1).has_point(arana.global_position + Vector3.UP * 0.5), "  cae al piso, adentro del terrario")
		var antes := arana.global_position
		arana.direccion = Vector2(medio.x - antes.x, medio.z - antes.z).normalized()
		await _pasar(120)
		_comprobar(arana.global_position.distance_to(antes) > 1.5 and arana.get_collision_exceptions().is_empty(), "  y después camina normal")
	await _armar(Vector3.ZERO, 0.0, 6.5)
	esc.atacar("tenaza")
	while not arana.agarrada: await _pasar(1)
	await _pasar(30)
	esc.vida.recibir(Golpe.new(9999.0))
	await _pasar(120)
	_comprobar(not arana.agarrada and not arana.en_aire, "si lo vencen con ella en las pinzas, la suelta")


## Un corte de la katana, sin depender de llegar a tiempo con el combo.
func _corte(dano := 10.0) -> Golpe:
	var g := Golpe.new(dano, 1.0, arana)
	esc.vida.recibir(g)
	return g


func _cubierto() -> void:
	await _armar(Vector3.ZERO, 0.0, 6.5)
	esc.ataca = true
	for i in Ataques.HARTO_CORTES - 1:
		_corte()
		await _pasar(40)
	await _pasar(60)
	_comprobar(esc.estado != esc.Estado.CUBIERTO, "con %d cortes todavía no se cubre" % (Ataques.HARTO_CORTES - 1))
	_corte()
	await _pasar(3)
	_comprobar(esc.estado == esc.Estado.CUBIERTO, "con %d se cubre" % Ataques.HARTO_CORTES)
	await _pasar(20)
	var antes: float = esc.vida.actual
	var g := _corte()
	_comprobar(esc.vida.actual == antes and g.resultado == Golpe.Resultado.DESVIADO, "de frente el corte le rebota")
	var n := 0
	while esc.ataque == "" and n < 240:
		await _pasar(1)
		n += 1
	_comprobar(esc.ataque == "aguijonazo" and n < 40, "y contesta con %s a los %.2f s" % [esc.ataque, n / 120.0])
	while esc.ataque: await _pasar(1)
	for i in Ataques.HARTO_CORTES + 1:
		_corte()
		await _pasar(10)
	_comprobar(esc.estado != esc.Estado.CUBIERTO, "no se cubre otra vez enseguida")

	await _armar(Vector3.ZERO, 0.0, 6.5)
	esc.ataca = true
	esc._empezar_cubierto()
	await _pasar(20)
	arana.colocar(Vector3(0, 0, -8.0))
	antes = esc.vida.actual
	_corte()
	_comprobar(esc.vida.actual < antes, "por atrás los cortes le entran")
	while esc.estado == esc.Estado.CUBIERTO: await _pasar(1)
	_comprobar(esc.ataque in ["coletazo", "aguijonazo"], "  y contesta con %s" % esc.ataque)

	await _armar(Vector3.ZERO, 0.0, 6.5)
	esc.ataca = true
	esc.estado = esc.Estado.ATACANDO
	esc.atacar("pinzazo")
	for i in esc.vida.postura():
		esc.al_ser_desviado(Golpe.new(1.0, 1.0, esc))
	for i in Ataques.HARTO_CORTES + 1:
		_corte()
		await _pasar(20)
	while esc.estado == esc.Estado.DESVIADO: await _pasar(1)
	await _pasar(3)
	_comprobar(esc.estado != esc.Estado.CUBIERTO, "los cortes de cuando pierde la postura son gratis")

	# de verdad, con la katana y todo el combo
	await _armar(Vector3.ZERO, 0.0, 6.0)
	esc.ataca = true
	esc._pausa = 99.0
	var se_cubrio := false
	for i in 120 * 6:
		arana.katana.atacar()
		arana.estamina.llenar()
		await _pasar(1)
		se_cubrio = se_cubrio or esc.estado == esc.Estado.CUBIERTO
	_comprobar(se_cubrio, "pegándole sin parar con la katana, se cubre")

	esc._fase_dos()
	esc._fase_tres()
	await _pasar(120 * 6)
	await _armar(Vector3.ZERO, 0.0, 6.5)
	esc.modelo.pinza_derecha = 1.0
	esc.ataca = true
	esc._empezar_cubierto()
	while esc.estado == esc.Estado.CUBIERTO: await _pasar(1)
	_comprobar(esc.estado == esc.Estado.LATIGANDO, "sin aguijón contesta con los látigos")
