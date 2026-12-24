extends SceneTree
## La estocada del aguijón busca sola al enemigo: de costado, alto, bajo, en movimiento y fijado.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_aguijon_apunta.gd

const PASO := 1.0 / 120.0

var arana: Arana
var muneco: Muneco
var golpes := 0
var fallas := 0
var peor_brazo := 0.0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


## El muñeco en "donde", visto desde la araña, que mira a +X. "va": a qué velocidad se mueve.
func _tirar(donde: Vector3, va := Vector3.ZERO) -> bool:
	arana.katana.cancelar()
	arana.velocity = Vector3.ZERO
	arana.global_position = Vector3(-6, 0, 0)
	arana.rotation.y = PI / 2
	arana.patas.apoyar()
	arana.estamina.llenar()
	muneco.global_position = Vector3(-6, 0, 0) + donde - va * 260 * PASO
	for i in 90:
		await physics_frame
	golpes = 0
	arana.katana.atacar()
	arana.katana.apretado = true
	for i in 330:
		if i == 260:
			arana.katana.apretado = false
		muneco.global_position += va * PASO
		await physics_frame
		if arana.katana.atacando():
			for b in arana.patas.brazos:
				peor_brazo = maxf(peor_brazo, arana.patas._estirada(b))
	return golpes == 1


## Con el teclado, y la cámara corrida esos grados del muñeco.
func _jugar(corrida: float) -> bool:
	arana.katana.cancelar()
	arana.velocity = Vector3.ZERO
	arana.global_position = Vector3(-6, 0, 0)
	muneco.global_position = Vector3(-0.5, 0, 0)
	arana.patas.apoyar()
	arana.estamina.llenar()
	var cam := root.get_camera_3d()
	for i in 60:
		await physics_frame
	var f := -cam.global_basis.z
	cam.giro += rad_to_deg(angle_difference(atan2(f.x, f.z), PI / 2)) + corrida
	for i in 60:
		await physics_frame
	golpes = 0
	_tecla(true)
	for i in 330:
		if i == 260:
			_tecla(false)
		await physics_frame
	return golpes == 1


func _tecla(apretada: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_J
	e.pressed = apretada
	Input.parse_input_event(e)


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	muneco = casa.get_node("Muneco")
	arana.controlada = false
	arana.llevar_sombrero(true)
	muneco.palo.activo = false
	muneco.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)

	_ver("de frente", await _tirar(Vector3(5, 0, 0)))
	_ver("40 grados de costado", await _tirar(Vector3(cos(0.7), 0, sin(0.7)) * 5.5))
	_ver("cruzándose de costado, a 3 por segundo", await _tirar(Vector3(5.5, 0, 0), Vector3(0, 0, 3)))
	_ver("y más rápido, a 6 por segundo", await _tirar(Vector3(5.5, 0, 0), Vector3(0, 0, 6)))
	_ver("más alto que ella", await _tirar(Vector3(4.5, 2.2, 0)))
	_ver("más bajo", await _tirar(Vector3(4.5, -1.3, 0)))
	_ver("a la espalda no: no gira sola hasta allá", not await _tirar(Vector3(-5, 0, 0)))
	arana.fijado = muneco
	_ver("a la espalda, pero fijado: sí", await _tirar(Vector3(-5, 0, 0)))
	arana.fijado = null
	_ver("lejos no llega", not await _tirar(Vector3(10, 0, 0)))
	for i in 90:
		await physics_frame
	_ver("la inclinación se va sola", absf(arana.katana.inclinacion) < 0.01)
	arana.controlada = true
	_ver("jugando, con la cámara 40 grados corrida, se acomoda", await _jugar(40.0))
	_ver("con la cámara para otro lado, sale para donde mira la cámara", not await _jugar(120.0))
	_ver("las manos no se sueltan de la katana", peor_brazo <= 1.0, peor_brazo)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
