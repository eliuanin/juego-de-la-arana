extends SceneTree
## Cada ataque de Yamori, con la araña quieta y contestando como pide: que toque, que se desvíe o se esquive, y qué le pasa a él.
## godot --headless --path juego --fixed-fps 60 --script res://jefes/gekko/pruebas/probar_ataques_gekko.gd

var fallas := 0
var e: Node3D
var arana: Arana
var gekko: Gekko


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print(("bien   " if bien else "FALLA  ") + que + ("" if bien else "  " + str(dato)))
	fallas += int(not bien)


## Cuándo pega cada golpe de este ataque, en el reloj de combate.
func _cuando(cual: String) -> Array:
	match cual:
		"pendulo":
			var t := AtaquesGekko.PENDULO
			return [(t[0] + t[1]) / 2, (t[1] + t[2]) / 2, (t[2] + t[3]) / 2]
		"pesca":
			return AtaquesGekko.PESCA.map(func(x: float) -> float: return x + AtaquesGekko.PESCA_CAE)
		"salto", "chasquidos":
			var sale: float = AtaquesGekko.SALTO_PREPARA if cual == "salto" else AtaquesGekko.CHASQUIDOS_SALE
			return [sale + gekko.combate._vuela if gekko.combate._vuela > 0.0 else INF]
	return AtaquesGekko.PISO[cual].golpes.map(func(g: Array) -> float: return g[0])


## Hace el ataque y contesta con eso. Devuelve cuánto daño entró, cuántos golpes desvió y cuántos esquivó bien.
func _hacer(cual: String, con: String, lejos := 6.0, variante := "") -> Dictionary:
	Engine.time_scale = 1.0
	if e:
		e.free()
	await physics_frame
	e = load("res://terrarios/pelea_gekko.tscn").instantiate()
	root.add_child(e)
	await physics_frame
	arana = e.get_node("Arana")
	gekko = e.get_node("Gekko")
	arana.controlada = false
	arana.vida.maxima = 1000.0
	arana.vida.actual = 1000.0
	gekko.ataca = false
	gekko.azar.seed = 5
	gekko.combate.fuerza_variante = variante
	var cuenta := {"F": 0, "bien": 0, "dano": 0.0, "fuego": 0.0, "manchas": 0, "estados": {}}
	arana.desvio.desvio.connect(func(_g: Golpe) -> void: cuenta.F += 1)
	arana.esquivo_rojo.connect(func(_j: Node) -> void: cuenta.bien += 1)
	arana.vida.golpeada.connect(func(g: Golpe) -> void: cuenta["fuego" if g.de_lejos else "dano"] += g.dano)
	arana.colocar(Vector3(0, 0, 2))
	if cual in ["pendulo", "pesca"]:
		gekko._poner(gekko.sobre(Vector3(3, 0, -3) if lejos <= 6.0 else Vector3(0, 0, 2 - lejos), Vector3.DOWN), Vector3.DOWN, Vector3.BACK)
	elif cual in ["salto", "chasquidos"]:
		gekko._poner(gekko.sobre(Vector3(0, 8, -19), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
	else:
		gekko._poner(gekko.sobre(Vector3(0, 0, 2 - lejos), Vector3.UP), Vector3.UP, Vector3.BACK)
	for i in 5:
		await physics_frame
	gekko.atacar(cual)
	var van := 0
	var antes: float = {"F": 0.09, "salta": 0.20, "costado": 0.10, "dash": 0.12}.get(con, 0.0)
	var tela := false
	var hechos := {}
	for i in 60 * 7:
		await physics_frame
		cuenta.estados[gekko.estado] = true
		cuenta.manchas = maxi(cuenta.manchas, get_nodes_in_group("fuego_piso").filter(func(f: FuegoPiso) -> bool: return f._t < FuegoPiso.DURA - FuegoPiso.SE_APAGA).size())
		if gekko.estado == "ataque" and AtaquesGekko.TANDAS.has(cual):
			if con == "tanda":
				_contestar_tanda(hechos)
		elif gekko.estado == "ataque":
			var golpes := _cuando(cual)
			if con == "tela" and gekko.combate.t > 1.0 and not tela:
				tela = true
				arana.tirar_telarana(gekko.global_position + gekko.cara * 1.2)
			if van < golpes.size() and con and (golpes[van] - gekko.combate.t + gekko.combate.frena(golpes[van])) / Gekko.RAPIDEZ <= antes:
				var alto: bool = cual == "barrida" and van == 1 and variante == "media"
				van += 1
				match "F" if alto else con:
					"F":
						arana.desvio.pedir()
					"salta":
						arana.salto.pedir()
					"costado":
						arana.salto.pedir(gekko.global_basis.x)
					"dash":
						arana.salto.pedir((arana.global_position - gekko.global_position).normalized() * Vector3(1, 0, 1))
		elif i > 5 and gekko.estado != "tirado":
			break
	return cuenta


## Un combo largo: quieta, o contestando cada golpe como pide (F, y la embestida con un dash de costado).
func _tanda(cual: String, contesta: bool) -> Dictionary:
	var c := await _hacer(cual, "no", 6.0)
	if not contesta:
		return c
	c = await _hacer(cual, "tanda", 6.0)
	return c


## Contesta el golpe que está por llegar del pedazo que va haciendo. Cada golpe, una vez.
func _contestar_tanda(hechos: Dictionary) -> void:
	var cual := gekko.combate.nombre
	var golpes: Array = AtaquesGekko.PISO[cual].golpes
	for i in golpes.size():
		var clave := "%s %d %d" % [cual, i, gekko.combate._faltan.size()]
		var falta: float = (golpes[i][0] - gekko.combate.t + gekko.combate.frena(golpes[i][0])) / Gekko.RAPIDEZ
		if hechos.has(clave) or falta < 0.0 or falta > (0.25 if cual == "embestida" else 0.09) or golpes[i][0] > gekko.combate._corta:
			continue
		hechos[clave] = true
		if cual == "embestida":
			arana.salto.pedir(gekko.global_basis.x)
		else:
			arana.desvio.pedir()


func _probar() -> void:
	var c: Dictionary
	for caso: Array in [["vaiven", 40.0, 3, 0], ["caceria", 40.0, 2, 1]]:
		c = await _tanda(caso[0], false)
		_ver("el combo %s le pega a la que se queda quieta" % caso[0], c.dano >= caso[1], c)
		c = await _tanda(caso[0], true)
		_ver("el combo %s se contesta entero" % caso[0], c.dano == 0.0 and c.F == caso[2] and c.bien == caso[3], c)
	c = await _hacer("ronda", "")
	_ver("la ronda le pega tres veces a la que se queda quieta", c.dano >= 38.0, c)
	_ver("  y el farol deja fuego", c.manchas == 1, c)
	c = await _hacer("ronda", "F")
	_ver("la ronda se desvía entera", c.F == 3 and c.dano == 0.0, c)
	_ver("  y desviado no deja fuego", c.manchas == 0 and c.fuego == 0.0, c)
	c = await _hacer("ronda", "F", 6.0, "tarde")
	_ver("también con el farol tardando", c.F == 3 and c.dano == 0.0, c)
	c = await _hacer("ronda", "", 6.0, "tarde")
	_ver("y si no hace nada le pega igual", c.dano >= 38.0, c)
	c = await _hacer("barrida", "", 6.0, "ras")
	_ver("la barrida le pega dos veces", c.dano >= 30.0, c)
	c = await _hacer("barrida", "salta", 6.0, "ras")
	_ver("la barrida al ras se salta, y vale", c.bien == 2 and c.dano == 0.0, c)
	_ver("  la segunda vuelta deja un anillo de fuego, y saltando ahí no quema", c.manchas > 10 and c.fuego == 0.0, c)
	c = await _hacer("barrida", "F", 6.0, "ras")
	_ver("y las dos vueltas al ras se desvían", c.F == 2 and c.dano == 0.0, c)
	_ver("  y desviada la segunda no queda fuego", c.fuego == 0.0, c)
	c = await _hacer("barrida", "F", 6.0, "media")
	_ver("también si la segunda viene alta", c.F == 2 and c.dano == 0.0, c)
	c = await _hacer("embestida", "F", 12.0)
	_ver("la embestida es roja: con F no se frena", c.F == 0 and c.dano >= 24.0, c)
	c = await _hacer("barrida", "salta", 6.0, "media")
	_ver("la vuelta a media altura se desvía", c.F == 1 and c.bien == 1 and c.dano == 0.0, c)
	_ver("  y desviada apaga el reguero", get_nodes_in_group("fuego_piso").all(func(f: FuegoPiso) -> bool: return f._t >= FuegoPiso.DURA - FuegoPiso.SE_APAGA), c)
	c = await _hacer("barrida", "salta", 9.0, "ras")
	_ver("también de lejos", c.bien == 2 and c.dano == 0.0, c)
	c = await _hacer("embestida", "", 12.0)
	_ver("la embestida se lleva puesta a la que se queda", c.dano >= 24.0, c)
	c = await _hacer("embestida", "costado", 12.0)
	_ver("la embestida se esquiva de costado, y vale", c.bien == 1 and c.dano == 0.0, c)
	c = await _hacer("pendulo", "")
	_ver("el péndulo le pega tres veces", c.dano >= 40.0, c)
	c = await _hacer("pendulo", "F")
	_ver("el péndulo se desvía las tres", c.F == 3 and c.dano == 0.0, c)
	c = await _hacer("pesca", "")
	_ver("la pesca le pega dos veces", c.dano >= 40.0, c)
	c = await _hacer("pesca", "F")
	_ver("desviarle la pesca lo baja y lo deja abierto", c.F == 1 and c.dano == 0.0 and gekko.estado == "abierto", [c, gekko.estado])
	for cual: String in ["pendulo", "pesca"]:
		c = await _hacer(cual, "", 19.0)
		_ver("de lejos, desde el techo, el farol del %s no llega" % cual, c.dano <= 14.0, c)
	c = await _hacer("salto", "")
	_ver("el salto le pega", c.dano >= 20.0, c)
	c = await _hacer("salto", "F")
	_ver("desviarlo lo deja abierto", c.F == 1 and c.dano == 0.0 and gekko.estado == "abierto", [c, gekko.estado])
	c = await _hacer("chasquidos", "")
	_ver("después de los tres chasquidos pega fuerte", c.dano >= 32.0, c)
	c = await _hacer("chasquidos", "F")
	_ver("y eso no se desvía", c.F == 0 and c.dano >= 32.0, c)
	c = await _hacer("chasquidos", "dash")
	_ver("pero un dash a último momento lo esquiva", c.dano == 0.0, c)
	c = await _hacer("chasquidos", "tela")
	_ver("con una telaraña antes del tercero se cae", c.dano == 0.0 and gekko.estado == "abierto", [c, gekko.estado])
	_ver("y queda en el piso, derecho", gekko.global_position.y < 0.05 and gekko.global_basis.y.y > 0.95, gekko.global_transform)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
