extends SceneTree
## Cuánto tarda la araña en arrancar, frenar y dar la vuelta, y qué tan parejo camina por paredes y techo.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_movilidad.gd

const PASO := 1.0 / 120

var arana: Arana
var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


func _ubicar(lugar := Vector3(3, 0, -1)) -> void:
	arana.direccion = Vector2.ZERO
	arana.corriendo = false
	arana.colocar(lugar)
	arana.rotation.y = 0.0
	await _esperar(0.5)


## Cuánto pasa hasta que se cumpla, en segundos.
func _hasta(listo: Callable, tope := 2.0) -> float:
	var t := 0.0
	while not listo.call() and t < tope:
		await physics_frame
		t += PASO
	return t


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await _esperar(0.3)
	arana = casa.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	for nombre: String in ["EntradaEscorpion", "EntradaSapo", "Muneco"]:
		casa.get_node(nombre).free()

	# en el piso
	for corre: bool in [false, true]:
		var como := "corriendo" if corre else "caminando"
		var tope: float = arana.velocidad_correr if corre else arana.velocidad
		await _ubicar(Vector3(-3, 0, -1))
		arana.corriendo = corre
		arana.direccion = Vector2(1, 0)
		var t := await _hasta(func() -> bool: return arana.velocity.x > tope * 0.95)
		_comprobar(t < 0.20, "%s arranca en %.2f s" % [como, t])
		await _esperar(0.3)
		arana.direccion = Vector2(-1, 0)
		t = await _hasta(func() -> bool: return arana.velocity.x < -tope * 0.95)
		_comprobar(t < 0.30, "%s da la vuelta en %.2f s" % [como, t])
		await _esperar(0.3)
		var x := arana.global_position.x
		arana.direccion = Vector2.ZERO
		t = await _hasta(func() -> bool: return arana.velocity.length() < 0.05)
		_comprobar(t < 0.20, "%s frena en %.2f s y patina %.2f" % [como, t, absf(arana.global_position.x - x)])
	await _ubicar()
	arana.direccion = Vector2(0.02, -1)
	var g := await _hasta(func() -> bool: return arana.global_basis.z.angle_to(Vector3(0, 0, -1)) < deg_to_rad(20))
	_comprobar(g < 0.25, "queda mirando para el otro lado en %.2f s" % g)

	# saltar justo después de pasarse del borde
	var caja := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(5, 3, 5)
	caja.add_child(forma)
	casa.add_child(caja)
	caja.global_position = Vector3(0, 1.5, 0)
	await _ubicar(Vector3(0, 3.05, 0))
	arana.direccion = Vector2(1, 0)
	await _hasta(func() -> bool: return arana.en_aire)
	await _esperar(0.05)
	arana.salto.pedir()
	await _esperar(0.03)
	_comprobar(arana.velocity.y > 5.0, "recién pasada del borde todavía salta (sube a %.1f)" % arana.velocity.y)
	await _esperar(0.2)
	arana.salto.pedir()
	await _esperar(0.03)
	_comprobar(arana.velocity.y < 8.0, "pero en el aire no salta dos veces")
	await _ubicar(Vector3(0, 3.05, 0))
	arana.direccion = Vector2(1, 0)
	await _hasta(func() -> bool: return arana.en_aire)
	await _esperar(0.2)
	arana.salto.pedir()
	await _esperar(0.03)
	_comprobar(arana.velocity.y < 0.0, "ni si ya hace rato que cae")
	caja.free()

	# rozando la pared no se trepa sin querer; de frente sí
	for grados: float in [50.0, 40.0]:
		await _ubicar(Vector3(23, 0, -4))
		arana.direccion = Vector2.from_angle(deg_to_rad(grados))
		await _esperar(1.2)
		_comprobar(not arana.pegada, "caminando a %.0f grados contra la pared se desliza, no se trepa" % grados)
	await _ubicar(Vector3(22, 0, -1))
	arana.direccion = Vector2.from_angle(deg_to_rad(15.0))
	await _esperar(1.0)
	_comprobar(arana.pegada, "casi de frente se trepa")

	# subir, pasar al techo y dar la vuelta en el techo, mirando cuánto pega de golpe el cuerpo
	arana.direccion = Vector2(1, 0)
	var salto_giro := 0.0
	var salto_lugar := 0.0
	var antes := arana.patas.global_transform
	var techo := false
	for i in 700:
		await physics_frame
		if arana.pegada and arana._normal_pared.y < -0.9 and not techo:
			techo = true
			arana.direccion = Vector2(-1, 0)
		var ahora := arana.patas.global_transform
		salto_giro = maxf(salto_giro, rad_to_deg(antes.basis.get_rotation_quaternion().angle_to(ahora.basis.get_rotation_quaternion())))
		salto_lugar = maxf(salto_lugar, antes.origin.distance_to(ahora.origin))
		antes = ahora
		if techo and i % 60 == 0:  # en el techo cambia de lado todo el tiempo
			arana.direccion = -arana.direccion if arana._punto_pared.x < 19.0 else Vector2(-1, 0)
	_comprobar(techo and arana.pegada, "sube la pared y pasa al techo")
	_comprobar(salto_giro < 15.0, "el cuerpo no gira de golpe entre superficies (%.0f grados en un paso)" % salto_giro)
	_comprobar(salto_lugar < 0.25, "ni pega saltos de lugar (%.2f en un paso)" % salto_lugar)

	# trepando con Shift va más rápido y gasta
	await _ubicar(Vector3(22, 0, -1))
	arana.direccion = Vector2(1, 0)
	await _hasta(func() -> bool: return arana.pegada)
	await _esperar(0.4)
	arana.direccion = Vector2(0, 1)
	await _esperar(0.3)
	var z := arana._punto_pared.z
	await _esperar(0.4)
	var lento := (arana._punto_pared.z - z) / 0.4
	arana.estamina.llenar()
	arana.corriendo = true
	await _esperar(0.3)
	z = arana._punto_pared.z
	await _esperar(0.4)
	var rapido := (arana._punto_pared.z - z) / 0.4
	_comprobar(rapido > lento * 1.4 and arana.estamina.actual < 95.0, "trepando camina a %.1f y con Shift a %.1f, gastando (queda %.0f)" % [lento, rapido, arana.estamina.actual])

	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
