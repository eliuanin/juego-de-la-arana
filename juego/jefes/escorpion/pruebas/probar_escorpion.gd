extends SceneTree
## Comprueba que el escorpión siga a la araña, reciba golpes y muera.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_escorpion.gd -- [andar|golpes|tela|muerte]
## Sin parte, las corre todas. Son independientes: se pueden correr a la vez.

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var arana: Arana
var esc: CharacterBody3D
var escena: Node3D
var golpes := 0
var fallas := 0
var peor_afuera := 0.0
var peor_encimado := 0.0
var desvio_suma := 0.0
var desvio_n := 0
var patina_max := 0.0
var patina_suma := 0.0
var patina_n := 0
var pie_lejos := 0.0
var _pies := {}


func _initialize() -> void:
	Vida.variar = false  # se cuenta el daño exacto
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(pasos: int) -> void:
	for i in pasos:
		await physics_frame
		_vigilar()


func _vigilar() -> void:
	var sk: Skeleton3D = esc.modelo.esqueleto
	for n in ["pinza_L", "pinza_R", "dedo_R", "cola2", "cola3", "aguijon", "pie_1_L", "pie_1_R", "pie_2_L", "pie_2_R", "pie_3_L", "pie_3_R", "pie_4_L", "pie_4_R"]:
		var largo: float = {"pinza_L": 1.33, "pinza_R": 1.63, "aguijon": 1.1, "pie_2_L": 0.3, "pie_2_R": 0.3, "pie_3_L": 0.3, "pie_3_R": 0.3}.get(n, 0.0)
		var p := sk.global_transform * (sk.get_bone_global_pose(sk.find_bone(n)) * Vector3(0, largo, 0))
		peor_afuera = maxf(peor_afuera, maxf(absf(p.x) - Terrario.INTERIOR.end.x, absf(p.z) - Terrario.INTERIOR.end.z))
	peor_encimado = maxf(peor_encimado, _hundida())
	desvio_suma += _mirando()
	desvio_n += 1
	for p in esc.modelo.patas:
		var q: Vector3 = sk.global_transform * sk.get_bone_global_pose(p.pie).origin
		if p.t >= 1.0 and _pies.has(p) and _pies[p][1] >= 1.0 and esc.modelo._peso_patas >= 1.0:
			var v: float = Vector2(q.x - _pies[p][0].x, q.z - _pies[p][0].z).length() * 120.0
			patina_max = maxf(patina_max, v)
			patina_suma += v
			patina_n += 1
			pie_lejos = maxf(pie_lejos, q.distance_to(p.pos))
		_pies[p] = [q, p.t]


## Cuánto se mete el choque de la araña en el del escorpión.
func _hundida() -> float:
	if arana.global_position.y > 1.1:
		return 0.0
	var l := esc.global_transform.affine_inverse() * arana.global_position
	var peor := 0.0
	for f: CollisionShape3D in esc._formas:
		var m: Vector3 = f.shape.size / 2
		var q := Vector2(l.x - clampf(l.x, -m.x, m.x), l.z - clampf(l.z, f.position.z - m.z, f.position.z + m.z))
		peor = maxf(peor, 1.5 - q.length())
	return peor


func _mirando() -> float:
	var d := arana.global_position - esc.global_position
	return rad_to_deg(absf(angle_difference(esc.rotation.y, atan2(d.x, d.z))))


func _dist() -> float:
	var d := arana.global_position - esc.global_position
	return Vector2(d.x, d.z).length()


## Las distancias están pensadas con el escorpión del tamaño original: acá crecen con él.
func _a(lejos: float) -> float:
	return Ataques.ARANA + (lejos - Ataques.ARANA) * Ataques.TAMANO


## Pone a la araña a cierta distancia, mirando al escorpión.
func _enfrentar(desde: Vector3, separacion: Vector3) -> void:
	esc.objetivo = null
	esc.vida.actual = esc.vida.maxima
	esc.colocar(desde, PI / 2)
	separacion = separacion.normalized() * _a(separacion.length())
	arana.colocar(esc.global_position + separacion)
	arana.rotation.y = atan2(-separacion.x, -separacion.z)
	arana.patas.apoyar()
	_pies.clear()
	await _esperar(90)
	golpes = 0


func _probar() -> void:
	escena = load("res://jefes/escorpion/prueba_escorpion.tscn").instantiate()
	root.add_child(escena)
	await process_frame
	arana = escena.get_node("Arana")
	esc = escena.get_node("Escorpion")
	arana.controlada = false
	arana.trepa_caminando = false  # acá se prueba cómo la sigue por el piso; trepar está en probar_trepar.gd
	esc.ataca = false
	esc.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)

	var partes := OS.get_cmdline_user_args()
	for parte: String in ["andar", "golpes", "tela", "muerte"]:
		if partes.is_empty() or parte in partes:
			await call("_" + parte)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _andar() -> void:
	var casos := [[Vector3(-3.5, 0, 0), 90, Vector3(6, 0, 0)], [Vector3(3.5, 0, 0), -90, Vector3(-6, 0, 3)], [Vector3(-3.5, 0, 0), -90, Vector3(6, 0, -3)],
		[Vector3(3, 0, 1), 180, Vector3(-6, 0, -3)], [Vector3(0, 0, 0), 0, Vector3(6.3, 0, 3.3)], [Vector3(0, 0, 0), 180, Vector3(-6.3, 0, 3.3)]]
	for c: Array in casos:
		esc.colocar(c[0], deg_to_rad(c[1]))
		arana.colocar(c[2])
		_pies.clear()
		var n := 0
		while n < 1200 and not (n > 60 and esc.estado == esc.Estado.REPOSO):
			await _esperar(10)
			n += 10
		_comprobar(n < 1200 and _mirando() < 10 and _dist() < _a(6.3), "desde %s mirando a %d llega a %s: %.1f s, queda a %.2f, desvío %.0f°" % [c[0], c[1], c[2], n / 120.0, _dist(), _mirando()])
	print("  patas apoyadas: patinan %.3f u/s de promedio, %.2f máximo; error máximo del pie %.3f" % [patina_suma / maxi(patina_n, 1), patina_max, pie_lejos])
	_comprobar(patina_suma / maxi(patina_n, 1) < 0.05 and patina_max < 0.6, "las patas no patinan")

	# la araña da vueltas caminando y corriendo
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	esc.colocar(Vector3(-3.5, 0, 0), PI / 2)
	arana.colocar(Vector3(5, 0, 0))
	_pies.clear()
	peor_encimado = 0.0
	desvio_suma = 0.0
	desvio_n = 0
	var quieto := 0
	var recorrido := 0.0
	for i in 50:
		arana.direccion = Vector2.from_angle(azar.randf() * TAU)
		arana.corriendo = i % 2 == 0
		var antes := esc.global_position
		await _esperar(azar.randi_range(40, 120))
		recorrido += antes.distance_to(esc.global_position)
	arana.direccion = Vector2.ZERO
	print("  durante el paseo mira con %.0f° de desvío promedio" % (desvio_suma / desvio_n))
	await _esperar(900)
	print("  tras el paseo: recorrió %.1f, distancia %.2f, desvío %.0f°, estado %d" % [recorrido, _dist(), _mirando(), esc.estado])
	_comprobar(_mirando() < 31 and _dist() < _a(6.4), "después de 50 cambios de rumbo de la araña, termina de frente a ella")
	_comprobar(peor_encimado < 0.06, "no se atraviesan (se tocan %.3f como mucho)" % peor_encimado)
	_comprobar(peor_afuera < 0.17, "ninguna parte cruza el vidrio (sobresale %.2f; el vidrio está a 0.17)" % peor_afuera)
	print("  patas apoyadas: %.3f promedio, %.2f máximo; error máximo %.3f" % [patina_suma / patina_n, patina_max, pie_lejos])


func _golpes() -> void:
	for lado: Array in [["de frente", Vector3(-3, 0, 0), Vector3(5.2, 0, 0)], ["de costado", Vector3(0, 0, 1.5), Vector3(0, 0, -3.4)], ["por detrás", Vector3(2.5, 0, 0), Vector3(-4.9, 0, 0)]]:
		await _enfrentar(lado[1], lado[2])
		var total: float = esc.vida.actual
		arana.katana.atacar()
		await _esperar(130)
		var uno := golpes
		var animo: bool = esc.estado != esc.Estado.MUERTO
		_comprobar(uno == 1 and animo, "%s: un corte pega una sola vez (%d)" % [lado[0], uno])
		for cual in KatanaArana.COMBOS.size():
			await _enfrentar(lado[1], lado[2])
			total = esc.vida.actual
			arana.estamina.llenar()
			arana.katana.cancelar()
			arana.katana._cual = cual
			for i in 6:
				arana.katana.atacar()
				await _esperar(45 if i < 5 else 130)
			_comprobar(golpes == 6 and total - esc.vida.actual >= 127.0, "%s: el combo %d entero, %d golpes, %d de daño" % [lado[0], cual, golpes, total - esc.vida.actual])
	await _enfrentar(Vector3(-3.5, 0, 0), Vector3(8.5, 0, 0))
	arana.katana.atacar()
	await _esperar(130)
	_comprobar(golpes == 0, "de lejos no pega")


func _tela() -> void:
	await _enfrentar(Vector3(-3, 0, 0), Vector3(8.5, 0, 0))
	arana.tirar_telarana(esc.global_position + Vector3(2, 1.3, 0))
	await _esperar(30)
	var tela: Node3D = arana.telarana.telas.back() if arana.telarana.telas else null
	_comprobar(tela != null and esc.is_ancestor_of(tela), "la telaraña se pega al escorpión y queda en %s" % (tela.get_parent().name if tela else "nada"))
	if tela:  # se mueve con él mientras dura, y se borra enseguida
		var a := tela.global_position
		esc.colocar(esc.global_position + Vector3(0.5, 0, 0), esc.rotation.y)
		_comprobar(tela.global_position.distance_to(a) > 0.3, "la tela se mueve con él (%.2f)" % tela.global_position.distance_to(a))
		esc.colocar(esc.global_position - Vector3(0.5, 0, 0), esc.rotation.y)
	var fin := 0
	while arana.en_aire and fin < 480:
		await _esperar(1)
		fin += 1
	_comprobar(fin < 480 and not esc._estorba(esc.global_position, esc.rotation.y), "la araña se engancha y queda al lado (%.2f)" % _dist())
	esc.objetivo = arana
	arana.colocar(Vector3(8, 0, 4))
	await _esperar(240)
	_comprobar(not is_instance_valid(tela), "la tela se borra enseguida")
	esc.objetivo = null
	esc.colocar(Vector3(0, 0, 0), PI / 2)
	arana.colocar(esc.global_position + Vector3(0.2, 4, 0.1))
	arana.en_aire = true
	fin = 0
	while arana.en_aire and fin < 480:
		await _esperar(1)
		fin += 1
	_comprobar(fin < 480, "si cae encima, resbala al piso (%.1f s)" % (fin / 120.0))


func _muerte() -> void:
	var muertes := [0]
	esc.murio.connect(func() -> void: muertes[0] += 1)
	await _enfrentar(Vector3(-6.5, 0, 0), Vector3(5.0, 0, 0))
	esc.objetivo = arana
	var cortes := 0
	while esc.estado != esc.Estado.MUERTO and cortes < 100:
		arana.mirar_hacia(Vector2(esc.global_position.x - arana.global_position.x, esc.global_position.z - arana.global_position.z))
		arana.estamina.llenar()  # acá se prueba la muerte, no el cansancio
		arana.katana.atacar()
		await _esperar(45)
		cortes += 1
	_comprobar(muertes[0] == 1 and esc.vida.actual == 0.0, "muere al agotar los %d de vida, avisa una vez (%d golpes)" % [esc.vida.maxima, golpes])
	var hasta := golpes
	peor_afuera = 0.0
	await _esperar(360)
	arana.katana.atacar()
	await _esperar(130)
	_comprobar(golpes == hasta and esc.modelo.animacion.current_animation == "", "muerto no recibe más golpes y se queda en la última pose")
	_comprobar(peor_afuera < 0.17, "muerto contra la pared, la cola no cruza el vidrio (%.2f, enroscada %.0f%%)" % [peor_afuera, esc.modelo._enroscada * 100])
