extends SceneTree
## Salto para arriba y esquive (dash) para cualquier lado, con su estamina: medidas, cortes, golpes y teclas.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_salto.gd

const R := Golpe.Resultado
const LIBRE := Vector3(3, 0, -1)  # lejos del muñeco: cerca, se da vuelta para mirarlo

var arana: Arana
var muneco: Muneco
var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


func _ubicar(lugar := LIBRE) -> void:
	arana.colocar(lugar)
	arana.direccion = Vector2.ZERO
	arana.rotation.y = 0.0
	await _esperar(0.9)


## Salta y devuelve [altura, tiempo en el aire, distancia recorrida].
func _saltar() -> Array:
	var desde := arana.global_position
	var alto := 0.0
	var t := 0.0
	arana.salto.pedir()
	await physics_frame
	await physics_frame
	while arana.en_aire and t < 3.0:
		alto = maxf(alto, arana.global_position.y - desde.y)
		t += 1.0 / 120
		await physics_frame
	var d := arana.global_position - desde
	return [alto, t, Vector2(d.x, d.z).length()]


func _golpe(desviable := true) -> int:
	var g := Golpe.new(10, 1, muneco)
	g.desviable = desviable
	arana.vida.recibir(g)
	return g.resultado


func _tecla(codigo: Key, apretada: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = codigo
	e.pressed = apretada
	Input.parse_input_event(e)


## Un toque corto del botón del dash: lo hace al soltarlo.
func _toque_dash() -> void:
	_tecla(KEY_SHIFT, true)
	await _esperar(0.05)
	_tecla(KEY_SHIFT, false)
	await _esperar(0.06)


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	muneco = casa.get_node("Muneco")
	muneco.palo.activo = false
	arana.controlada = false
	arana.vida.inmortal = true

	# salto
	await _ubicar()
	var s := await _saltar()
	_comprobar(absf(s[0] - 2.4) < 0.12 and absf(s[1] - 0.73) < 0.05, "salta %.2f de alto y está %.2f s en el aire" % [s[0], s[1]])
	_comprobar(s[2] < 0.1, "parada sube derecho (se corre %.2f)" % s[2])
	await _ubicar()
	arana.direccion = Vector2(0, 1)
	await _esperar(0.3)
	s = await _saltar()
	_comprobar(s[2] > 2.0, "caminando salta para adelante (%.2f)" % s[2])
	await _ubicar()
	arana.salto.pedir()
	await _esperar(0.3)
	arana.desvio.pedir()
	await _esperar(0.05)
	_comprobar(not arana.desvio.activo(), "en el aire no desvía")
	_comprobar(_golpe() == R.RECIBIDO, "saltar no protege de los golpes")
	await _ubicar()
	arana.salto.pedir()
	await _esperar(0.2)
	var enganches := [0]
	arana.telarana.pegada.connect(func(_p: Vector3, _n: Vector3, _c: Node3D) -> void: enganches[0] += 1)
	arana.tirar_telarana(arana.global_position + Vector3(0, 5, 0))
	await _esperar(0.3)
	_comprobar(enganches[0] == 1, "en pleno salto puede tirar la telaraña")
	await _esperar(2.5)
	_comprobar(arana.pegada, "y queda pegada al techo")
	arana.soltarse()
	await _esperar(2.0)
	_comprobar(not arana.en_aire, "al soltarse termina en el piso")

	# esquive para los dos lados
	for lado: float in [-1.0, 1.0]:
		await _ubicar()
		var desde := arana.global_position
		var alto := 0.0
		arana.salto.pedir(Vector3(lado, 0, 0))
		await physics_frame
		await physics_frame
		var t := 0.0
		while arana.salto.esquivando():
			alto = maxf(alto, arana.global_position.y - desde.y)
			t += 1.0 / 120
			await physics_frame
		await _esperar(0.1)
		var d := arana.global_position - desde
		_comprobar(absf(d.x - lado * 3.0) < 0.2 and absf(d.z) < 0.1, "esquiva %.2f en %.2f s, subiendo %.2f" % [d.x, t, alto])
		_comprobar(absf(arana.rotation.y) < 0.1, "sin darse vuelta")
	await _ubicar()
	var x := arana.global_position.x
	var esquives := [0]
	arana.salto.esquive.connect(func() -> void: esquives[0] += 1)
	for i in 3:
		arana.salto.pedir(Vector3.LEFT)
		await _esperar(0.27)
	_comprobar(esquives[0] == 2, "tocando tres veces seguidas salen dos (%d)" % esquives[0])
	_comprobar(absf(x - arana.global_position.x - 6.0) < 0.4, "los dos juntos recorren %.2f" % (x - arana.global_position.x))
	await _esperar(0.5)
	arana.salto.pedir(Vector3.LEFT)
	await _esperar(0.05)
	_comprobar(arana.salto.esquivando(), "pasada la espera, sí")
	await _ubicar(Vector3(-25.0, 0, 1))
	arana.salto.pedir(Vector3.LEFT)
	await _esperar(0.5)
	_comprobar(arana.global_position.x > -26.0, "contra el vidrio no lo atraviesa (x %.2f)" % arana.global_position.x)

	# protección del esquive
	await _ubicar()
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(0.05)
	_comprobar(_golpe() == R.IGNORADO, "al arrancar el esquive el golpe no la toca")
	_comprobar(_golpe(false) == R.RECIBIDO and arana.aturdida(), "salvo el que no se puede desviar, que la frena")
	await _ubicar()
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(0.17)
	_comprobar(_golpe() == R.RECIBIDO, "al terminar el esquive ya la pueden tocar")

	# con el golpe del muñeco de verdad
	await _ubicar(muneco.global_position + Vector3(2.4, 0, 0))
	arana.rotation.y = -PI / 2
	await _esperar(1.0)
	var toques := [0]
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: toques[0] += 1)
	muneco.palo.activo = true
	while muneco.palo.parte != PaloMuneco.Parte.AVISO:
		await physics_frame
	muneco.palo.activo = false
	await _esperar(0.90)
	arana.salto.pedir(Vector3(0, 0, 1))
	await _esperar(0.5)
	_comprobar(toques[0] == 0, "esquiva el palo del muñeco")
	var hacia := muneco.global_position - arana.global_position
	hacia.y = 0.0
	_comprobar(arana.global_basis.z.angle_to(hacia) < deg_to_rad(55), "y queda mirándolo (a %.0f grados)" % rad_to_deg(arana.global_basis.z.angle_to(hacia)))

	# corta la preparación de un ataque, no el corte
	await _ubicar()
	arana.katana.atacar()
	await _esperar(0.05)
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(0.03)
	_comprobar(arana.salto.esquivando() and not arana.katana.atacando(), "corta la preparación del ataque")
	await _ubicar()
	arana.katana.atacar()
	while not arana.katana.en_corte():
		await physics_frame
	arana.salto.pedir()
	await physics_frame
	await physics_frame
	_comprobar(arana.katana.en_corte() and not arana.en_aire, "en pleno corte espera")
	for i in 30:
		if arana.en_aire:
			break
		await physics_frame
	_comprobar(arana.en_aire, "y salta apenas termina")
	await _ubicar()
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(0.22)
	arana.katana.atacar()
	await _esperar(0.03)
	_comprobar(arana.katana.atacando(), "después de esquivar ataca en el acto")

	# las teclas
	arana.controlada = true
	await _ubicar()
	_tecla(KEY_SPACE, true)
	await _esperar(0.1)
	_comprobar(arana.en_aire, "Espacio salta")
	_tecla(KEY_SPACE, false)
	for tecla: Key in [KEY_A, KEY_D]:
		await _ubicar()
		var der := root.get_camera_3d().global_basis.x
		_tecla(tecla, true)
		await physics_frame
		await physics_frame
		await _toque_dash()
		var va := arana.velocity.normalized().dot(der)
		_comprobar(arana.salto.esquivando() and va * (1 if tecla == KEY_D else -1) > 0.95, "un toque de Shift con %s esquiva para ese lado de la pantalla" % OS.get_keycode_string(tecla))
		_tecla(tecla, false)
		await _esperar(0.8)

	for tecla: Key in [KEY_W, KEY_S]:
		await _ubicar()
		var adelante := -root.get_camera_3d().global_basis.z
		adelante = Vector3(adelante.x, 0, adelante.z).normalized()
		_tecla(tecla, true)
		await physics_frame
		await physics_frame
		await _toque_dash()
		var va := arana.velocity.normalized().dot(adelante)
		_comprobar(arana.salto.esquivando() and not arana.en_aire and va * (1 if tecla == KEY_W else -1) > 0.95, "un toque de Shift con %s esquiva para ese lado de la pantalla" % OS.get_keycode_string(tecla))
		_tecla(tecla, false)
		await _esperar(0.8)
	# sin dirección, el toque de Shift se tira para atrás
	await _ubicar()
	var atras := root.get_camera_3d().global_basis.z
	atras = Vector3(atras.x, 0, atras.z).normalized()
	await _toque_dash()
	_comprobar(arana.salto.esquivando() and arana.velocity.normalized().dot(atras) > 0.95, "un toque de Shift sin dirección se tira para atrás")
	await _esperar(0.8)
	# Espacio con dirección salta, no esquiva
	await _ubicar()
	_tecla(KEY_D, true)
	await physics_frame
	await physics_frame
	_tecla(KEY_SPACE, true)
	await _esperar(0.1)
	_comprobar(arana.en_aire and not arana.salto.esquivando(), "Espacio con D salta, no esquiva")
	_tecla(KEY_SPACE, false)
	_tecla(KEY_D, false)
	await _esperar(0.8)
	# Shift mantenido corre y no esquiva
	await _ubicar()
	_tecla(KEY_W, true)
	_tecla(KEY_SHIFT, true)
	await _esperar(0.5)
	_comprobar(arana.corriendo and not arana.salto.esquivando() and Vector2(arana.velocity.x, arana.velocity.z).length() > arana.velocidad + 0.5, "Shift mantenido corre (%.1f) y no esquiva" % Vector2(arana.velocity.x, arana.velocity.z).length())
	_tecla(KEY_SHIFT, false)
	await _esperar(0.1)
	_comprobar(not arana.salto.esquivando(), "y al soltarlo después de correr no esquiva")
	_tecla(KEY_W, false)
	await _esperar(0.8)
	await _ubicar()
	_tecla(KEY_SHIFT, true)
	_tecla(KEY_W, true)
	await _esperar(0.4)
	_tecla(KEY_SPACE, true)
	await _esperar(0.1)
	_comprobar(arana.en_aire and not arana.salto.esquivando(), "corriendo para adelante, Espacio salta lejos")
	_tecla(KEY_SPACE, false)
	_tecla(KEY_W, false)
	_tecla(KEY_SHIFT, false)
	await _esperar(1.0)

	# estamina
	arana.controlada = false
	await _ubicar()
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(0.1)
	_comprobar(is_equal_approx(arana.estamina.actual, EstaminaArana.MAXIMO - EstaminaArana.DASH), "el dash gasta estamina (queda %.0f)" % arana.estamina.actual)
	await _esperar(3.0)
	_comprobar(is_equal_approx(arana.estamina.actual, EstaminaArana.MAXIMO), "y se recarga sola")
	arana.estamina.actual = EstaminaArana.DASH - 5.0
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(0.05)
	_comprobar(not arana.salto.esquivando(), "sin estamina no sale el dash")
	await _ubicar()
	arana.salto.pedir()
	await _esperar(0.1)
	_comprobar(arana.en_aire and is_equal_approx(arana.estamina.actual, EstaminaArana.MAXIMO), "saltar no gasta")
	await _esperar(1.0)

	# seda: la telaraña gasta de su propia barra, no de la estamina
	await _ubicar()
	var tiradas := 0
	for i in 4:
		arana.colocar(LIBRE)
		await _esperar(1.0)
		arana.seda.actual = EstaminaArana.MAXIMO - SedaArana.TELARANA * i
		var antes := arana.seda.actual
		arana.tirar_telarana(arana.global_position + Vector3(8, 3, 0))
		tiradas += int(arana.seda.actual < antes)
	_comprobar(tiradas == 3, "con la seda llena salen tres telarañas y la cuarta no (%d)" % tiradas)
	_comprobar(is_equal_approx(arana.estamina.actual, EstaminaArana.MAXIMO), "la telaraña no gasta estamina")

	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit(fallas)
