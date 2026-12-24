extends SceneTree
## Maneja a la araña por todo el terrario, la empuja contra paredes y esquinas,
## y comprueba que no se trabe, no se salga y que las patas lleguen al piso.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_arana.gd

var arana: Arana
var fallas := 0
var peor_estirada := 0.0
var cortas := 0
var peor_patinada := 0.0
var puntas_afuera := 0
var fuera := 0
var _antes := {}


func _initialize() -> void:
	_probar()


func _fallo(texto: String) -> void:
	fallas += 1
	print("  FALLA: ", texto)


func _ir(dir: Vector2, pasos: int, correr := false) -> void:
	arana.direccion = dir
	arana.corriendo = correr
	for i in pasos:
		await physics_frame
		_medir()


func _medir() -> void:
	var p := arana.global_position
	if absf(p.x) > 24.6 or absf(p.z) > 15.6 or p.y < -0.2 or p.y > 0.7 or not p.is_finite():
		fuera += 1
	for pata in arana.patas.patas:
		if absf(pata.pos.x) > 26.02 or absf(pata.pos.z) > 17.02:
			puntas_afuera += 1
		var estirada := arana.patas._estirada(pata)
		if estirada > 1.0:
			cortas += 1
		peor_estirada = maxf(peor_estirada, estirada)
		if pata.t >= 1.0:
			if _antes.has(pata):
				peor_patinada = maxf(peor_patinada, _antes[pata].distance_to(pata.pos))
			_antes[pata] = pata.pos
		else:
			_antes.erase(pata)


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	arana = casa.get_node("Arana")
	arana.controlada = false
	arana.trepa_caminando = false  # acá se prueba caminar por el piso; trepar está en probar_trepar.gd
	for nodo in casa.get_children():  # si se para en un círculo, se va a la pelea
		if String(nodo.name).begins_with("Entrada"):
			nodo.free()
	casa.get_node("Muneco").free()  # el muñeco se prueba aparte, en probar_combate.gd
	await _ir(Vector2.ZERO, 60)

	# 1. camina hacia los ocho lados, con y sin correr
	for correr: bool in [false, true]:
		for i in 8:
			arana.global_position = Vector3.ZERO
			arana.velocity = Vector3.ZERO
			arana.patas.apoyar()
			_antes.clear()
			var dir := Vector2.from_angle(i * PI / 4)
			await _ir(dir, 60, correr)
			var avance := Vector2(arana.position.x, arana.position.z).dot(dir)
			if avance < 1.2:
				_fallo("hacia %s avanzó solo %.2f" % [dir, avance])

	# 2. se empuja 6 segundos contra cada pared y esquina, y después tiene que poder salir
	for i in 8:
		var dir := Vector2.from_angle(i * PI / 4)
		await _ir(dir, 720, true)
		var pared := Vector2(arana.position.x, arana.position.z)
		await _ir(-dir, 90, true)
		var salida := (Vector2(arana.position.x, arana.position.z) - pared).length()
		if salida < 1.5:
			_fallo("quedó trabada contra %s, salió solo %.2f" % [dir, salida])

	# 3. de costado contra una pared tiene que deslizarse
	await _ir(Vector2(-1, 0), 900, true)
	await _ir(Vector2(0, 1), 600, true)
	var x := arana.position.x
	await _ir(Vector2(1, 0.6), 120)
	if arana.position.x - x < 1.5:
		_fallo("no se desliza por la pared: %.2f" % (arana.position.x - x))

	# 4. un minuto cambiando de dirección al azar
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	for i in 120:
		await _ir(Vector2.from_angle(azar.randf() * TAU) * float(azar.randf() > 0.15), 60, azar.randf() > 0.5)

	# 5. quieta: las patas tienen que quedarse quietas
	await _ir(Vector2.ZERO, 180)
	var pasos := 0
	for i in 240:
		await physics_frame
		for pata in arana.patas.patas:
			pasos += int(pata.t < 1.0)
	if pasos > 0:
		_fallo("quieta y sigue moviendo las patas")

	if fuera: _fallo("fuera de los límites en %d cuadros" % fuera)
	if puntas_afuera: _fallo("puntas atravesando paredes: %d" % puntas_afuera)
	if peor_estirada > 1.0: _fallo("una pata no llega a su apoyo (%d veces)" % cortas)
	if peor_patinada > 0.001: _fallo("una pata apoyada patina")
	print("pata más estirada: %.0f%%, patinada máxima: %.4f" % [peor_estirada * 100, peor_patinada])
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
