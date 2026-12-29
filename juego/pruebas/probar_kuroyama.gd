extends SceneTree
## La pelea de Kuroyama. Fase 1: que los golpes lleguen, el terreno, la caída panza arriba, el levante, el techo y el remate.
## Fase 2: el cambio, los golpes en seis patas, la palanca, que la busque volando, el viento de las alas y una pelea.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_kuroyama.gd [-- golpes|terreno|techo|abajo|levante|caida|pelea|cambio|golpes2|palanca|caza|viento|pelea2]

var fallas := 0
var e: Node3D
var arana: Arana
var k: Kuroyama
var arena: ArenaKuroyama
var golpes := 0
var desvios := 0
var momentos := []


func _initialize() -> void:
	_probar(OS.get_cmdline_user_args())


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _armar(lejos := 6.0) -> void:
	if e:
		e.queue_free()
		await process_frame
	e = load("res://terrarios/pelea_kuroyama.tscn").instantiate()
	root.add_child(e)
	arana = e.get_node("Arana")
	k = e.get_node("Kuroyama")
	arena = e.get_node("Terrario")
	if not k.is_node_ready():
		await process_frame
	arana.controlada = false
	arana.vida.inmortal = true
	k.azar.seed = 7
	k.global_position = Vector3.ZERO
	arana.colocar(Vector3(0, 0.1, lejos))
	arana.rotation.y = PI
	golpes = 0
	desvios = 0
	momentos = []
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1; momentos.append("%s %.2f" % [k.combate.nombre, k.combate.t]))
	arana.vida.desviado.connect(func(_g: Golpe) -> void: desvios += 1)
	for i in 30:
		await physics_frame


func _espera(segundos: float) -> void:
	for i in int(segundos * 120.0):
		await physics_frame


## Aprieta F justo antes de cada golpe.
func _defenderse() -> void:
	if k.estado != "ataque":
		return
	var c := k.combate
	for g: Array in c._datos.get("golpes", []):
		if g[0] - c.t > 0.0 and g[0] - c.t < 0.09 and not is_equal_approx(c._datos.get("roja", -1.0), g[0]):
			arana.desvio.pedir()
	if c._datos.has("corre") and c.t > c._datos.corre[0] and arana.global_position.distance_to(k.global_position) < 7.5:
		arana.desvio.pedir()


func _probar(args: PackedStringArray) -> void:
	for cual: String in ["golpes", "terreno", "techo", "abajo", "levante", "caida", "pelea", "cambio", "golpes2", "palanca", "caza", "viento", "pelea2"]:
		if args.is_empty() or cual in args:
			await call("_" + cual)
	print("LISTO" if fallas == 0 else "FALLAS: %d" % fallas)
	quit(fallas)


## Quieta y sin defenderse, a la distancia de cada combo: tienen que entrarle todos los golpes (menos el amague).
func _golpes() -> void:
	for n: String in ["saludo", "gran_levante", "lluvia", "tiembla", "danza", "salida", "salida_falsa", "molinete", "tiron", "sal"]:
		var lejos: float = {"salida": 14.0, "salida_falsa": 13.0, "sal": 14.0, "saludo": 9.0}.get(n, 6.5)
		await _armar(lejos)
		if n == "salida" or n == "sal" or n == "salida_falsa":
			k.global_position.z = -8.0
			arana.colocar(Vector3(0, 0.1, 6))
		k.se_mueve = false
		var espera: int = maxi(AtaquesKuroyama.COMBOS[n].golpes.size(), 1) + (1 if n in ["gran_levante", "sal"] else 0)
		if n in ["lluvia", "danza"]:  # los rápidos caen en el respiro de la araña
			espera -= 2 if n == "lluvia" else 1
		k._atacar(n)
		k.ataca = false
		var tope := 0
		while k.estado == "ataque" and tope < 900:
			await physics_frame
			tope += 1
		_ver("%s: le entran" % n, golpes >= espera, "%d de %d %s" % [golpes, espera, momentos])


## Con F a cada golpe: cuántos desvíos hacen falta desde el medio, y con el borde atrás.
func _terreno() -> void:
	for atras: float in [0.0, -9.5]:
		await _armar(6.0)
		k.global_position.z = atras
		arana.colocar(Vector3(0, 0.1, atras + 6.0))
		var tope := 0
		while k.estado != "panza_arriba" and tope < 120 * 45:
			_defenderse()
			await physics_frame
			tope += 1
		_ver("desviando todo cae panza arriba, desde %.1f" % atras, k.estado == "panza_arriba", "%d desvíos, %d golpes, %.1f s" % [desvios, golpes, tope / 120.0])
		_ver("queda arriba del tronco", arena.en_el_ring(k.global_position), k.global_position)
		var antes := k.vida.actual
		arana.colocar(k.global_position + (k.global_position * -1.0).normalized() * 5.0 + Vector3.UP * 0.1)
		await _espera(0.2)
		_ver("se lo puede rematar de frente", arana.remate.probar())
		await _espera(RemateArana.TOTAL)
		_ver("el remate le entra", k.vida.actual < antes, antes - k.vida.actual)
		await _espera(2.5)
		_ver("se levanta y vuelve", k.estado in ["ronda", "ataque", "descanso"], k.estado)


func _enganchar(desde: Vector3, a: Vector3) -> void:
	arana.colocar(desde)
	await _espera(0.1)
	arana.tirar_telarana(a, TelaranaArana.AL_ESCENARIO)
	for i in 480:
		await physics_frame
		if arana.pegada:
			return


func _techo() -> void:
	await _armar(8.0)
	await _enganchar(Vector3(2, 0.1, 4), Vector3(2, 21.5, 3))
	_ver("se cuelga de la tapa", arana.pegada and arana.global_position.y > 18.0, arana.global_position)
	var t := 0
	while arana.pegada and t < 1200:
		await physics_frame
		t += 1
	_ver("la onda la baja", not arana.pegada, "%.1f s, %d golpes" % [t / 120.0, golpes])
	await _espera(1.6)
	_ver("cae en el ring", arena.en_el_ring(arana.global_position) and not arana.en_aire, arana.global_position)
	await _armar(8.0)
	k._ultimo = "salida"
	await _enganchar(Vector3(-10, 0.1, 0), Vector3(-36, 8, 0))
	t = 0
	var arriba := arana.pegada
	while arana.pegada and t < 1200:
		await physics_frame
		t += 1
	_ver("también la baja de la pared", arriba and not arana.pegada, "%.1f s" % (t / 120.0))


## Se queda afuera del ring: le tira sal y después la chupa para adentro. Con F se planta.
func _abajo() -> void:
	for lugar: Vector3 in [Vector3(0, -3.9, 20.5), Vector3(-30, -3.9, 20), Vector3(31, 1.6, 5)]:
		await _armar(8.0)
		arana.colocar(lugar)
		var hizo := []
		var alto := INF
		var t := 0
		while not arena.en_el_ring(arana.global_position) or arana.agarrada:
			await physics_frame
			t += 1
			if k.estado == "ataque" and (hizo.is_empty() or hizo[-1] != k.combate.nombre):
				hizo.append(k.combate.nombre)
			var p := arana.global_position
			if arana.agarrada and absf(Vector2(p.x, p.z).length() - ArenaKuroyama.TRONCO) < 0.6:
				alto = minf(alto, p.y)
			if t > 1400:
				break
		_ver("de %s la mete en el ring" % lugar, t <= 1400 and hizo == ["sal", "chupa"], "%.1f s, %s, %d golpes, pasa el borde a %.1f" % [t / 120.0, hizo, golpes, alto])
		await _espera(0.5)
		_ver("cae parada y puede pelear", not arana.en_aire and not arana.aturdida() and absf(arana.global_position.y) < 0.2, arana.global_position)
		await _espera(2.5)
		_ver("y él sigue peleando", k.estado in ["ronda", "ataque"], k.estado)
	await _armar(8.0)
	arana.colocar(Vector3(0, -3.9, 24))
	k._tiradas = 1
	while not (k.estado == "ataque" and k.combate.nombre == "chupa" and k.combate.t > 1.25):
		await physics_frame
	arana.desvio.pedir()
	await _espera(1.0)
	_ver("con F no se la lleva", desvios == 1 and arana.global_position.y < -3.0, arana.global_position)


func _levante() -> void:
	await _armar(6.0)
	arana.vida.inmortal = false
	k.global_position = Vector3(0, 0, 4)
	arana.colocar(Vector3(0, 0.1, 10))
	k._atacar("gran_levante")
	while k.estado == "ataque":
		await physics_frame
		if arana.agarrada:
			break
	_ver("el levante la agarra", arana.agarrada)
	var antes := arana.vida.actual
	var alto := 0.0
	while arana.agarrada:
		await physics_frame
		alto = maxf(alto, arana.global_position.y)
	_ver("la alza", alto > 6.0, alto)
	await _espera(0.25)
	_ver("en el aire ya puede tirar un hilo", not arana.aturdida())
	await _espera(2.0)
	_ver("cae afuera y pierde vida", arana.global_position.y < -2.0, "%s, le sacó %.0f" % [arana.global_position, antes - arana.vida.actual])
	await _espera(3.0)
	_ver("él la espera o le tira algo", k.estado in ["aguarda", "ataque"], k.estado)
	arana.colocar(Vector3(0, 0.1, 9))
	await _espera(1.0)
	_ver("sigue cuando vuelve", k.estado in ["ronda", "ataque", "descanso"], k.estado)
	# el dash para atrás
	await _armar(6.0)
	k._atacar("gran_levante")
	while k.combate.t < 2.27 and k.estado == "ataque":
		_defenderse()
		await physics_frame
	arana.salto.pedir(Vector3(0, 0, 1))
	await _espera(0.4)
	_ver("el dash para atrás lo deja abierto", k.estado == "abierto" and not arana.agarrada, k.estado)


func _caida() -> void:
	await _armar(6.0)
	k.ataca = false
	var antes := k.global_position
	arana.colocar(Vector3(0, 11.0, 2.0))
	arana.en_aire = true
	await _espera(0.15)
	arana.pedir_ataque()
	var vida := k.vida.actual
	await _espera(1.5)
	_ver("el ataque en caída le entra y lo corre", k.vida.actual < vida and k.global_position.distance_to(antes) > 3.0, "%.1f de vida, %.1f de lugar" % [vida - k.vida.actual, k.global_position.distance_to(antes)])


## Un minuto y medio de pelea sola, desviando casi todo: que no se trabe y use todos los combos.
func _pelea() -> void:
	await _armar(8.0)
	var usados := {}
	var quieto := 0.0
	var peor := 0.0
	var caidas := [0]
	k.cayo.connect(func() -> void: caidas[0] += 1)
	k.vida.actual = k.vida.maxima * 0.6
	for i in 120 * 80:
		if k.azar.randf() < 0.9:
			_defenderse()
		await physics_frame
		if not k.global_position.is_finite() or not k.modelo.lugar("mano_L").is_finite():
			_ver("no se rompe", false, [k.global_position, k.modelo.rotation, k.rotation, k.modelo._echado, k.estado, k.combate.nombre, k.combate.t, k.modelo.lugar("raiz"), k.modelo.lugar("pecho")])
			break
		if k.estado == "ataque":
			usados[k.combate.nombre] = usados.get(k.combate.nombre, 0) + (1 if k.combate.t < 0.0085 else 0)
			quieto = 0.0
		elif k.estado not in ["cae", "panza_arriba", "se_levanta"]:
			quieto += 1.0 / 120.0
			peor = maxf(peor, quieto)
		if i % 4000 == 3999:
			arana.colocar(Vector3(0, 0.1, 13.0 if k.global_position.z < 0.0 else -13.0))
		elif not arena.en_el_ring(arana.global_position) and not arana.en_aire:
			arana.colocar(Vector3(0, 0.1, 8))
	_ver("usa varios combos", usados.size() >= 6, usados)
	_ver("no se queda sin atacar", peor < 4.5, "%.1f s" % peor)
	_ver("cae panza arriba en la pelea", caidas[0] > 0, "%d veces, %d desvíos, %d golpes" % [caidas[0], desvios, golpes])
	k.vida.recibir(Golpe.new(5000.0, 1.0, arana))
	await _espera(2.0)
	_ver("se lo vence", k.estado == "vencido" and k.modelo.animador.current_animation == "vencido", k.estado)


## A media vida: se cae, se ríe, revolea el abanico y queda en seis patas. Mientras tanto no le entra nada.
func _cambio() -> void:
	await _armar(5.0)
	k.vida.actual = k.vida.maxima * 0.5
	await _espera(0.1)
	_ver("empieza a cambiar", k.estado == "cambia", k.estado)
	await _espera(3.0)
	var antes := k.vida.actual
	k.vida.recibir(Golpe.new(50.0, 1.0, arana))
	_ver("mientras cambia no le entra", k.vida.actual == antes)
	await _espera(3.6)
	_ver("suelta el abanico", k.modelo.sin_abanico and is_instance_valid(k._abanico) and not k.modelo.malla("gunbai").visible)
	await _espera(3.5)
	var a := k._abanico.global_position
	_ver("queda clavado en el borde", absf(Vector2(a.x, a.z).length() - AbanicoClavado.DONDE) < 0.3 and a.y > 0.0 and a.y < 1.0, a)
	_ver("está en la fase 2, en seis patas", k.fase == 2 and k.modelo.bicho and k.estado in ["ronda", "ataque"], k.estado)
	_ver("no la lastimó", golpes == 0, golpes)


func _fase_2(lejos: float, atras := 0.0) -> void:
	await _armar(lejos)
	k.global_position.z = atras
	arana.colocar(Vector3(0, 0.1, atras + lejos))
	k.a_la_fase_2()
	await _espera(0.2)


func _golpes2() -> void:
	for n: String in ["arado", "volteada", "tren1", "ventarron", "peso_muerto", "revuelo", "todo"]:
		await _fase_2({"tren1": 15.0, "ventarron": 10.0, "peso_muerto": 13.0}.get(n, 7.0), -4.0)
		k.se_mueve = false
		var espera: int = {"arado": 3, "volteada": 3, "tren1": 1, "ventarron": 2, "peso_muerto": 2, "revuelo": 1, "todo": 3}[n]
		var hizo := []
		k._atacar(n)
		k.ataca = false
		var tope := 0
		while k.estado == "ataque" and tope < 1300:
			if hizo.is_empty() or hizo[-1] != k.combate.nombre:
				hizo.append(k.combate.nombre)
			await physics_frame
			tope += 1
		_ver("%s: le entran" % n, golpes >= espera, "%d de %d %s" % [golpes, espera, momentos])
		_ver("  y termina en el piso, adentro", k.global_position.y == 0.0 and arena.en_el_ring(k.global_position), "%s %s" % [hizo, k.global_position])
	# con F a todo, no entra ninguno
	for n: String in ["arado", "tren1", "ventarron", "peso_muerto", "revuelo"]:
		await _fase_2({"tren1": 15.0, "ventarron": 10.0, "peso_muerto": 13.0}.get(n, 7.0), -4.0)
		k._atacar(n)
		k.ataca = false
		var tope := 0
		while k.estado == "ataque" and tope < 1300:
			_defenderse()
			for o: Node in e.get_children():
				if o is TiroKuroyama and o.global_position.distance_to(arana.global_position) < 4.4 or o is OlaPiso and absf(o.scale.x - (arana.global_position - o.global_position).length()) < 1.2:
					arana.desvio.pedir()
			await physics_frame
			tope += 1
		_ver("%s: con F se frena" % n, desvios > 0 and golpes == 0, "%d desvíos, %d golpes %s" % [desvios, golpes, momentos])


func _palanca() -> void:
	await _fase_2(7.0)
	k._atacar("volteada")
	while k.estado == "ataque" and not arana.agarrada:
		await physics_frame
	_ver("la palanca la levanta", arana.agarrada)
	var alto := 0.0
	for i in 200:
		await physics_frame
		alto = maxf(alto, arana.global_position.y)
	_ver("y la tira", not arana.agarrada and alto > 7.0, alto)
	await _fase_2(7.0)
	k._atacar("volteada")
	while k.estado == "ataque" and k.combate.t < 2.46:
		_defenderse()
		await physics_frame
	arana.salto.pedir(Vector3.ZERO)
	await _espera(0.35)
	_ver("saltando queda clavado", k.estado == "abierto" and k.modelo.animador.current_animation == "clavado6" and not arana.agarrada, [k.estado, golpes])
	await _espera(0.5)
	var antes := k.vida.actual
	_ver("se lo puede rematar", arana.remate.probar())
	await _espera(RemateArana.TOTAL)
	_ver("el remate le entra", k.vida.actual < antes, antes - k.vida.actual)
	await _espera(3.0)
	_ver("sigue peleando", k.estado in ["ronda", "ataque", "descanso"], k.estado)


## Colgada del techo, de la pared o afuera del ring, la va a buscar volando.
func _caza() -> void:
	for caso: Array in [["techo", Vector3(2, 0.1, 4), Vector3(2, 21.5, 3)], ["pared", Vector3(-10, 0.1, 0), Vector3(-36, 8, 0)]]:
		await _fase_2(8.0)
		await _enganchar(caso[1], caso[2])
		var t := 0
		var arriba := arana.pegada
		while arana.pegada and t < 1200:
			await physics_frame
			t += 1
		_ver("la baja de: %s" % caso[0], arriba and not arana.pegada, "%.1f s, %s, %d golpes" % [t / 120.0, k.combate.nombre, golpes])
		await _espera(3.5)
		_ver("  él vuelve al ring", k.global_position.y == 0.0 and arena.en_el_ring(k.global_position), k.global_position)
	for lugar: Vector3 in [Vector3(0, -3.9, 20.5), Vector3(-30, -3.9, 20), Vector3(31, 1.6, 5)]:
		await _fase_2(8.0)
		arana.colocar(lugar)
		var t := 0
		while (not arena.en_el_ring(arana.global_position) or arana.agarrada) and t < 1400:
			await physics_frame
			t += 1
		_ver("de %s la mete en el ring" % lugar, t < 1400, "%.1f s, %d golpes" % [t / 120.0, golpes])
		await _espera(3.0)
		_ver("  los dos adentro", k.global_position.y == 0.0 and arena.en_el_ring(k.global_position) and arana.global_position.y > -0.3, [k.global_position, arana.global_position])
	# con F se lo saca de encima
	await _fase_2(8.0)
	await _enganchar(Vector3(2, 0.1, 4), Vector3(2, 21.5, 3))
	k.combate.cortar()
	k._atacar("caza")
	k.ataca = false
	while k.estado == "ataque" and k.combate.t < 1.66:
		await physics_frame
	arana.desvio.pedir()
	await _espera(0.2)
	_ver("con F lo frena arriba", desvios == 1 and golpes == 0, [desvios, golpes])
	await _espera(4.0)
	_ver("  y él baja bien", k.global_position.y == 0.0 and arena.en_el_ring(k.global_position), k.global_position)
	# vencido en el aire: cae
	await _fase_2(13.0)
	k._atacar("peso_muerto")
	await _espera(1.6)
	k.vida.recibir(Golpe.new(5000.0, 1.0, arana))
	await _espera(2.5)
	_ver("vencido volando, cae al piso", k.global_position.y == 0.0 and k.estado == "vencido", [k.global_position, k.modelo.animador.current_animation])


func _viento() -> void:
	await _fase_2(10.0, -6.0)
	var antes := arana.global_position
	k._atacar("ventarron")
	k.ataca = false
	await _espera(2.6)
	_ver("el aleteo la arrastra", arana.global_position.distance_to(antes) > 3.0, "%.1f, %d golpes" % [arana.global_position.distance_to(antes), golpes])


func _pelea2() -> void:
	await _fase_2(8.0)
	var usados := {}
	var quieto := 0.0
	var peor := 0.0
	var peor_en := ""
	var caidas := [0]
	k.cayo.connect(func() -> void: caidas[0] += 1)
	for i in 120 * 80:
		if i == 120 * 40:
			k.vida.actual = k.vida.maxima * 0.2
		if k.azar.randf() < 0.9:
			_defenderse()
		await physics_frame
		if not k.global_position.is_finite() or not k.modelo.lugar("mano_L").is_finite():
			_ver("no se rompe", false, [k.estado, k.combate.nombre, k.combate.t])
			break
		if k.estado == "ataque":
			usados[k.combate.nombre] = usados.get(k.combate.nombre, 0) + (1 if k.combate.t < 0.0085 else 0)
			quieto = 0.0
		elif k.estado not in ["cae", "panza_arriba", "se_levanta"]:
			quieto += 1.0 / 120.0
			if quieto > peor:
				peor = quieto
				peor_en = k.estado
		if i % 1800 == 1799:
			arana.colocar(Vector3(0, 0.1, 13.0 if k.global_position.z < 0.0 else -13.0))
	_ver("usa todos los combos", usados.size() >= 9, usados)
	_ver("no se queda sin atacar", peor < 4.5, "%.1f s %s" % [peor, peor_en])
	print("cae %d veces, %d desvíos, %d golpes" % [caidas[0], desvios, golpes])
	k.vida.recibir(Golpe.new(5000.0, 1.0, arana))
	await _espera(2.5)
	_ver("se lo vence", k.estado == "vencido" and k.modelo.animador.current_animation == "vencido", k.estado)
