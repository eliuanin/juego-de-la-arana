extends SceneTree
## El dash en el aire: uno por vez en el aire, gasta estamina, no cae mientras dura y vuelve al tocar el piso.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_dash_aire.gd

const LIBRE := Vector3(-4, 0, 0)
const DESDE := Vector3(-5, 0, -4)
const PARED := Vector3(-26, 5.5, -4)

var arana: Arana
var fallas := 0
var _pego := false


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


func _caer() -> float:
	for i in 480:
		await physics_frame
		if not arana.en_aire or arana.pegada:
			return i / 120.0
	return -1.0


## Salta y, ya arriba, pide un dash para +x. Devuelve [hizo el dash, cuánto avanzó en el dash, cuánto bajó].
func _saltar_y_dash() -> Array:
	arana.salto.pedir()
	await _esperar(0.12)
	var desde := arana.global_position
	arana.salto.pedir(Vector3.RIGHT)
	await physics_frame
	await physics_frame
	var hizo := arana.salto.esquivando() and arana.en_aire
	var bajo := 0.0
	while arana.salto.esquivando():
		bajo = maxf(bajo, desde.y - arana.global_position.y)
		await physics_frame
	return [hizo, arana.global_position.x - desde.x, bajo]


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	casa.get_node("Muneco").palo.activo = false
	arana.controlada = false
	arana.vida.inmortal = true
	arana.telarana.pegada.connect(func(_p: Vector3, _n: Vector3, _c: Node3D) -> void: _pego = true)

	arana.colocar(LIBRE)
	await _esperar(0.6)
	var estamina := arana.estamina.actual
	var r: Array = await _saltar_y_dash()
	_comprobar(r[0], "salta y en el aire hace el dash")
	_comprobar(r[1] > SaltoArana.DISTANCIA * 0.8, "el dash del aire avanza como el del piso (%.2f m)" % r[1])
	_comprobar(r[2] < 0.15, "mientras dura el dash no cae (bajó %.2f m)" % r[2])
	_comprobar(arana.estamina.actual < estamina - EstaminaArana.DASH * 0.8, "gasta estamina como en el piso")
	_comprobar(arana.en_aire and arana.velocity.x >= Arana.SALIDA_DASH_AIRE * 0.9, "al terminar sigue para ese lado y cae (%.1f m/s)" % arana.velocity.x)
	_comprobar(not arana.tiene_dash_aire(), "ya usó el dash del aire")
	await _esperar(0.1)
	arana.salto.pedir(Vector3.LEFT)
	await _esperar(0.05)
	_comprobar(not arana.salto.esquivando(), "un solo dash por vez en el aire")
	await _caer()
	await _esperar(0.3)
	_comprobar(arana.tiene_dash_aire(), "al tocar el piso vuelve el dash del aire")

	arana.colocar(LIBRE)
	await _esperar(0.6)
	r = await _saltar_y_dash()
	_comprobar(r[0], "en otro salto lo puede usar de nuevo")
	await _caer()

	# sin estamina no sale
	arana.colocar(LIBRE)
	await _esperar(0.6)
	arana.estamina.gastar(arana.estamina.actual)
	r = await _saltar_y_dash()
	_comprobar(not r[0], "sin estamina no hay dash en el aire")
	await _caer()

	# después de cortar la telaraña con un salto, también; y sigue con el envión
	arana.colocar(DESDE)
	await _esperar(0.6)
	_pego = false
	arana.tirar_telarana(PARED)
	for i in 240:
		await physics_frame
		if _pego:
			break
	await _esperar(0.25)
	arana.salto.pedir()
	await _esperar(0.1)
	var rapido := Vector2(arana.velocity.x, arana.velocity.z).length()
	arana.salto.pedir(Vector3.LEFT)  # para el mismo lado que iba
	await physics_frame
	await physics_frame
	_comprobar(arana.salto.esquivando() and arana.en_aire, "saltando de la telaraña puede tirar el dash en el aire")
	while arana.salto.esquivando():
		await physics_frame
	var despues := Vector2(arana.velocity.x, arana.velocity.z).length()
	_comprobar(despues >= rapido * 0.9, "y no pierde el envión que traía (%.1f m/s, antes %.1f)" % [despues, rapido])
	await _caer()

	# un dash para atrás en medio del envión lo corta y vuelve
	arana.colocar(DESDE)
	await _esperar(0.6)
	_pego = false
	arana.tirar_telarana(PARED)
	for i in 240:
		await physics_frame
		if _pego:
			break
	await _esperar(0.25)
	arana.salto.pedir()
	await _esperar(0.1)
	arana.salto.pedir(Vector3.RIGHT)
	await physics_frame
	await physics_frame
	while arana.salto.esquivando():
		await physics_frame
	_comprobar(arana.velocity.x > 0.0, "un dash para atrás corta el envión y vuelve (%.1f m/s)" % arana.velocity.x)
	await _caer()

	# en el piso el dash sigue igual
	arana.colocar(LIBRE)
	await _esperar(0.6)
	arana.salto.pedir(Vector3.RIGHT)
	await _esperar(0.05)
	_comprobar(arana.salto.esquivando() and not arana.en_aire, "en el piso el dash es el de siempre")

	# con el botón: en el aire sale al apretar, aunque se lo mantenga; en el piso mantenido sigue siendo correr
	arana.colocar(LIBRE)
	arana.controlada = true
	await _esperar(0.6)
	_tecla(KEY_SPACE, true)
	await _esperar(0.05)
	_tecla(KEY_SPACE, false)
	await _esperar(0.1)
	estamina = arana.estamina.actual
	_tecla(KEY_SHIFT, true)
	var salio := false
	for i in 12:  # 0.1 s: mucho menos que lo que hay que mantenerlo para correr
		await physics_frame
		salio = salio or (arana.salto.esquivando() and arana.en_aire)
	_comprobar(salio, "en el aire el dash sale al apretar, sin soltar")
	await _esperar(0.4)
	_tecla(KEY_SHIFT, false)
	await _esperar(0.05)
	_comprobar(arana.estamina.actual >= estamina - EstaminaArana.DASH * 1.5, "al soltarlo no sale otro dash")
	await _caer()
	await _esperar(0.3)
	_tecla(KEY_SHIFT, true)
	await _esperar(0.12)
	_comprobar(not arana.salto.esquivando(), "en el piso apretarlo no tira el dash enseguida")
	await _esperar(0.4)
	_comprobar(not arana.salto.esquivando(), "y mantenido no hace dash (es para correr)")
	_tecla(KEY_SHIFT, false)
	await _esperar(0.1)
	_comprobar(not arana.salto.esquivando(), "ni al soltarlo después de mantenerlo")
	_tecla(KEY_SHIFT, true)
	await _esperar(0.05)
	_tecla(KEY_SHIFT, false)
	await _esperar(0.03)
	_comprobar(arana.salto.esquivando(), "un toque corto en el piso sigue siendo el dash")
	arana.controlada = false

	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
