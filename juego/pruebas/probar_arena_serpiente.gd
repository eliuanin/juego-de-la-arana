extends SceneTree
## El terrario de Kiyohime: el piso de adelante está libre, a ella le entra la rosca, y sale a dar una vuelta sin tocar nada, la araña cruza
## sin trabarse, sube por la rama hasta cerca de su cabeza, se para en las repisas y no queda encajada entre las columnas.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_arena_serpiente.gd

## Lo que ocupa enroscada, con el moño y la cola.
const ROSCA := 7.0
## La vuelta que da, en los ejes de ella.
const VUELTA_CENTRO := Vector2(0, 25)
const VUELTA := Vector2(22, 13)

var fallas := 0
var arana: Arana


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _toca(desde: Vector3, hacia: Vector3, largo := 90.0) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(desde, desde + hacia * largo, 1)
	return root.world_3d.direct_space_state.intersect_ray(q).get("position", Vector3.INF)


## Camina hacia ahí. Devuelve cuánto tardó, en segundos; INF si no llegó.
func _camina(hasta: Vector3, cerca := 0.6, tope := 14.0) -> float:
	for i in int(tope * 120.0):
		var falta := hasta - arana.position
		if Vector2(falta.x, falta.z).length() < cerca:
			arana.direccion = Vector2.ZERO
			return i / 120.0
		arana.direccion = Vector2(falta.x, falta.z).normalized()
		await physics_frame
	arana.direccion = Vector2.ZERO
	return INF


## La suelta desde ahí y espera que se pare. Devuelve si lo logró.
func _cae(desde: Vector3) -> bool:
	arana.colocar(desde)
	arana.en_aire = true
	arana.patas.en_aire = true
	arana.velocity = Vector3.DOWN
	for i in 480:
		await physics_frame
		if not arana.en_aire:
			return true
	return false


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_serpiente.tscn").instantiate()
	root.add_child(e)
	for i in 10:
		await physics_frame
	e.get_node("Salida").free()
	arana = e.get_node("Arana")
	arana.controlada = false
	arana.corriendo = true
	var arena: ArenaSerpiente = e.get_node("Terrario")
	var zona := Terrario.INTERIOR
	_ver("mide lo que la pelea necesita", zona.size.is_equal_approx(Vector3(84, 18, 60)), zona)
	var jefa: Node3D = e.get_node("Kiyohime")
	_ver("ella está donde dice la arena", jefa.position.is_equal_approx(ArenaSerpiente.CAMPANA), jefa.position)
	jefa.process_mode = Node.PROCESS_MODE_DISABLED
	jefa.position.y = -60.0  # para mirar el lugar vacío

	var estorba := []
	var libre := ArenaSerpiente.LIBRE
	for x in range(int(libre.position.x), int(libre.end.x) + 1):
		for z in range(int(libre.position.y), int(libre.end.y) + 1):
			if absf(_toca(Vector3(x + 0.1, 4.0, z + 0.2), Vector3.DOWN).y) > 0.01:
				estorba.append(Vector2(x, z))
	_ver("el piso de adelante está libre hasta 4 de alto", estorba.is_empty(), estorba)
	estorba.clear()
	for i in 32:
		for alto: float in [0.6, 2.0, 4.0, 6.0, 9.0]:
			var hacia := Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0))
			var toca := _toca(ArenaSerpiente.CAMPANA + Vector3.UP * alto + hacia * 2.3, hacia, ROSCA - 2.3)
			if toca != Vector3.INF:
				estorba.append(toca)
	_ver("la rosca entra entera", estorba.is_empty(), estorba)

	# Suelta la campana y da una vuelta por el piso libre: nada de su cuerpo toca los vidrios ni lo macizo
	var kiyohime: ModeloKiyohime = load("res://jefes/serpiente/kiyohime.tscn").instantiate()
	kiyohime.position = ArenaSerpiente.CAMPANA
	e.add_child(kiyohime)
	kiyohime.mirar_a = Vector3(0, 0, 20)
	var forma := SphereShape3D.new()
	forma.radius = 0.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	arana.colocar(Vector3(-36, 0, 6))
	var choca := {}
	for i in 60 * 40:
		var a := ((kiyohime.cuerpo.guia - VUELTA_CENTRO) / VUELTA).angle() + 0.7
		kiyohime.deslizar(1.0 / 60.0, VUELTA_CENTRO + Vector2(cos(a), sin(a)) * VUELTA, 6.0)
		kiyohime.posar(1.0 / 60.0)
		if i % 6:
			continue
		var puntos := kiyohime.cuerpo.vertebras.map(func(v: Transform3D) -> Vector3: return v.origin)
		puntos.append(kiyohime.cuerpo.cabeza.origin)
		for k in range(0, puntos.size(), 3):
			var p: Vector3 = kiyohime.to_global(puntos[k]) + Vector3.UP * 0.1
			q.transform.origin = p
			if p.y > 0.9 and (not zona.grow(-0.6).has_point(p) or root.world_3d.direct_space_state.intersect_shape(q, 1)):
				choca[k] = p
	_ver("sale de su campana y pasea sin tocar nada", choca.is_empty(), choca)
	kiyohime.free()

	for cruce: Array in [[Vector3(-29, 0, 8), Vector3(29, 0, 8)], [Vector3(0, 0, 28), Vector3(0, 0, -11)], [Vector3(29, 0, 25), Vector3(-29, 0, -12)], [Vector3(-28, 0, 25), Vector3(28, 0, -12)]]:
		arana.colocar(cruce[0])
		var tarda := await _camina(cruce[1])
		_ver("cruza de %s a %s sin trabarse" % cruce, tarda < INF and absf(arana.position.y) < 0.1 and not arana.pegada, tarda)

	# La rama: de abajo hasta arriba, y por la rama chica hasta la punta
	var rama: Node3D = arena.get_node("Modelo/Rama")
	var chica: Node3D = arena.get_node("Modelo/RamaChica")
	arana.corriendo = false
	var paro := await _cae(rama.to_global(Vector3(6, 3.2, 0)))
	var alturas := [arana.position.y]
	for x: float in [14.0, 22.0, 30.0, 38.0]:
		await _camina(rama.to_global(Vector3(x, 0, 0)), 0.5, 8.0)
		alturas.append(arana.position.y)
	var subio := paro and arana.position.y > 9.0
	_ver("camina por la rama para arriba", subio, alturas)
	await _camina(chica.to_global(Vector3(3, 0, 0)), 0.4, 6.0)
	await _camina(chica.to_global(Vector3(9.5, 0, 0)), 0.5, 8.0)
	_ver("y llega a la punta de la rama chica", arana.position.y > 9.5, arana.position)

	for repisa: Node3D in arena.get_node("Modelo/SalientesDerecha").get_children():
		await _cae(repisa.to_global(Vector3(0, 3, 1.7)))
		_ver("se para en la repisa " + repisa.name, absf(arana.position.y - repisa.position.y) < 0.8 and not arana.en_aire, arana.position)

	arana.corriendo = true
	var choque: CollisionShape3D = arana.get_node("Choque")
	q.shape = choque.shape
	q.exclude = [arana.get_rid()]
	q.collision_mask = arana.collision_mask
	var tiros := 0
	var encajada := []
	for x in range(-40, 41, 4):
		for z: float in [-28.0, -26.0, -23.0, -19.5, 20.5, 23.5, 27.0]:
			if z > -26 and absf(x) < 28:
				continue
			for alto: float in [6.0, 15.0]:
				q.transform.origin = Vector3(x, alto, z) + choque.position
				if root.world_3d.direct_space_state.intersect_shape(q, 1):
					continue
				tiros += 1
				if not await _cae(Vector3(x, alto, z)):
					encajada.append([Vector3(x, alto, z), arana.global_position])
	_ver("cae entre las columnas y siempre queda parada", encajada.is_empty() and tiros > 60, [tiros, encajada])

	arena.lampara = 0.0
	_ver("la lámpara se apaga", not arena.get_node("Foco").visible)
	arena.lampara = 1.0
	_ver("y se vuelve a prender", arena.get_node("Foco").visible and arena.get_node("Foco").light_energy > 1.0)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
