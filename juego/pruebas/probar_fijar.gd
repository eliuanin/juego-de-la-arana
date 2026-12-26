extends SceneTree
## Fijar la cámara en el enemigo: teclas, giro alrededor, hacia dónde mira la araña y cuándo se suelta.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_fijar.gd

var arana: Arana
var esc: Node3D
var cam: CamaraArana
var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


func _tecla(codigo: Key, apretada: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = codigo
	e.pressed = apretada
	Input.parse_input_event(e)


func _rueda(boton: MouseButton, apretada: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = boton
	e.pressed = apretada
	Input.parse_input_event(e)


func _tocar(codigo: Key) -> void:
	_tecla(codigo, true)
	await _esperar(0.05)
	_tecla(codigo, false)
	await _esperar(0.05)


func _plano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func _hacia() -> Vector3:
	return _plano(esc.global_position - arana.global_position)


## Cuántos grados se aparta la cámara de la línea araña-enemigo.
func _desvio_camara() -> float:
	return rad_to_deg(_plano(-cam.global_basis.z).angle_to(_hacia()))


func _desvio_arana() -> float:
	return rad_to_deg(arana.global_basis.z.angle_to(_hacia()))


func _en_pantalla(p: Vector3) -> bool:
	return not cam.is_position_behind(p) and Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(cam.unproject_position(p))


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.2)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	cam = e.get_node("CamaraArana")
	arana.vida.inmortal = true
	esc.set_physics_process(false)
	esc.global_position = Vector3(0, 0, 3)
	esc.rotation.y = PI / 2.0
	arana.colocar(Vector3(6, 0, 3))
	await _esperar(0.5)

	_comprobar(cam.fijado == null and arana.fijado == null, "empieza sin fijar")
	await _tocar(KEY_Q)
	_comprobar(cam.fijado == esc and arana.fijado == esc, "Q fija al escorpión")
	await _esperar(1.5)
	_comprobar(_desvio_camara() < 3.0, "la cámara queda detrás de la araña mirándolo (a %.1f grados)" % _desvio_camara())
	_comprobar(_desvio_arana() < 5.0, "la araña lo mira (a %.1f grados)" % _desvio_arana())

	# caminar al costado da la vuelta alrededor
	var peor_cam := 0.0
	var peor_arana := 0.0
	var visible := true
	var vuelta := 0.0
	var cerca := INF
	var lejos := 0.0
	var antes := _hacia()
	_tecla(KEY_D, true)
	for i in 120 * 14:
		await physics_frame
		vuelta += rad_to_deg(antes.signed_angle_to(_hacia(), Vector3.UP))
		antes = _hacia()
		cerca = minf(cerca, antes.length())
		lejos = maxf(lejos, antes.length())
		peor_cam = maxf(peor_cam, _desvio_camara())
		peor_arana = maxf(peor_arana, _desvio_arana())
		visible = visible and _en_pantalla(esc.global_position + Vector3.UP) and _en_pantalla(arana.global_position + Vector3.UP)
	_tecla(KEY_D, false)
	_comprobar(absf(vuelta) > 360.0, "con D da la vuelta entera alrededor (%.0f grados, entre %.1f y %.1f de distancia)" % [vuelta, cerca, lejos])
	_comprobar(lejos - cerca < 0.8, "sin irse alejando ni acercando")
	_comprobar(peor_cam < 15.0, "la cámara lo acompaña (lo peor, %.1f grados)" % peor_cam)
	_comprobar(peor_arana < 20.0, "caminando de costado no le saca la vista (lo peor, %.1f grados)" % peor_arana)
	_comprobar(visible, "los dos se ven todo el tiempo")

	# dash a los costados
	for tecla: Key in [KEY_A, KEY_D]:
		arana.colocar(Vector3(6, 0, 3))
		await _esperar(1.5)
		var desde := arana.global_position
		var der := cam.global_basis.x
		_tecla(tecla, true)
		await _esperar(0.02)
		_tecla(KEY_SHIFT, true)
		await _esperar(0.03)
		_tecla(KEY_SHIFT, false)
		var t := 0.0
		while not arana.salto.esquivando() and t < 0.2:
			t += 1.0 / 120
			await physics_frame
		_tecla(tecla, false)
		await _esperar(0.35)
		var d := (arana.global_position - desde).dot(der) * (1 if tecla == KEY_D else -1)
		_comprobar(absf(d - SaltoArana.DISTANCIA) < 0.35, "el dash con %s va para ese lado y recorre lo mismo (%.2f)" % [OS.get_keycode_string(tecla), d])

	# corriendo mira hacia donde corre; al atacar o desviar se da vuelta
	for que: String in ["atacar", "desviar"]:
		arana.colocar(Vector3(6.5, 0, 4.5))
		await _esperar(1.0)
		_tecla(KEY_SHIFT, true)
		_tecla(KEY_S, true)
		await _esperar(0.65)
		_comprobar(_desvio_arana() > 120.0, "corriendo para atrás le da la espalda (%.0f grados)" % _desvio_arana())
		_tecla(KEY_S, false)
		_tecla(KEY_SHIFT, false)
		if que == "atacar":
			arana.katana.atacar()
			while not arana.katana.en_corte():
				await physics_frame
		else:
			arana.desvio.pedir()
			await _esperar(0.15)
		_comprobar(_desvio_arana() < 40.0, "y al %s ya está de frente (%.0f grados)" % [que, _desvio_arana()])
		await _esperar(0.8)

	# por encima: sin latigazos
	arana.colocar(Vector3(5, 7, 3))
	arana.en_aire = true
	arana.velocity = Vector3(-16, 4, 0)
	var giro_antes := cam._actual.x
	var rapido := 0.0
	for i in 120:
		await physics_frame
		rapido = maxf(rapido, absf(cam._actual.x - giro_antes) * 120)
		giro_antes = cam._actual.x
	_comprobar(arana.global_position.x < -1.0, "cruza por encima del escorpión (x %.1f)" % arana.global_position.x)
	_comprobar(rapido < 270.0, "pasándole por encima la cámara no pega un latigazo (%.0f grados por segundo)" % rapido)
	await _esperar(1.5)
	_comprobar(_desvio_camara() < 5.0, "y después se acomoda (a %.1f grados)" % _desvio_camara())

	# trepada
	arana.colocar(Vector3(24.6, 6, -2.5))
	await _esperar(2.0)
	_comprobar(arana.global_position.y > 5.0 and _en_pantalla(esc.global_position + Vector3.UP) and _en_pantalla(arana.global_position), "trepada al saliente alto se ven los dos")

	# de espaldas a la cueva
	var terrario: Terrario = e.get_node("Terrario")
	var techo: Node3D = e.get_node("Terrario/Modelo/SalientesFondo/CuevaTecho")
	arana.colocar(Vector3(1, 0, -13))
	await _esperar(1.5)
	_comprobar(terrario.escondida(techo), "el techo de la cueva no tapa a la araña")
	arana.colocar(Vector3(1, 0, 9))
	await _esperar(1.5)
	_comprobar(not terrario.escondida(techo), "y vuelve a verse cuando no molesta")

	# el mouse
	var g := cam.giro
	var a := cam.altura
	var m := InputEventMouseMotion.new()
	m.button_mask = MOUSE_BUTTON_MASK_RIGHT
	m.relative = Vector2(200, 40)
	Input.parse_input_event(m)
	await _esperar(0.1)
	_comprobar(absf(cam.giro - g) < 1.0 and cam.altura > a + 5.0, "el mouse sube y baja la cámara, sin sacarla del enemigo")

	# soltar
	await _tocar(KEY_Q)
	_comprobar(cam.fijado == null and arana.fijado == null and not cam._marca.visible, "Q de nuevo lo suelta")
	_comprobar(absf(cam.giro) <= 180.0 and absf(cam.giro - cam._actual.x) < 5.0, "y la cámara queda donde estaba")
	arana.colocar(Vector3(6, 0, 3))
	await _esperar(0.5)
	_tecla(KEY_D, true)
	await _esperar(0.6)
	_comprobar(arana.global_basis.z.angle_to(cam.global_basis.x) < deg_to_rad(10), "suelta, camina mirando hacia donde va, como siempre")
	_tecla(KEY_D, false)

	# con la vista de lejos
	await _tocar(KEY_Q)
	await _tocar(KEY_C)
	_comprobar(cam.fijado == null and not cam.siguiendo, "C lo suelta y va a la vista de lejos")
	await _tocar(KEY_Q)
	_comprobar(cam.fijado == esc and cam.siguiendo, "Q desde la vista de lejos vuelve y fija")

	# fijar y soltar muchas veces con la rueda, que además gira un poco: la cámara no se va para atrás
	await _tocar(KEY_Q)
	await _esperar(1.0)
	var distancia := cam.distancia
	var peor := 0.0
	arana.colocar(Vector3(6, 0, 3))
	await _esperar(0.5)
	for vez in 20:
		_rueda(MOUSE_BUTTON_WHEEL_DOWN, true)
		_rueda(MOUSE_BUTTON_WHEEL_DOWN, false)
		await _esperar(0.05)
		_rueda(MOUSE_BUTTON_MIDDLE, true)
		_rueda(MOUSE_BUTTON_WHEEL_DOWN, true)
		await _esperar(0.05)
		_rueda(MOUSE_BUTTON_MIDDLE, false)
		_rueda(MOUSE_BUTTON_WHEEL_DOWN, true)
		await _esperar(0.5)
		peor = maxf(peor, cam.global_position.distance_to(arana.global_position))
	_comprobar(is_equal_approx(cam.distancia, distancia) and peor < 13.0, "fijar y soltar 20 veces con la rueda no aleja la cámara (%.1f, lo peor %.1f)" % [cam.distancia, peor])
	await _esperar(0.5)
	_rueda(MOUSE_BUTTON_WHEEL_DOWN, true)
	await _esperar(0.5)
	_comprobar(cam.distancia > distancia, "girando solo la rueda sigue alejando")
	cam.distancia = cam.distancia_max
	cam.soltar()
	var afuera := 0.0
	for vuelta_n in 12:
		arana.colocar(Vector3(0, 0, 19))
		cam.giro = vuelta_n * 30.0
		await _esperar(0.4)
		var c := cam.global_position
		afuera = maxf(afuera, c.distance_to(c.clamp(Terrario.INTERIOR.position, Terrario.INTERIOR.end)))
	_comprobar(afuera < 8.5, "alejada del todo, contra la pared no se va lejos del terrario (%.1f)" % afuera)
	cam.distancia = distancia
	await _tocar(KEY_Q)

	# al morir
	esc.set_physics_process(true)
	esc.vida.recibir(Golpe.new(9999, 1, arana))
	await _esperar(0.1)
	_comprobar(cam.fijado == null, "cuando muere se suelta solo")
	await _tocar(KEY_Q)
	_comprobar(cam.fijado == null, "y no se puede fijar a un muerto")

	# en la casa, con el muñeco
	e.queue_free()
	await _esperar(0.1)
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await _esperar(0.2)
	await _tocar(KEY_Q)
	cam = casa.get_node("CamaraArana")
	_comprobar(cam.fijado == casa.get_node("Muneco"), "en la casa fija al muñeco")
	casa.get_node("Muneco").free()
	await _esperar(0.1)
	_comprobar(cam.fijado == null, "y si desaparece, se suelta")

	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit(fallas)
