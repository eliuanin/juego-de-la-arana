extends SceneTree
## El terrario de Kiyohime: el piso de adelante está libre, a ella le entra la rosca y la vuelta sin tocar nada, la araña cruza
## sin trabarse, sube por la rama hasta cerca de su cabeza, se para en las repisas y no queda encajada entre las columnas.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_arena_serpiente.gd

## Lo que ocupa enroscada, con el moño y la cola.
const ROSCA := 7.0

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
	var e: Node3D = load("res://jefes/serpiente/ver_kiyohime.tscn").instantiate()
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
	var kiyohime: ModeloKiyohime = e.get_node("Kiyohime")
	_ver("ella y la campana están donde dice la arena", kiyohime.position.is_equal_approx(ArenaSerpiente.CAMPANA) and e.get_node("Campana").position.is_equal_approx(ArenaSerpiente.CAMPANA))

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

	# Ella pasea y vuelve: nada de su cuerpo sale de la pecera ni entra en lo macizo
	var forma := SphereShape3D.new()
	forma.radius = 0.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	q.exclude = [e.get_node("Campana").find_children("*", "StaticBody3D", true, false)[0].get_rid()]
	arana.colocar(Vector3(-36, 0, 6))
	e._salir()
	var choca := {}
	for i in 120 * 46:
		await physics_frame
		if i % 12:
			continue
		for k in range(0, CuerpoSerpiente.CUANTAS, 3):
			var p := kiyohime.to_global(kiyohime.cuerpo.vertebras[k].origin) + Vector3.UP * 0.1
			q.transform.origin = p
			if p.y > 0.9 and (not zona.grow(-0.5).has_point(p) or root.world_3d.direct_space_state.intersect_shape(q, 1)):
				choca[k] = p
	_ver("pasea y vuelve a su campana sin atravesar nada", choca.is_empty(), choca)
	kiyohime.process_mode = Node.PROCESS_MODE_DISABLED
	e.set_physics_process(false)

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
