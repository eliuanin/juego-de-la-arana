extends SceneTree
## Pegarse al escorpión no es un lugar seguro: de frente la empuja, y a la cola se sacude y la encara.
## El empujón se desvía, y no le pega a la que se fue.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_pegada.gd

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var arana: Arana
var esc: CharacterBody3D
var fallas := 0
var golpes: Array[Golpe] = []
var desvios := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _hacia() -> Vector2:
	var d := esc.global_position - arana.global_position
	return Vector2(d.x, d.z).normalized()


## La pone a esa distancia y ángulo, mirándolo, con el escorpión quieto.
func _armar(lejos: float, angulo: float) -> void:
	esc.ataca = false
	esc.objetivo = null
	esc.colocar(Vector3.ZERO, 0.0)
	arana.direccion = Vector2.ZERO
	var d := Vector3(sin(deg_to_rad(angulo)), 0, cos(deg_to_rad(angulo)))
	arana.colocar(d * lejos)
	await _pasar(150)
	arana.colocar(d * lejos)
	arana.rotation.y = atan2(-d.x, -d.z)
	golpes.clear()
	desvios = 0
	esc.objetivo = arana


## Atrás: el coletazo la tira lejos y con el segundo se da vuelta, le pegue o no. Al costado: gira pegando y queda de frente.
## Nunca más de dos coletazos seguidos, en las dos primeras fases.
func _de_espaldas() -> void:
	var hizo: Array[String] = []
	esc.ataco.connect(func(n: String) -> void: hizo.append(n))
	for c: Array in [["atrás", 180.0, ["coletazo", "vuelta"]], ["a un costado", 90.0, ["vuelta"]], ["al otro costado", -90.0, ["vuelta"]]]:
		await _armar(4.3, c[1])
		hizo.clear()
		esc._ultimo = ""
		esc._toco_giro = false
		esc._pausa = 0.0
		esc.ataca = true
		var lejos := 0.0
		for i in 120 * 5:
			await _pasar(1)
			if esc.ataque == "vuelta" and hizo.size() == 2:
				lejos = maxf(lejos, Vector2(arana.global_position.x - esc.global_position.x, arana.global_position.z - esc.global_position.z).length())
			if hizo.size() == c[2].size() and esc.ataque == "" or hizo.size() > c[2].size():  # después del giro sigue con la llave
				break
		_comprobar(hizo.slice(0, c[2].size()) == Array(c[2], TYPE_STRING, "", null) and esc._angulo_a_ella() < 25.0, "%s hace %s y queda de frente (a %d grados)" % [c[0], hizo, esc._angulo_a_ella()])
		if c[2].size() == 2:
			_comprobar(lejos > 7.0, "el primer coletazo la tira lejos (%.1f)" % lejos)
		else:
			_comprobar(golpes.size() == 1, "girando le pega a la que se queda (%d)" % golpes.size())
	for fase in [1, 2]:
		if fase == 2:
			esc._fase_dos()
			await _pasar(600)
		var peor := 0
		var sin_encarar := 0
		for angulo: float in [90.0, -90.0, 130.0, 180.0]:  # corre para quedarse siempre de ese lado
			await _armar(5.0, angulo)
			hizo.clear()
			esc.ataca = true
			arana.corriendo = true
			var racha := 0
			for i in 120 * 20:
				var r: float = esc.rotation.y + deg_to_rad(angulo)
				var d: Vector3 = esc.global_position + Vector3(sin(r), 0, cos(r)) * 4.5 - arana.global_position
				arana.direccion = Vector2(d.x, d.z).limit_length(1.0)
				await _pasar(1)
				racha = racha + 1 if esc.estado in [0, 1] and esc._la_tiene_al_costado() else 0
				sin_encarar = maxi(sin_encarar, racha)
			arana.corriendo = false
			var seguidos := 0
			for n in hizo:
				seguidos = seguidos + 1 if n in ["coletazo", "vuelta", "barrida"] else 0
				peor = maxi(peor, seguidos)
		_comprobar(peor <= 2, "fase %d: como mucho %d coletazos seguidos" % [fase, peor])
		_comprobar(sin_encarar < 120 * 2, "fase %d: con ella al costado o atrás no se queda más de %.1f s sin hacer nada" % [fase, sin_encarar / 120.0])


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(30)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.vida.inmortal = true
	esc.vida.inmortal = true
	esc.azar.seed = 4
	arana.vida.golpeada.connect(func(g: Golpe) -> void: golpes.append(g))
	arana.vida.desviado.connect(func(_g: Golpe) -> void: desvios += 1)

	for c: Array in [["de frente", 0.0], ["a la cola", 180.0], ["al costado", 100.0]]:
		await _armar(6.0, c[1])
		esc.ataca = true
		var racha := 0
		var peor := 0
		for i in 120 * 25:
			arana.direccion = _hacia()
			var n := golpes.size()
			await _pasar(1)
			racha = racha + 1 if golpes.size() == n else 0
			peor = maxi(peor, racha)
		_comprobar(golpes.size() >= 5 and peor < 120 * 9, "empujándolo %s 25 s le pega %d veces; lo más a salvo, %.1f s" % [c[0], golpes.size(), peor / 120.0])

	await _armar(4.8, 0.0)
	esc._empezar_empujon()
	await _pasar(int((Ataques.EMPUJA_AVISO + 0.7) * 120))
	var d := arana.global_position - esc.global_position
	_comprobar(golpes.size() == 1 and golpes[0].dano == Ataques.EMPUJA_DANO and Vector2(d.x, d.z).length() > 7.0, "el empujón entra y la deja a %.1f" % Vector2(d.x, d.z).length())

	await _armar(4.8, 0.0)
	esc._empezar_empujon()
	await _pasar(int((Ataques.EMPUJA_AVISO - 0.08) * 120))
	arana.desvio.pedir()
	await _pasar(60)
	_comprobar(desvios == 1 and golpes.is_empty(), "el empujón se desvía")

	await _armar(9.0, 0.0)
	esc._empezar_empujon()
	await _pasar(120)
	_comprobar(golpes.is_empty(), "a la que está lejos no la alcanza")

	await _de_espaldas()

	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
