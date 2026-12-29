extends SceneTree
## Cada combo de Kiyohime, con la araña quieta y contestando: que toque, que se desvíe, y qué le pasa a ella.
## godot --headless --path juego --fixed-fps 60 --script res://jefes/serpiente/pruebas/probar_pelea_serpiente.gd [-- parte]
## Partes: piso, combos, techo, abrazo, turnos, larga, cambio, furia, furia_techo, campana, furia_larga, choques, saltos, fijada, paredes. Sin parte, todas.

var fallas := 0
var e: Node3D
var arana: Arana
var ella: Kiyohime


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print(("bien   " if bien else "FALLA  ") + que + ("" if bien else "  " + str(dato)))
	fallas += int(not bien)


func _armar(donde: Vector3) -> void:
	Engine.time_scale = 1.0
	if e:
		e.free()
	await physics_frame
	e = load("res://terrarios/pelea_serpiente.tscn").instantiate()
	root.add_child(e)
	await physics_frame
	arana = e.get_node("Arana")
	ella = e.get_node("Kiyohime")
	arana.controlada = false
	arana.vida.maxima = 1000.0
	arana.vida.actual = 1000.0
	ella.ataca = false
	ella.azar.seed = 5
	arana.colocar(ella.global_position * Vector3(1, 0, 1) + donde)
	for i in 5:
		await physics_frame


## Hace el combo y contesta con eso. Devuelve qué pasó.
func _hacer(cual: String, con: String, donde: Vector3, techo := false) -> Dictionary:
	var furiosa := AtaquesKiyohime.FASE2.has(cual)
	await _armar(donde)
	if furiosa:
		await _enfurecer(donde)
	if techo:
		arana.tirar_telarana(Vector3(arana.global_position.x, Terrario.INTERIOR.end.y, arana.global_position.z))
		for i in 480:
			await physics_frame
			if arana.pegada:
				break
	var c := {"F": 0, "dano": 0.0, "golpes": 0, "rojo": 0, "pegada": arana.pegada, "vida": ella.vida.actual, "cuando": [], "estira": 1.0, "salto": 0.0}
	arana.desvio.desvio.connect(func(_g: Golpe) -> void:
		c.F += 1
		c.cuando.append(snappedf(ella.combate.t, 0.01)))
	arana.esquivo_rojo.connect(func(_j: Node) -> void: c.rojo += 1)
	arana.vida.golpeada.connect(func(g: Golpe) -> void:
		c.dano += g.dano
		c.golpes += 1
		c.cuando.append(snappedf(ella.combate.t, 0.01)))
	ella.atacar(cual)
	var golpes: Array = (AtaquesKiyohime.FASE2 if furiosa else AtaquesKiyohime.FASE1)[cual].golpes
	var van := 0
	var antes := {"F": 0.09, "dash": 0.14, "salta": 0.22}.get(con, 0.0) as float
	for i in 120 * 8:
		var vieja := ella.modelo.cuerpo.cabeza.origin
		await physics_frame
		c.salto = maxf(c.salto, ella.modelo.cuerpo.cabeza.origin.distance_to(vieja))
		c.estira = maxf(c.estira, ella.modelo.cuerpo.estira)
		if ella.estado != "ataque":
			break
		if van < golpes.size() and con and golpes[van].a - ella.combate.t <= (0.30 if con == "dash" and golpes[van].get("rojo", false) else antes):
			van += 1
			match con:
				"F":
					arana.desvio.pedir()
				"dash":
					var hacia := Vector3.RIGHT
					if furiosa and golpes[van - 1].con == "caida":  # para el costado de donde le va a caer, como haría cualquiera
						var g := ella.modelo.cuerpo.guia
						hacia = (arana.global_position - ella.to_global(Vector3(g.x, 0, g.y))).cross(Vector3.UP).normalized()
					arana.salto.pedir(hacia)
				"salta":
					arana.salto.pedir()
	c.saca = ella.vida.actual - c.vida
	c.estado = ella.estado
	c.vuelve = ella.modelo.cuerpo.afuera()
	return c


const DONDE := {"desprecio": Vector3(1, 0, 15), "bicho": Vector3(12, 0, 3), "tesoro": Vector3(2, 0, 7.5), "leyenda": Vector3(-3, 0, 15),
	"fuera": Vector3(4, 0, 28), "paciencia": Vector3(-2, 0, 14)}


func _combos() -> void:
	for cual: String in DONDE:
		var golpes: Array = AtaquesKiyohime.FASE1[cual].golpes
		var c := await _hacer(cual, "", DONDE[cual])
		_ver("%s le pega a la que se queda quieta" % cual, c.golpes >= 2, c)
		c = await _hacer(cual, "F", DONDE[cual])
		var rojos := golpes.filter(func(g: Dictionary) -> bool: return g.get("rojo", false)).size()
		_ver("  y se desvía entero", c.F == golpes.size() - rojos and c.golpes == rojos, c)
		if cual == "fuera":
			_ver("  las piedras le vuelven", c.saca <= -20.0, c)
		if cual == "paciencia":
			_ver("  y le cuesta casi toda la postura", ella.postura.gastada >= 4.9, ella.postura.gastada)
	for donde: Vector3 in [Vector3(-12, 0, 3), Vector3(-9, 0, 11), Vector3(13, 0, -2)]:
		var c := await _hacer("bicho", "F", donde)
		_ver("la cola llega también a %s" % donde, c.F == 3, c)
	var c := await _hacer("bicho", "salta", DONDE.bicho)
	_ver("los coletazos se saltan", c.golpes == 0 or c.cuando.all(func(x: float) -> bool: return x > 2.5), c)
	for cual: String in ["desprecio", "paciencia"]:
		c = await _hacer(cual, "dash", DONDE[cual])
		_ver("%s se esquiva con dash" % cual, c.golpes <= int(cual == "paciencia"), c)  # tres seguidas: el dash no alcanza para todas


func _techo() -> void:
	for cual: String in ["desprecio", "fuera"]:
		for donde: Vector3 in [Vector3(2, 0, 14), Vector3(-6, 0, 26)]:
			var c := await _hacer(cual, "", donde, true)
			_ver("%s, en el techo a %s" % [cual, donde], c.pegada and c.golpes >= 1, c)
			_ver("  y la baja", not arana.pegada, "")
			c = await _hacer(cual, "F", donde, true)
			_ver("  y colgada se desvía entero", c.F == AtaquesKiyohime.FASE1[cual].golpes.size() and c.golpes == 0, c)


func _abrazo() -> void:
	var c := await _hacer("leyenda", "", Vector3(-3, 0, 15))
	_ver("el abrazo agarra, aprieta y suelta", c.golpes == 3 and not arana.agarrada, c)
	_ver("  y queda desenrollada", c.vuelve > 20.0, c.vuelve)
	for donde: Vector3 in [Vector3(-3, 0, 15), Vector3(14, 0, 8), Vector3(-20, 0, 12), Vector3(8, 0, 25)]:
		c = await _hacer("leyenda", "", donde)
		var anillo := ella.modelo.cuerpo.anillo
		_ver("agarra en %s" % donde, c.cuando.any(func(x: float) -> bool: return x > 4.0), [c, anillo])
	c = await _hacer("leyenda", "dash", Vector3(-3, 0, 15))
	_ver("con un dash se sale, y vale", c.rojo == 1 and not c.cuando.any(func(x: float) -> bool: return x > 4.0), c)
	for i in 120 * 7:
		await physics_frame
	var k := ella.modelo.cuerpo
	_ver("después vuelve a enroscarse igual", k.afuera() == 0.0 and ella.estado == "vigila" and k.vertebras[CuerpoSerpiente.AIRE].origin.y > 4.0, [k.afuera(), ella.estado, k.vertebras[11].origin])


func _turnos() -> void:
	for cual: String in DONDE:
		var s := await _hacer(cual, "", DONDE[cual])
		var estaba := ella.estado
		var tarda := 0
		while ella.modelo.cuerpo.afuera() > Kiyohime.CASI and tarda < 1200:
			await physics_frame
			tarda += 1
		_ver("%s sin parry: no se queda, vuelve a la campana en %.1f s" % [cual, tarda / 120.0], estaba == "vigila" and tarda < 260, [estaba, s])
	var c := await _hacer("desprecio", "F", Vector3(1, 0, 15))
	_ver("con parry la cabeza queda en el piso", ella.estado == "descanso", ella.estado)
	for i in 80:
		await physics_frame
	var boca := ella.boca()
	_ver("  de verdad", ella.modelo.cuerpo.cabeza.origin.y < 1.6, ella.modelo.cuerpo.cabeza.origin)
	arana.colocar(boca * Vector3(1, 0, 1) + Vector3(2.6, 0, -1.5))
	arana.rotation.y = -PI / 2
	var antes := ella.vida.actual
	arana.katana.atacar()
	for i in 80:
		await physics_frame
	_ver("  y ahí le entran los cortes", antes - ella.vida.actual > 4.0, antes - ella.vida.actual)
	await _armar(Vector3(0, 0, 6.6))
	arana.rotation.y = PI
	antes = ella.vida.actual
	arana.katana.atacar()
	for i in 80:
		await physics_frame
	_ver("en el cuerpo la hoja pica", antes - ella.vida.actual > 0.0 and antes - ella.vida.actual < 4.0, antes - ella.vida.actual)
	arana.mover(Vector2(0, -1)) if arana.has_method("mover") else null
	await _armar(Vector3(0, 0, 14))
	ella.gastar(ella.vida.postura())
	for i in 80:
		await physics_frame
	_ver("sin postura cae, y se la puede rematar", ella.estado == "rota" and ella.se_remata(), ella.estado)
	var eje := ella.ejes_remate()
	arana.colocar((eje * Vector3(3.5, 0, -1.5)) * Vector3(1, 0, 1))
	antes = ella.vida.actual
	_ver("  de costado sale", arana.remate.probar())
	for i in 420:
		await physics_frame
	_ver("  y le saca lo del remate", is_equal_approx(antes - ella.vida.actual, ella.vida.maxima * RemateArana.PARTE), antes - ella.vida.actual)
	# pelea sola: que elija según el lugar
	for caso: Array in [[Vector3(0, 0, 14), "desprecio"], [Vector3(12, 0, 2), "bicho"], [Vector3(0, 0, 7), "tesoro"], [Vector3(0, 0, 27), "fuera"]]:
		await _armar(caso[0])
		ella.ataca = true
		for i in 120 * 5:
			await physics_frame
			if ella.estado == "ataque":
				break
		_ver("en %s elige %s" % caso, ella.combate.nombre == caso[1], ella.combate.nombre)


func _larga() -> void:
	# una pelea larga sin que nada se rompa
	await _armar(Vector3(0, 0, 14))
	ella.ataca = true
	arana.vida.maxima = 100000.0
	arana.vida.actual = 100000.0
	var hizo := {}
	var va := 0
	var antes := ""
	for i in 120 * 60:
		await physics_frame
		if i == 120 * 15:
			ella.vida.actual = 600.0
		if ella.estado == "vigila" and antes != "vigila":
			ella._enojo += 40.0
			arana.colocar(ella.global_position * Vector3(1, 0, 1) + Vector3([-14, 0, 6, 12, 3][va % 5], 0, [6, 15, 6.5, 9, 27][va % 5]))
			va += 1
		antes = ella.estado
		if ella.estado == "ataque":
			hizo[ella.combate.nombre] = true
		var o := ella.modelo.cuerpo.cabeza.origin
		if not o.is_finite():
			_ver("la cabeza no se pierde", false, i)
			break
	_ver("en una pelea larga hace los seis", hizo.size() == 6, hizo)
	ella.vida.recibir(Golpe.new(5000.0, 1.0, arana))
	for i in 300:
		await physics_frame
	_ver("con un golpe enorme baja hasta la mitad, y cambia", ella.estado in ["muda", "rota", "ataque"] and ella.vida.actual == 500.0, [ella.estado, ella.vida.actual])


## La lleva a la fase 2, con la araña quieta ahí.
func _enfurecer(donde: Vector3) -> void:
	ella.vida.actual = 500.0
	for i in 120 * 6:
		await physics_frame
		if ella.fase == 2 and ella._t > 0.9:
			break
	arana.colocar(ella.global_position * Vector3(1, 0, 1) + donde)
	for i in 5:
		await physics_frame


func _cambio() -> void:
	await _armar(Vector3(0, 0, 14))
	await _enfurecer(Vector3(0, 0, 14))
	_ver("a media vida cambia de fase", ella.fase == 2 and ella.estado == "ronda", ella.estado)
	_ver("  con la capucha abierta y las dos cintas sueltas", ella.modelo.capucha > 0.9 and ella.modelo.desatada, ella.modelo.capucha)
	var de := ella.modelo.cuerpo.guia
	for i in 480:
		await physics_frame
	_ver("  y se va de la campana", ella.modelo.cuerpo.guia.distance_to(de) > 5.0, ella.modelo.cuerpo.guia)
	ella.gastar(ella.vida.postura())
	for i in 80:
		await physics_frame
	_ver("  sin postura también cae", ella.se_remata() and ella.modelo.cuerpo.cabeza.origin.y < 2.0, [ella.estado, ella.modelo.cuerpo.cabeza.origin])
	ella.vida.recibir(Golpe.new(5000.0, 1.0, arana))
	for i in 300:
		await physics_frame
	_ver("y muere", ella.estado == "muerta" and ella.modelo.cuerpo.cabeza.origin.y < 2.0, ella.estado)


const DONDE2 := {"cobra": Vector3(3, 0, 12), "cintas": Vector3(-6, 0, 18), "persecucion": Vector3(10, 0, 24), "caida": Vector3(-8, 0, 32), "abrazo": Vector3(2, 0, 16)}


func _furia() -> void:
	for cual: String in DONDE2:
		var golpes: Array = AtaquesKiyohime.FASE2[cual].golpes
		var rojos := golpes.filter(func(g: Dictionary) -> bool: return g.get("rojo", false)).size()
		var c := await _hacer(cual, "", DONDE2[cual])
		_ver("%s le pega a la que se queda quieta" % cual, c.golpes >= golpes.size() - 1, c)
		_ver("  sin parry no se queda en el piso", c.estado == "ronda", c.estado)
		c = await _hacer(cual, "F", DONDE2[cual])
		_ver("  y se desvía entero", c.F == golpes.size() - rojos and c.golpes == rojos, c)
		_ver("  con parry sí", c.estado == "descanso", c.estado)
		if rojos:
			c = await _hacer(cual, "dash", DONDE2[cual])
			_ver("  y lo rojo se esquiva con un dash, y vale", c.rojo == 1, c)


## Cada tanto vuelve a la campana, y se queda dos segundos con la cabeza en el piso, desde donde esté.
func _campana() -> void:
	for donde: Vector3 in [Vector3(0, 0, 14), Vector3(24, 0, 30), Vector3(-24, 0, 20)]:
		await _armar(donde)
		await _enfurecer(donde)
		for i in 360:
			await physics_frame
		ella._van = Kiyohime.DESCANSA_CADA
		ella.ataca = true
		while ella.estado == "ronda":
			await physics_frame
		_ver("después de unos combos vuelve a la campana", ella.estado == "vuelve", ella.estado)
		var tarda := 0
		while ella.estado == "vuelve":
			await physics_frame
			tarda += 1
		_ver("  llega en %.1f s" % (tarda / 120.0), tarda < 120 * 5, tarda)
		var c := ella.modelo.cuerpo
		var vueltas := 0.0
		for i in range(CuerpoSerpiente.AIRE + 1, CuerpoSerpiente.CUANTAS):
			var de := Vector2(c.vertebras[i - 1].origin.x, c.vertebras[i - 1].origin.z)
			var hasta := Vector2(c.vertebras[i].origin.x, c.vertebras[i].origin.z)
			if hasta.length() < 6.0:
				vueltas += absf(de.angle_to(hasta)) / TAU
		_ver("  enroscada entera alrededor", vueltas > 2.2, vueltas)
		var quieta := 0
		var cerca := 0.0
		var vida := ella.vida.actual
		while ella.estado == "descanso":
			await physics_frame
			var o := ella.modelo.cuerpo.cabeza.origin
			quieta += int(o.y < 1.7)
			cerca = maxf(cerca, Vector2(o.x, o.z).length())
			if quieta == 30:
				arana.colocar(ella.boca() * Vector3(1, 0, 1) + Vector3(2.6, 0, -1.5))
				arana.rotation.y = -PI / 2
				arana.katana.atacar()
		_ver("  descansa unos dos segundos, con la cabeza abajo", quieta > 200 and quieta < 280, quieta / 120.0)
		_ver("  al lado de la campana", cerca < 17.0, cerca)
		_ver("  le entran los cortes", vida - ella.vida.actual > 4.0, vida - ella.vida.actual)
		_ver("  y sigue la pelea", ella.estado == "ronda", ella.estado)


func _furia_techo() -> void:
	for cual: String in ["cobra", "cintas"]:
		var c := await _hacer(cual, "F", Vector3(4, 0, 18), true)
		_ver("%s llega al techo, y colgada se desvía" % cual, c.pegada and c.F == 3 and c.golpes == 0, c)


func _furia_larga() -> void:
	await _armar(Vector3(0, 0, 14))
	arana.vida.maxima = 100000.0
	arana.vida.actual = 100000.0
	await _enfurecer(Vector3(0, 0, 14))
	ella.ataca = true
	var hizo := {}
	var va := 0
	var antes := ""
	var afuera := -INF
	for i in 120 * 60:
		await physics_frame
		if i == 120 * 25:
			ella.vida.actual = 200.0
		if ella.estado == "ronda" and antes != "ronda":
			var g := ella.modelo.cuerpo.guia
			var p := ella.adentro(g + (Vector2(0, 15) - g).normalized().rotated(0.5 * (va % 3 - 1)) * [9.0, 19.0, 27.0][va % 3], 2.0)
			arana.colocar(ella.to_global(Vector3(p.x, 0, p.y)))
			va += 1
		antes = ella.estado
		if ella.estado == "ataque":
			hizo[ella.combate.nombre] = true
		var o := ella.to_global(ella.modelo.cuerpo.cabeza.origin)
		afuera = maxf(afuera, maxf(absf(o.x) - 42.0, absf(o.z) - 30.0))
	_ver("en una pelea larga hace los cinco", hizo.size() == 5, hizo)
	_ver("y la cabeza no sale del vidrio", afuera < 0.0, afuera)


## Lo más bajo de una malla, con el esqueleto como está. Uno de cada tantos vértices, sin la lengua.
func _mas_bajo(malla: MeshInstance3D, puntos: Array) -> float:
	var huesos := malla.get_node(malla.skeleton) as Skeleton3D
	var pone: Array[Transform3D] = []
	for i in malla.skin.get_bind_count():
		pone.append(huesos.get_bone_global_pose(huesos.find_bone(malla.skin.get_bind_name(i))) * malla.skin.get_bind_pose(i))
	var bajo := INF
	var abre := malla.get_blend_shape_value(0) if malla.mesh.get_blend_shape_count() else 0.0
	for p: Array in puntos:
		var x: Vector3 = p[0].lerp(p[2], abre)
		var y := 0.0
		for q: Array in p[1]:
			y += (pone[q[0]] * x).y * q[1]
		bajo = minf(bajo, y)
	return bajo


func _puntos_de(malla: MeshInstance3D) -> Array:
	var datos := malla.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var abierta := v
	if malla.mesh.get_blend_shape_count():
		abierta = malla.mesh.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]
	var por: int = datos[Mesh.ARRAY_BONES].size() / v.size()
	var puntos := []
	for i in range(0, v.size(), 11):
		var lleva := []
		for j in range(i * por, i * por + por):
			if datos[Mesh.ARRAY_WEIGHTS][j] > 0.0:
				lleva.append([datos[Mesh.ARRAY_BONES][j], datos[Mesh.ARRAY_WEIGHTS][j]])
		if not str(malla.skin.get_bind_name(lleva[0][0])).begins_with("lengua"):
			puntos.append([v[i], lleva, abierta[i]])
	return puntos


## Que muerda el piso sin atravesarlo, y que la capucha tampoco se hunda.
func _piso() -> void:
	for cual: String in ["desprecio", "leyenda", "cobra", "persecucion", "caida", "abrazo"]:
		var furiosa := cual in DONDE2
		await _armar(DONDE2[cual] if furiosa else DONDE[cual])
		if furiosa:
			await _enfurecer(DONDE2[cual])
		var mallas := {}
		for n: String in ["cara", "boca", "capucha"] if furiosa else ["cara", "boca", "antifaz"]:
			var malla := ella.modelo.find_child(n, true, false) as MeshInstance3D
			mallas[malla] = _puntos_de(malla)
		ella.atacar(cual)
		var bajo := {}
		for i in 120 * 8:
			await physics_frame
			if i % 4 == 0:
				for malla: MeshInstance3D in mallas:
					bajo[malla.name] = minf(bajo.get(malla.name, INF), _mas_bajo(malla, mallas[malla]))
			if ella.estado != "ataque" and ella.estado != "descanso":
				break
		_ver("%s: la cabeza no atraviesa el piso" % cual, bajo.values().min() > -0.45, bajo)
		_ver("  y llega a tocarlo", minf(bajo.cara, bajo.boca) < 0.4, bajo)


## Cayéndole encima resbala para un costado sin atravesarla, y ella no se atraviesa a sí misma.
func _choques() -> void:
	for fase: int in [1, 2]:
		await _armar(Vector3(0, 0, 24))
		if fase == 2:
			await _enfurecer(Vector3(0, 0, 24))
		var metidas := []
		var trabadas := []
		for v: int in [0, 18, 24, 30, 36, 42, 48]:
			for i in 40:
				await physics_frame
			var c := ella.modelo.cuerpo
			arana.colocar(ella.to_global((c.vertebras[v].origin if v else c.cabeza.origin) + Vector3.UP * 4.5))
			for i in 260:
				await physics_frame
				if not arana.en_aire:
					break
			var p := ella.to_local(arana.global_position) + Vector3.UP
			for j in CuerpoSerpiente.CUANTAS:
				if p.distance_to(c.vertebras[j].origin) < c.radios[j] + 0.5 and not v in metidas:
					metidas.append(v)
			if arana.en_aire:
				trabadas.append(v)
		_ver("fase %d: le cae encima y termina al lado, no adentro" % fase, metidas.is_empty(), metidas)
		_ver("  ni se queda trabada arriba", trabadas.is_empty(), trabadas)
		var junto := INF
		var donde := ""
		await _armar(Vector3(-3, 0, 15))
		if fase == 2:
			await _enfurecer(Vector3(2, 0, 16))
		ella.atacar("abrazo" if fase == 2 else "leyenda")
		for i in 120 * 7:
			await physics_frame
			var c := ella.modelo.cuerpo
			if i % 6 or ella.combate._i == 1 and ella.estado == "ataque":  # la cola, en pleno latigazo, puede rozar el cuello
				continue
			for j in CuerpoSerpiente.CUANTAS:
				for k in range(j + CuerpoSerpiente.VECINAS, CuerpoSerpiente.CUANTAS, 2):
					var x := c.vertebras[j].origin.distance_to(c.vertebras[k].origin) / (c.radios[j] + c.radios[k])
					if x < junto:
						junto = x
						donde = "%s %.2f: %d con %d" % [ella.estado, ella._t, j, k]
		_ver("  y ella no se mete en sí misma", junto > 0.7, [junto, donde])


## Suelta, frenando después de ir para atrás, no puede dispararse: antes aparecía de golpe en la otra punta.
func _saltos() -> void:
	await _armar(Vector3(0, 0, 24))
	await _enfurecer(Vector3(0, 0, 24))
	for i in 120 * 6:  # que tenga huella para desandar
		await physics_frame
	ella.se_mueve = false
	var c := ella.modelo.cuerpo
	var peor := 0.0
	for i in 120 * 6:
		var antes := c.guia
		if i % 240 < 40:
			c.acelera = FuriaKiyohime.ACELERA
			c.retroceder(1.0 / 120.0, 9.0)
		await physics_frame
		peor = maxf(peor, c.guia.distance_to(antes))
	_ver("suelta no salta de un lado al otro", peor < 1.0, peor)


## Con la cámara fija en la fase 2, apretar para adelante va hacia donde está ella, no hacia la campana.
func _fijada() -> void:
	await _armar(Vector3(0, 0, 24))
	await _enfurecer(Vector3(0, 0, 24))
	for i in 120 * 3:
		await physics_frame
	var d := ella.donde_esta() - ella.global_position
	arana.colocar(ella.donde_esta() + Vector3(d.z, 0, -d.x).normalized() * 12.0 if d.length() > 1.0 else ella.donde_esta() + Vector3(12, 0, 0))
	for i in 10:
		await physics_frame
	arana.fijado = ella
	arana.controlada = true
	var desde := arana.global_position
	var hacia := (ella.donde_esta() - desde) * Vector3(1, 0, 1)
	Input.action_press("mover_adelante")
	for i in 60:
		await physics_frame
	Input.action_release("mover_adelante")
	var fue := (arana.global_position - desde) * Vector3(1, 0, 1)
	_ver("fijada camina hacia la serpiente", fue.length() > 1.0 and fue.angle_to(hacia) < deg_to_rad(25), [fue, hacia])
	arana.fijado = null
	arana.controlada = false


## La araña contra cada pared: ella igual le llega, sin meterse en el vidrio.
func _paredes() -> void:
	for donde: Vector3 in [Vector3(-41, 0, 0), Vector3(41, 0, 0), Vector3(0, 0, 29)]:
		await _armar(Vector3(0, 0, 24))
		await _enfurecer(Vector3(0, 0, 24))
		var zona := Terrario.INTERIOR  # el de esta pecera, ya armada
		arana.colocar(donde)
		ella.ataca = true
		var golpes := [0]
		arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes[0] += 1)
		var fuera := 0.0
		var c := ella.modelo.cuerpo
		for i in 120 * 14:
			await physics_frame
			for x in c.vertebras:
				var p := ella.to_global(x.origin)
				fuera = maxf(fuera, maxf(absf(p.x) - zona.end.x, absf(p.z) - zona.end.z))
		_ver("contra la pared %s le llega" % donde, golpes[0] > 0, golpes[0])
		_ver("  sin salirse del vidrio", fuera <= 0.0, fuera)


func _probar() -> void:
	var partes := OS.get_cmdline_user_args()
	if partes.is_empty():
		partes = ["piso", "combos", "techo", "abrazo", "turnos", "larga", "cambio", "furia", "furia_techo", "campana", "furia_larga", "choques", "saltos", "fijada", "paredes"]
	for p in partes:
		await call("_" + p)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
