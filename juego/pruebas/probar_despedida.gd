extends SceneTree
## Cómo muere cada jefe: la cámara lo muestra, sale del terrario, recién ahí aparece el cartel, y después la araña
## vuelve a ser del jugador. También que se pueda saltear y que cada muerte haga lo suyo.
## godot --headless --fixed-fps 60 --path juego --script res://pruebas/probar_despedida.gd -- [sapo|mantis|escorpion|gekko|gekko_salteada|serpiente|serpiente_salteada]

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in roundi(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _armar(cual: String) -> Node3D:
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(e)
	var jefe: Node3D = e.jefe
	jefe.ataca = false
	await _esperar(2.5)
	e.con_despedida = true
	jefe.vida.defensa = Callable()
	return e


func _matar(e: Node3D) -> void:
	e.jefe.vida.recibir(Golpe.new(99999.0, 1.0, e.arana))


func _afuera(e: Node3D) -> bool:
	return not Terrario.INTERIOR.grow(1.0).has_point(root.get_camera_3d().global_position - e.get_node("Terrario").global_position)


## La escena entera, hasta que la araña vuelve. Devuelve cuánto duró.
func _entera(e: Node3D) -> float:
	var arana: Arana = e.arana
	arana.vida.veneno = 50.0
	_matar(e)
	await _esperar(0.1)
	_ver(is_instance_valid(e.despedida) and not e.cartel.visible, "empieza la escena, y el cartel todavía no está")
	_ver(not arana.controlada and arana.vida.inmortal and arana.vida.veneno == 0.0, "la araña no se maneja y nada la mata")
	arana.vida.recibir(Golpe.new(9999.0))
	_ver(arana.vida.actual > 0.0, "aunque le pegue algo que quedó en el aire")
	var dura := 0.1
	var salio_con_cartel := false
	while is_instance_valid(e.despedida) and dura < 40.0:
		await physics_frame
		dura += 1.0 / Engine.physics_ticks_per_second
		if e.cartel.visible and not salio_con_cartel:
			salio_con_cartel = true
			_ver(_afuera(e), "el cartel aparece con la cámara afuera del terrario")
			_ver(e.jefe.adios.lista, "y ya terminó de morir")
	_ver(salio_con_cartel and dura < (31.0 if e.jefe is Gekko else 28.0), "la escena termina sola (%.1f s)" % dura)
	_ver(arana.controlada and not arana.vida.inmortal, "la araña vuelve a ser del jugador")
	await _esperar(2.0)
	_ver(not _afuera(e) and e.cartel.visible and e._otra_lista, "la cámara volvió con ella, y Enter empieza de nuevo")
	return dura


func _saltear(cual: String) -> void:
	print("salteada")
	var e := await _armar(cual)
	_matar(e)
	await _esperar(0.3)
	await _enter()
	_ver(is_instance_valid(e.despedida) and not e.cartel.visible, "apretar enseguida no la saltea")
	await _esperar(1.5)
	await _enter()
	_ver(e.cartel.visible and e.arana.controlada, "Enter la saltea: cartel y control ya")
	await _esperar(1.0)
	_ver(not is_instance_valid(e.despedida) and not _afuera(e), "y la cámara está con la araña")
	await _esperar(24.0 if cual == "gekko" else 12.0)  # el gekko camina entero hasta la ventana
	_ver(e.jefe.adios.lista, "la muerte siguió sola hasta el final")
	e.free()


func _enter() -> void:
	for apretada: bool in [true, false]:
		var t := InputEventKey.new()
		t.physical_keycode = KEY_ENTER
		t.pressed = apretada
		Input.parse_input_event(t)
		await _esperar(0.05)


func _probar() -> void:
	var pide := OS.get_cmdline_user_args()
	for cual: String in ["sapo", "mantis", "escorpion"]:
		if pide and cual not in pide:
			continue
		print("---- ", cual)
		await call("_" + cual)
		await _saltear(cual)
	if not pide or "gekko" in pide:
		print("---- gekko")
		await _gekko()
	if not pide or "gekko_salteada" in pide:
		await _saltear("gekko")
	if not pide or "serpiente" in pide:
		print("---- serpiente")
		await _serpiente()
	if not pide or "serpiente_salteada" in pide:
		await _saltear("serpiente")
	if pide and pide[0].begins_with("serpiente"):
		print("%d fallas" % fallas)
		quit(fallas)
		return
	print("suelta")
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await _esperar(1.0)
	_matar(e)
	await _esperar(0.1)
	_ver(e.cartel.visible and not e.jefe.adios, "una escena suelta sigue como siempre: cartel en el momento")
	print("%d fallas" % fallas)
	quit(fallas)


func _sapo() -> void:
	var e := await _armar("sapo")
	await _entera(e)
	var m: Node3D = e.jefe.modelo
	var antes: Transform3D = m._huesos.get_bone_global_pose(m._cabeza)
	await _esperar(1.0)
	_ver(m.vivo == 0.0 and antes.is_equal_approx(m._huesos.get_bone_global_pose(m._cabeza)), "es de piedra: ni respira")
	var rana: Node3D = e.jefe.adios._rana
	_ver(rana.global_position.distance_to(m.lugar_cabeza()) < 0.6, "la ranita está en la cabeza")
	_ver(e.jefe.lluvia._gotas.emitting and not e.arana.mojada, "llueve, y no moja a la araña")
	await _estatua(e)
	e.free()
	print("en el aire")
	e = await _armar("sapo")
	e.jefe.atacar("salto")
	while not e.jefe._volando:
		await physics_frame
	await _esperar(0.3)
	_matar(e)
	await _esperar(0.1)
	_ver(e.jefe.adios == null and is_instance_valid(e.despedida), "si lo vencen saltando, la muerte espera a que caiga")
	await _esperar(3.0)
	_ver(e.jefe.adios != null, "y cuando cae empieza")
	e.free()


## La estatua: no se puede quedar abajo, desde cualquier lado se llega arriba, y de arriba se baja.
func _estatua(e: Node3D) -> void:
	var arana: Arana = e.arana
	var estatua: StaticBody3D = e.jefe.adios.estatua
	arana.controlada = false
	var abajo := 0
	for lugar: Vector3 in [Vector3(1.9, 0, 4.2), Vector3(-1.9, 0, 4.2), Vector3(0, 0, 0), Vector3(3, 0, 2), Vector3(5, 0, 0)]:
		arana.colocar(estatua.to_global(lugar))
		await physics_frame
		await physics_frame
		arana.salir_de_adentro(estatua)
		await _esperar(0.3)
		abajo += int(_adentro(arana, estatua))
	_ver(abajo == 0, "si le quedó encima, la araña sale para el costado")
	var sube := 0
	var baja := 0
	for i in 16:
		var d := Vector3.BACK.rotated(Vector3.UP, TAU * i / 16.0)
		arana.colocar(e.get_node("Arana")._libre_alrededor(estatua.to_global(d * 10.0)))
		await _esperar(0.3)
		var llego := false
		for k in 120 * 6:
			var va := estatua.global_position + Vector3(0, 0, 1) - arana.global_position
			arana.direccion = Vector2(va.x, va.z).normalized()
			await physics_frame
			if not arana.pegada and not arana.en_aire and arana.global_position.y > estatua.global_position.y + 5.0 and Vector2(va.x, va.z).length() < 1.5:
				llego = true
				break
		sube += int(llego)
		if not llego:
			print("    no subió desde ", i, ": ", estatua.to_local(arana.global_position), " pegada ", arana.pegada)
			continue
		var hasta := -1
		for k in 120 * 6:
			arana.direccion = Vector2(d.x, d.z)
			await physics_frame
			if not arana.pegada and not arana.en_aire and arana.global_position.y < estatua.global_position.y + 1.0:
				hasta = k
				break
		await _esperar(0.2)
		if hasta >= 0 and not _adentro(arana, estatua):
			baja += 1
		else:
			print("    no bajó hacia ", i, ": ", estatua.to_local(arana.global_position), " pegada ", arana.pegada, " aire ", arana.en_aire)
	arana.direccion = Vector2.ZERO
	_ver(sube == 16, "se sube caminando desde los 16 lados (%d)" % sube)
	_ver(baja == 16, "y se baja para los 16 lados (%d)" % baja)


func _adentro(arana: Arana, estatua: StaticBody3D) -> bool:
	var choque: CollisionShape3D = arana.get_node("Choque")
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.transform = choque.global_transform
	q.transform.basis = q.transform.basis.scaled(Vector3.ONE * 0.9)
	return arana.get_world_3d().direct_space_state.intersect_shape(q).any(func(r: Dictionary) -> bool: return r.collider == estatua)


func _mantis() -> void:
	for fase in [1, 2]:
		print("fase ", fase)
		var e := await _armar("mantis")
		var jefe: Mantis = e.jefe
		if fase == 2:
			jefe._transformarse()
			await _esperar(9.0)
		e.arana.colocar(Vector3(-15, 0, 10))
		jefe.global_position = Vector3(15, 0, -9)
		await _esperar(0.3)
		await _entera(e)
		var lejos := jefe.global_position.distance_to(e.arana.global_position)
		_ver(absf(lejos - MuerteMantis.FRENTE_A) < 1.5, "la araña se le acercó (quedó a %.1f)" % lejos)
		_ver(jefe.modelo.hunde > 0.8 and jefe.modelo.encima["cadera"].z < -0.4 and not jefe.modelo.con_hoces(), "quedó tirada de costado y sin hoces")
		e.free()


## Llega a su puesto lo venzan donde lo venzan: en el piso, con la araña en el medio, y en el techo.
func _gekko() -> void:
	for caso: Array in [["en el piso", Vector3(-14, 0, 12), Vector3.UP, Vector3(-10, 0, 5)], ["en el techo", Vector3(12, 0, -14), Vector3.DOWN, Vector3(4, 0, -17)]]:
		print(caso[0])
		var e := await _armar("gekko")
		var jefe: Gekko = e.jefe
		jefe.vida.defensa = jefe._defender
		jefe.vida.recibir(Golpe.new(99999.0, 1.0, e.arana))
		while jefe.fase == 1:
			await physics_frame
		await _esperar(0.5)
		jefe.vida.defensa = Callable()
		jefe.se_mueve = false
		jefe._poner(jefe.sobre(caso[1], caso[2]), caso[2], Vector3.BACK)
		jefe._pasar("ronda", INF)
		e.arana.colocar(caso[3])
		await _esperar(0.3)
		var menos := [INF]
		var hondo := {}
		var cada := [0]
		var medir := func() -> void:
			cada[0] += 1
			if jefe.adios and jefe.adios._paso in ["resbalando", "llegando", "de_guardia", "se_apaga"] and cada[0] % 24 == 0:
				hondo[jefe.adios._paso] = minf(hondo.get(jefe.adios._paso, 0.0), _detras_de_la_pared(jefe.modelo))
			if jefe.adios and jefe.adios._paso == "yendo":
				menos[0] = minf(menos[0], jefe.global_position.distance_to(e.arana.global_position))
		physics_frame.connect(medir)
		await _entera(e)
		physics_frame.disconnect(medir)
		var pared := Terrario.INTERIOR.position.z
		var p := jefe.global_position
		_ver(absf(p.z - pared) < 0.05 and Vector2(p.x, p.y).distance_to(jefe.adios._puesto()) < 0.1 and jefe.global_basis.y.dot(Vector3.BACK) > 0.99, "quedó pegado a la ventana %v" % p)
		_ver(menos[0] > 3.0, "la araña le abrió paso (pasó a %.1f)" % menos[0])
		var vidrio: float = (e.get_node("Terrario/VidrioVentana") as Node3D).position.z - pared
		_ver(hondo.size() == 4 and hondo.values().min() > vidrio, "nada de él atraviesa el vidrio, que está a %.2f: %s" % [vidrio, hondo])
		_ver(not jefe.cola.modelo.farol.prendido and jefe.modelo.ojos.fuerza == 0.0, "el farol y los ojos se apagaron")
		var pata: Transform3D = jefe.modelo._huesos.get_bone_global_pose(5)
		await _esperar(1.0)
		_ver(pata.is_equal_approx(jefe.modelo._huesos.get_bone_global_pose(5)), "no se mueve más")
		var tablero: Node3D = e.get_node("Terrario/Modelo/ParedDerecha/Vista")
		_ver(absf(absf((tablero.get_child(-1) as Node3D).rotation.y) - PI) < 0.02, "su tablita quedó dada vuelta")
		_ver(e.get_node("Terrario/Modelo/ParedFondo").visible, "la pared de la ventana está en su lugar")
		e.free()


## Cuánto se mete en la pared de la ventana lo más hondo de su cuerpo (negativo). La piel se calcula acá: sin pantalla
## Godot no la deforma.
func _detras_de_la_pared(m: ModeloGekko) -> float:
	var malla := m.malla("cuerpo")
	var a := malla.mesh.surface_get_arrays(0)
	var puntos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var cuales: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var por := cuales.size() / puntos.size()
	var huesos: Array[Transform3D] = []
	for b in malla.skin.get_bind_count():
		var h := malla.skin.get_bind_bone(b)
		h = h if h >= 0 else m._huesos.find_bone(malla.skin.get_bind_name(b))
		huesos.append(m._huesos.global_transform * m._huesos.get_bone_global_pose(h) * malla.skin.get_bind_pose(b))
	var menos := INF
	for v in range(0, puntos.size(), 11):
		var z := 0.0
		for k in range(v * por, v * por + por):
			if pesos[k] > 0.0:
				z += pesos[k] * (huesos[cuales[k]] * puntos[v]).z
		menos = minf(menos, z)
	return menos - Terrario.INTERIOR.position.z


## La venzan peleando, lejos, o descansando en su campana: entra todo, y se apaga todo.
func _serpiente() -> void:
	for caso: String in ["recién cambiada", "lejos", "en la campana"]:
		print(caso)
		var e := await _armar("serpiente")
		var ella: Kiyohime = e.jefe
		ella.vida.defensa = ella._defender
		ella.vida.recibir(Golpe.new(ella.vida.maxima, 1.0, e.arana))
		ella.vida.actual = ella.vida.maxima * 0.4
		while ella.fase == 1:
			await physics_frame
		await _esperar(2.0)
		ella.vida.defensa = Callable()
		if caso == "lejos":
			e.arana.colocar(Vector3(-30, 0, 20))
			ella.modelo.estirada(Vector2(-18, 38), Vector2(-1, 0))
			ella.modelo.cuerpo.suelta = true
			await _esperar(1.0)
		elif caso == "en la campana":
			ella._rodeo = 0.0
			ella._pasar("vuelve", 0.0)
			while ella.estado == "vuelve":
				await physics_frame
			await _esperar(0.8)
		var peor := {"salto": 0.0, "afuera": -INF, "por": "", "hondo": 0.0, "antes": Vector3.INF, "paso": "", "donde": ""}
		var medir := func() -> void:
			var adios := ella.adios
			if not adios:
				return
			var c := ella.modelo.cuerpo
			if adios._paso == peor.paso and peor.antes.is_finite() and c.cabeza.origin.distance_to(peor.antes) > peor.salto:
				peor.salto = c.cabeza.origin.distance_to(peor.antes)
				peor.donde = "%s %.2f" % [adios._paso, adios._t]
			peor.paso = adios._paso
			peor.antes = c.cabeza.origin
			for v in c.vertebras:
				var p := ella.position + v.origin
				var sale := maxf(absf(p.x) - 42.0, absf(p.z) - 30.0)
				if sale > peor.afuera:
					peor.afuera = sale
					peor.por = "%s %.2f %v" % [adios._paso, adios._t, p]
				peor.hondo = maxf(peor.hondo, -v.origin.y)
		physics_frame.connect(medir)
		await _entera(e)
		physics_frame.disconnect(medir)
		_ver(peor.salto < 0.45, "la cabeza no pega saltos (%.2f en %s)" % [peor.salto, peor.donde])
		_ver(peor.afuera < 0.0 and peor.hondo <= 0.0, "nada del cuerpo sale del terrario (%.1f en %s)" % [peor.afuera, peor.por])
		_ver(absf(ella.campana.global_basis.y.y) < 0.01, "la campana quedó acostada")
		_ver(ella.campana.calor == 0.0 and e.get_node("Terrario").lampara == 0.0, "la campana y la lámpara se apagaron")
		var cabeza := ella.modelo.cuerpo.cabeza
		_ver(cabeza.origin.distance_to(ella.adios._almohada(5.35)) < 0.8, "la cabeza está apoyada en la campana")
		await _esperar(1.0)
		_ver(cabeza.is_equal_approx(ella.modelo.cuerpo.cabeza), "no se mueve más")
		e.free()


func _escorpion() -> void:
	for vivas in [2, 0]:
		print("con %d crías" % vivas)
		var e := await _armar("escorpion")
		var jefe: Node3D = e.jefe
		jefe.fase = 2
		jefe._fase_tres()
		await _esperar(4.0)
		var todas: Array = jefe.crias.duplicate()
		for i in range(vivas, todas.size()):
			todas[i].vida.recibir(Golpe.new(10.0))
		jefe.set_physics_process(false)  # que no baje otras
		jefe._cuidar_crias(0.0)
		jefe.set_physics_process(true)
		jefe.colocar(Vector3(5, 0, 9), 0.0)
		var cueva := MuerteEscorpion.CUEVA
		var antes := jefe.global_position.distance_to(cueva)
		var quedan: Array = jefe.crias.duplicate()
		await _entera(e)
		var despues := jefe.global_position.distance_to(cueva)
		_ver(despues < antes - 3.0 and despues > 3.0, "se arrastró hacia la cueva y no llegó (de %.1f a %.1f)" % [antes, despues])
		if vivas:
			_ver(quedan.size() == vivas, "quedaban %d" % quedan.size())
			for c: Node3D in quedan:
				_ver(is_instance_valid(c) and not c.muerta() and c.global_position.distance_to(jefe.global_position) < 4.0 and c.global_position.y > 0.5, "la cría está en el lomo")
		else:
			_ver(jefe.adios._hacia.distance_to(cueva) > 0.5, "estiró la pinza hacia donde cayó la última")
		e.free()
