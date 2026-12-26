extends SceneTree
## Comprueba los cuatro ataques en la arena, contra la araña de verdad.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_ataques.gd -- [alcance|desvio|esquive|tenaza|salto|cortes|derrota|trepada|vueltas|escape|pelea]
## Sin parte, las corre todas. Son independientes: se pueden correr a la vez.

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var arana: Arana
var esc: CharacterBody3D
var escena: Node3D
var golpes: Array[Golpe] = []
var desvios := 0
var cortes := 0
var fallas := 0
var t := 0          # pasos desde que empezó el ataque
var t_golpe := -1


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame
		t += 1


func _probar() -> void:
	var partes := OS.get_cmdline_user_args()
	for parte: String in ["alcance", "desvio", "esquive", "tenaza", "salto", "cortes", "derrota", "trepada", "vueltas", "escape", "pelea"]:
		if partes.is_empty() or parte in partes:
			print("== " + parte)
			await _abrir()
			await call("_" + parte)
			escena.free()
			Engine.time_scale = 1.0
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _abrir() -> void:
	escena = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(escena)
	await process_frame
	arana = escena.get_node("Arana")
	esc = escena.get_node("Escorpion")
	arana.controlada = false
	esc.ataca = false
	esc.azar.seed = 7
	arana.vida.golpeada.connect(func(g: Golpe) -> void:
		golpes.append(g)
		if t_golpe < 0: t_golpe = t)
	arana.vida.desviado.connect(func(_g: Golpe) -> void:
		desvios += 1
		if t_golpe < 0: t_golpe = t)
	esc.vida.golpeada.connect(func(_g: Golpe) -> void: cortes += 1)


## Las distancias de estas pruebas están pensadas con el escorpión del tamaño original: acá crecen con él.
func _a(lejos: float) -> float:
	return Ataques.ARANA + (lejos - Ataques.ARANA) * Ataques.TAMANO


## Pone a la araña a una distancia y un ángulo del escorpión, mirándolo, y empieza el ataque.
func _armar(nombre: String, lejos: float, angulo := 0.0) -> void:
	esc.objetivo = null
	esc.colocar(Vector3.ZERO, 0.0)
	esc.get_node("ChoquePinzas").disabled = false
	var d := Vector3(sin(deg_to_rad(angulo)), 0, cos(deg_to_rad(angulo)))
	arana.colocar(d * _a(lejos))
	arana.rotation.y = atan2(-d.x, -d.z)
	arana.direccion = Vector2.ZERO
	arana.vida.actual = arana.vida.maxima
	esc.vida.actual = esc.vida.maxima
	esc._sin_reaccion = 0.0
	await _pasar(150)
	arana.colocar(d * _a(lejos))
	golpes.clear()
	desvios = 0
	cortes = 0
	t_golpe = -1
	t = 0
	esc.objetivo = arana
	esc.atacar(nombre)


func _terminar_ataque() -> void:
	for i in 700:
		await _pasar(1)
		if esc.ataque == "":
			break
	esc.objetivo = null


func _alcance() -> void:
	for c: Array in [["pinzazo", 0, [3.6, 4.9, 6.3], [9.4]], ["aguijonazo", 0, [3.6, 4.9, 6.9, 8.0], [9.5]], ["tenaza", 0, [3.6, 4.9, 6.3], [9.4]],
			["coletazo", 180, [4.8, 6.0, 7.0, 9.0, 10.0], [12.5]], ["coletazo", 90, [3.4, 5.0, 6.3, 9.0, 10.0], [12.5]], ["coletazo", -90, [3.4, 5.0, 6.3, 9.0, 10.0], [12.5]], ["coletazo", 0, [], [5.0]]]:
		for lejos: float in c[2] + c[3]:
			await _armar(c[0], lejos, c[1])
			await _terminar_ataque()
			var debe: bool = lejos in c[2]
			var dano := 0.0
			for g in golpes: dano += g.dano
			_comprobar(golpes.size() == int(debe), "%s a %.1f, ángulo %d: %d golpe(s), %d de daño, a los %.2f s" % [c[0], lejos, c[1], golpes.size(), dano, t_golpe / 120.0])


## Prueba apretar en distintos momentos y devuelve en cuáles sirvió, en segundos antes del golpe.
func _barrido(nombre: String, lejos: float, angulo: float, accion: Callable, sirve: Callable) -> Array:
	await _armar(nombre, lejos, angulo)
	await _terminar_ataque()
	var contacto := t_golpe
	var bien := []
	for antes in range(4, 100, 4):
		if contacto - antes < 1: break
		await _armar(nombre, lejos, angulo)
		await _pasar(contacto - antes)
		accion.call()
		await _terminar_ataque()
		if sirve.call(): bien.append(snappedf(antes / 120.0, 0.01))
	return bien


func _desvio() -> void:
	var f := func() -> void: arana.desvio.pedir()
	for c: Array in [["pinzazo", 4.9, 0], ["aguijonazo", 4.9, 0], ["coletazo", 4.9, 180]]:
		var b := await _barrido(c[0], c[1], c[2], f, func() -> bool: return desvios == 1 and golpes.is_empty())
		_comprobar(b.size() >= 4, "F desvía %s apretando entre %s y %s s antes" % [c[0], b.min(), b.max()])
	var n := await _barrido("tenaza", 4.9, 0, f, func() -> bool: return golpes.is_empty() or desvios > 0)
	_comprobar(n.is_empty(), "F nunca frena la tenaza %s" % [n])


func _esquive() -> void:
	for c: Array in [["pinzazo", 4.9, 0], ["aguijonazo", 4.9, 0], ["coletazo", 4.9, 180], ["tenaza", 4.9, 0]]:
		for lado: float in [1.0, -1.0]:
			var b := await _barrido(c[0], c[1], c[2], func() -> void: arana.salto.pedir(Vector3(lado, 0, 0)), func() -> bool: return golpes.is_empty())
			if c[0] == "tenaza" or (c[0] == "coletazo" and lado < 0):  # para ese lado huye de la cola y lo alcanza
				print("  dato: %s, dash al %s: se salva apretando %s s antes" % [c[0], "+x" if lado > 0 else "-x", b])
			else:
				_comprobar(b.size() >= 3, "dash al %s evita %s apretando %s s antes" % ["+x" if lado > 0 else "-x", c[0], b])


func _tenaza() -> void:
	var b := await _barrido("tenaza", 4.9, 0, func() -> void: arana.tirar_telarana(Vector3(0, 6, Terrario.INTERIOR.end.z)), func() -> bool: return golpes.is_empty())
	# la pared queda a 21: la tela tarda un poco más en llegar que con la arena de antes
	_comprobar(b.size() >= 4, "la telaraña hacia atrás saca de la tenaza tirándola %s s antes" % [b])
	b = await _barrido("tenaza", 4.9, 0, func() -> void: arana.direccion = Vector2(0, 1), func() -> bool: return golpes.is_empty())
	_comprobar(b.size() >= 5, "caminando para atrás se sale saliendo %s s antes" % [b])


func _salto() -> void:
	for c: Array in [[4.8, 180], [6.0, 180], [4.0, 90], [5.5, 90], [4.0, -90], [5.5, -90], [5.0, 135], [5.0, -135]]:
		var b := await _barrido("coletazo", c[0], c[1], func() -> void: arana.salto.pedir(), func() -> bool: return golpes.is_empty() and desvios == 0)
		await _armar("coletazo", c[0], c[1])
		await _terminar_ataque()
		_comprobar(b.size() >= 5, "coletazo a %.1f, ángulo %d: pega a los %.2f s; se evita saltando %s s antes" % [c[0], c[1], t_golpe / 120.0, b])


func _cortes() -> void:
	for nombre: String in ["pinzazo", "aguijonazo"]:
		await _armar(nombre, 4.9)
		await _terminar_ataque()
		var contacto := t_golpe
		await _armar(nombre, 4.9)
		await _pasar(contacto - 12)
		arana.desvio.pedir()
		var antes: float = esc.vida.actual
		var desde := -1
		var hasta := -1
		for i in 600:
			await _pasar(1)
			if desvios and desde < 0:
				desde = t
				esc._perder_postura()  # un desvío solo no alcanza: ver probar_llaves.gd
			if desvios: arana.katana.atacar()
			if desde > 0 and esc.estado != esc.Estado.DESVIADO:
				hasta = t
				break
		_comprobar(desvios == 1 and cortes >= 4 and golpes.is_empty(), "si pierde la postura con %s queda descubierto %.2f s y entran %d cortes (%d de daño)" % [nombre, (hasta - desde) / 120.0, cortes, antes - esc.vida.actual])
	# los cortes no interrumpen
	await _armar("aguijonazo", 4.9)
	arana.katana.atacar()
	await _terminar_ataque()
	_comprobar(cortes == 1 and golpes.size() == 1, "un corte en pleno aviso no lo interrumpe")
	# muerto a mitad del golpe
	for nombre: String in ["pinzazo", "coletazo"]:
		await _abrir_de_nuevo()
		await _armar(nombre, 4.9, 180 if nombre == "coletazo" else 0)
		await _pasar(30)  # en pleno aviso, antes de que llegue a pegar (los avisos ahora son más cortos)
		esc.vida.recibir(Golpe.new(9999))
		await _pasar(400)
		_comprobar(golpes.is_empty() and esc.estado == esc.Estado.MUERTO and esc.ataque == "", "muerto en pleno %s no pega" % nombre)


func _abrir_de_nuevo() -> void:
	escena.free()
	await _abrir()


func _derrota() -> void:
	_comprobar(not arana.practica and not arana.vida.inmortal, "en la arena la araña pierde vida de verdad")
	esc.ataca = true
	arana.colocar(esc.global_position + Vector3(_a(5.0), 0, 0))
	var n := 0
	while arana.vida.actual > 0.0 and n < 120 * 60:
		await _pasar(1)
		n += 1
	_comprobar(arana.vida.actual == 0.0 and escena.cartel.visible, "sin defenderse, la vencen en %.1f s y sale: %s" % [n / 120.0, escena.cartel.text.get_slice("\n", 0)])
	await _pasar(400)
	golpes.clear()
	var atacando := 0
	esc.ataco.connect(func(_n: String) -> void: atacando += 1)
	await _pasar(600)
	_comprobar(golpes.is_empty() and esc.ataque == "", "después de vencer deja de atacar")


## Subida a los salientes o a la rama: la espera cerca, no la ataca de cerca (le escupe veneno), no le
## pega de abajo, y sigue cuando baja.
func _trepada() -> void:
	var ataco := [0]
	esc.ataco.connect(func(_n: String) -> void: ataco[0] += 1)
	var modelo: Node3D = escena.get_node("Terrario").modelo
	for camino: String in ["SalientesIzquierda/Bajo", "SalientesDerecha/Medio", "SalientesFrente/Bajo", "Rama"]:
		var caja: Node3D = modelo.get_node(camino)
		var c := [camino, Vector3(caja.global_position.x, 15.0 if camino == "Rama" else escena.get_node("Terrario").techo_de(caja), caja.global_position.z)]
		esc.objetivo = arana
		esc.colocar(c[1] * Vector3(0.3, 0, 0.3))
		arana.colocar(c[1])
		arana.vida.actual = arana.vida.maxima  # el veneno le baja vida en cada saliente
		esc.ataca = true
		await _pasar(60)
		golpes.clear()
		ataco[0] = 0
		await _pasar(120 * 7)
		var d := arana.global_position - esc.global_position
		var quieto := esc.rotation.y
		await _pasar(120)
		var veneno := golpes.filter(func(g: Golpe) -> bool: return g.dano == esc.VENENO_DANO).size()
		_comprobar(ataco[0] == 0 and veneno >= 1 and veneno == golpes.size() and Vector2(d.x, d.z).length() < 8.0 * Ataques.TAMANO,
			"%s: 8 s sin atacarla de cerca, la espera a %.1f y le escupe veneno (%d)" % [c[0], Vector2(d.x, d.z).length(), veneno])
		# aunque ya hubiera largado el golpe, no le pega a través
		esc.ataca = false
		await _pasar(240)  # que caiga el veneno que quedó en el aire
		golpes.clear()
		for nombre: String in ["pinzazo", "aguijonazo", "tenaza", "coletazo"]:
			for lejos: float in [2.0, 4.0, 6.0]:
				arana.colocar(c[1])
				var hacia: Vector3 = -(c[1] as Vector3) * Vector3(1, 0, 1)
				hacia = hacia.normalized() if hacia.length() > 0.1 else Vector3.BACK
				esc.colocar(c[1] * Vector3(1, 0, 1) + hacia * lejos, atan2(-hacia.x, -hacia.z) + (PI if nombre == "coletazo" else 0.0))
				esc.atacar(nombre)
				await _pasar(170)
		_comprobar(golpes.is_empty(), "%s: ningún ataque le pega a través" % c[0])
		esc.colocar(Vector3(3, 0, 6))
		esc.ataca = true
		ataco[0] = 0
		arana.vida.actual = arana.vida.maxima
		arana.colocar(Vector3(3, 0, -4))
		var n := 0
		while ataco[0] == 0 and n < 1200:
			await _pasar(1)
			n += 1
		_comprobar(n < 1200, "%s: cuando baja, vuelve a atacar a los %.1f s" % [c[0], n / 120.0])


## La araña da vueltas pegada a él sin defenderse: cerca no tiene que haber un lugar seguro.
func _vueltas() -> void:
	arana.vida.inmortal = true
	for c: Array in [["quieta de frente", 0.0, false], ["caminando alrededor", 1.0, false], ["caminando para el otro lado", -1.0, false], ["corriendo alrededor", 1.0, true], ["corriendo para el otro lado", -1.0, true]]:
		esc.colocar(Vector3.ZERO, 0.0)
		arana.colocar(Vector3(0, 0, _a(5.2)))
		esc.ataca = true
		esc.objetivo = arana
		golpes.clear()
		var ataques := [0]
		var cuenta := func(_n: String) -> void: ataques[0] += 1
		esc.ataco.connect(cuenta)
		arana.corriendo = c[2]
		var racha := 0
		var peor := 0
		for i in 120 * 30:
			var d := esc.global_position - arana.global_position
			var hacia := Vector2(d.x, d.z)
			var lado := hacia.normalized().rotated(PI / 2 * c[1]) * absf(c[1])
			arana.direccion = (lado + hacia.normalized() * clampf(hacia.length() - _a(4.4), -0.6, 0.6)).limit_length(1.0)
			var n := golpes.size()
			await _pasar(1)
			if esc.estado != esc.Estado.AIRE:  # quieto tomando aire es a propósito: no cuenta como lugar seguro
				racha = racha + 1 if golpes.size() == n else 0
			peor = maxi(peor, racha)
		esc.ataco.disconnect(cuenta)
		esc.ataca = false
		_comprobar(golpes.size() >= 6 and peor < 120 * 9, "%s 30 s: %d ataques, le pega %d veces, lo más que estuvo a salvo %.1f s" % [c[0], ataques[0], golpes.size(), peor / 120.0])
	arana.direccion = Vector2.ZERO


## Escapando en línea recta: caminando no tiene que alcanzar para perderlo.
func _escape() -> void:
	for corre: bool in [false, true]:
		var z := Terrario.INTERIOR
		esc.colocar(Vector3(z.position.x + 8.0, 0, 5), PI / 2)
		arana.colocar(esc.global_position + Vector3(_a(9.0), 0, 0))
		esc.objetivo = arana
		arana.corriendo = corre
		arana.direccion = Vector2(1, 0)
		await _pasar(120 * 4)
		var lejos := esc.global_position.distance_to(arana.global_position)
		arana.direccion = Vector2.ZERO
		if corre:
			print("  dato: corriendo 4 s, la distancia pasa de %.1f a %.1f" % [_a(9.0), lejos])
		else:
			_comprobar(lejos < _a(9.0) - 0.5, "caminando 4 s, la distancia pasa de %.1f a %.1f" % [_a(9.0), lejos])


## Cuatro minutos de pelea con una araña que se mueve, corta, salta y esquiva sin pensar.
func _pelea() -> void:
	esc.ataca = true
	esc.vida.inmortal = true
	arana.vida.inmortal = true
	var cuenta := {}
	var orden: Array[String] = []
	esc.ataco.connect(func(n: String) -> void: cuenta[n] = cuenta.get(n, 0) + 1)
	var habia_otro: Array[bool] = []  # si en ese momento le llegaba algún otro patrón: solo ahí no puede insistir
	esc.empezo_patron.connect(func(n: String) -> void:
		orden.append(n)
		var lista: Dictionary = Ataques.PATRONES[esc.fase - 1]
		habia_otro.append(lista[n].peso > 0.0 and lista.keys().any(func(o: String) -> bool:  # las respuestas no se eligen
			return o != n and lista[o].peso > 0.0 and lista[o].pasos.all(func(p: String) -> bool: return esc._puede(p)) and esc._le_llega(lista[o].pasos[0]))))
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	var afuera := 0.0
	var arma_afuera := 0.0
	var sin_atacar := 0
	var arriba := 0
	var peor_espera := 0
	var arana_afuera := 0.0
	var zona := Terrario.INTERIOR
	var sk: Skeleton3D = esc.modelo.esqueleto
	for i in 120 * 240:
		if i % 60 == 0:
			var d := esc.global_position - arana.global_position
			var hacia := Vector2(d.x, d.z).normalized()
			match azar.randi() % 8:
				0, 1, 2: arana.direccion = hacia
				3: arana.direccion = hacia.rotated(azar.randf_range(-1.6, 1.6))
				4: arana.direccion = Vector2.from_angle(azar.randf() * TAU)
				5: arana.salto.pedir(Vector3(-hacia.y, 0, hacia.x))
				6: arana.salto.pedir()
				7: arana.tirar_telarana(Vector3(azar.randf_range(zona.position.x, zona.end.x), azar.randf_range(1, 6), azar.randf_range(zona.position.z, zona.end.z)))
			arana.corriendo = azar.randf() < 0.3
		if i % 45 == 0 and azar.randf() < 0.5: arana.katana.atacar()
		await _pasar(1)
		sin_atacar = 0 if esc.ataque or esc._arriba else sin_atacar + 1
		arriba += int(esc._arriba)
		peor_espera = maxi(peor_espera, sin_atacar)
		var p := esc.global_position
		afuera = maxf(afuera, maxf(absf(p.x) - zona.end.x, absf(p.z) - zona.end.z) + 3.0)
		var q := arana.global_position
		arana_afuera = maxf(arana_afuera, maxf(absf(q.x) - zona.end.x, absf(q.z) - zona.end.z))
		for h: String in ["pinza_L", "pinza_R", "cola4", "aguijon"]:
			var g := sk.global_transform * (sk.get_bone_global_pose(sk.find_bone(h)) * Vector3(0, 1.1 if h == "aguijon" else 1.3, 0))
			arma_afuera = maxf(arma_afuera, maxf(absf(g.x) - zona.end.x, absf(g.z) - zona.end.z))
	var racha := 1
	var peor_racha := 1
	for i in range(1, orden.size()):
		racha = racha + 1 if orden[i] == orden[i - 1] else 1
		if habia_otro[i]:
			peor_racha = maxi(peor_racha, racha)
	print("  en 4 minutos: %s; recibió %d golpes; cortes a él %d; lo más que tardó en volver a atacar %.1f s; la araña estuvo trepada %d s" % [cuenta, golpes.size(), cortes, peor_espera / 120.0, arriba / 120])
	# el coletazo suelto pide que se le quede atrás, con lugar: lo mira probar_pegada
	# la embestida solo sale si la araña se va lejos, y esta casi no se despega: la mira probar_patrones
	_comprobar(cuenta.has_all(["pinzazo", "zurdazo", "aguijonazo", "tenaza", "vuelta", "barrida"]), "usa todos los ataques de cerca")
	_comprobar(peor_racha <= 2, "no repite el mismo patrón más de %d seguidas si tiene otro para elegir" % peor_racha)
	_comprobar(peor_espera < 120 * 20, "no se queda trabado")
	_comprobar(afuera < 0.5 and arana_afuera < 0.2, "ninguno sale de la arena")
	_comprobar(arma_afuera < 0.4, "pinzas y cola no atraviesan las paredes (%.2f)" % arma_afuera)
