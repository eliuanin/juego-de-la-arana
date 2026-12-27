extends SceneTree
## La presentación de Kiyohime: entera, salteada en cada toma, y la corta. Siempre queda lista para pelear.
## godot --headless --path juego --fixed-fps 60 --script res://jefes/serpiente/pruebas/probar_entrada_serpiente.gd

var fallas := 0
var e: Node3D
var arana: Arana
var ella: Kiyohime
var presentada := 0


func _initialize() -> void:
	_probar()


func _ver(bien: bool, texto: String) -> void:
	print(("bien   " if bien else "FALLA  ") + texto)
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in roundi(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _armar(otra_vez: bool) -> void:
	if e:
		e.free()
	await physics_frame
	e = load("res://terrarios/pelea_serpiente.tscn").instantiate()
	root.add_child(e)
	arana = e.get_node("Arana")
	ella = e.get_node("Kiyohime")
	ella.ataca = false
	await _esperar(0.1)
	presentada = 0
	ella.se_presento.connect(func() -> void: presentada += 1)
	ella.entrar(otra_vez)


func _enter() -> void:
	for apretada: bool in [true, false]:
		var t := InputEventKey.new()
		t.physical_keycode = KEY_ENTER
		t.pressed = apretada
		Input.parse_input_event(t)
		await _esperar(0.05)


func _lista(como: String) -> void:
	_ver(presentada == 1, como + ": se presentó una sola vez (%d)" % presentada)
	_ver(arana.controlada and ella.estado == "vigila" and not ella.entrada, como + ": la araña se maneja y ella vigila")
	_ver(e.get_node("Terrario").lampara == 1.0 and e.get_node("Textos").visible and arana.get_node("Pantalla").visible, como + ": luz y barras")
	await _esperar(2.0)
	var c := ella.modelo.cuerpo
	_ver(c.afuera() == 0.0 and c._casa and c.tesoro == Vector2.ZERO and not ella._choque_rosca.disabled, como + ": enroscada en su campana")
	_ver(Terrario.INTERIOR.grow(1.0).has_point(root.get_camera_3d().global_position), como + ": la cámara volvió con la araña")
	arana.controlada = false
	var vida := arana.vida.actual
	arana.colocar(ella.to_global(Vector3(0, 0, 14)))
	ella.atacar("desprecio")
	await _esperar(4.0)
	_ver(arana.vida.actual < vida, como + ": y muerde")


func _probar() -> void:
	await _armar(false)
	var dura := 0.0
	var salto := 0.0
	var hondo := 0.0
	var antes := Vector3.INF
	var paso := -1
	var vida := arana.vida.actual
	while ella.estado == "entrada" and dura < 20.0:
		await physics_frame
		dura += 1.0 / Engine.physics_ticks_per_second
		if not ella.entrada:
			break
		var c := ella.modelo.cuerpo
		if ella.entrada._paso == paso:
			salto = maxf(salto, c.cabeza.origin.distance_to(antes))
		paso = ella.entrada._paso
		antes = c.cabeza.origin
		for v in c.vertebras:
			hondo = maxf(hondo, -v.origin.y)
	_ver(dura > 9.0 and dura < 12.0, "dura %.1f s" % dura)
	_ver(arana.vida.actual == vida, "no lastima a la araña")
	_ver(salto < 0.6 and hondo <= 0.0, "la cabeza no pega saltos (%.2f), ni se mete en el piso" % salto)
	await _lista("entera")
	for cuando: float in [1.5, 3.5, 6.0, 8.6, 10.0]:
		await _armar(false)
		if cuando == 1.5:
			await _esperar(0.3)
			await _enter()
			_ver(ella.estado == "entrada", "apretar enseguida no la saltea")
			await _esperar(1.1)
		else:
			await _esperar(cuando)
		await _enter()
		await _lista("salteada a los %.1f" % cuando)
	await _armar(true)
	_ver(not ella.entrada, "de nuevo: va la corta")
	await _esperar(3.0)
	_ver(presentada == 1 and arana.controlada and ella.estado == "vigila", "y termina igual")
	print("%d fallas" % fallas)
	quit(fallas)
