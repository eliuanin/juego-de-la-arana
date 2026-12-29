extends SceneTree
## El ring de Kuroyama: la arcilla está libre y pareja, él entra debajo del techito, la araña cruza de punta a punta, vuelve a subir si la
## sacan, sube por las ramas, se para en los hongos, se engancha de las borlas y el techito, y no queda encajada en ningún lado.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_arena_kuroyama.gd

var fallas := 0
var arana: Arana
var arena: ArenaKuroyama


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _toca(desde: Vector3, hacia: Vector3, largo := 90.0) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(desde, desde + hacia * largo, 1)
	return root.world_3d.direct_space_state.intersect_ray(q).get("position", Vector3.INF)


## Camina hacia ahí. Devuelve cuánto tardó, en segundos; INF si no llegó.
func _camina(hasta: Vector3, cerca := 0.6, tope := 8.0) -> float:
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


## Se engancha ahí con la telaraña, y espera hasta que llega.
func _engancha(desde: Vector3, a: Vector3) -> void:
	arana.colocar(desde)
	for i in 10:
		await physics_frame
	var boca := arana.global_transform * TelaranaArana.BOCA
	var q := PhysicsRayQueryParameters3D.create(boca, boca + (a - boca) * 1.2, TelaranaArana.AL_ESCENARIO)
	var r := root.world_3d.direct_space_state.intersect_ray(q)
	if not r:
		return
	arana._enganchar(r.position, r.normal, r.collider)
	for i in 300:
		await physics_frame
		if arana.pegada or not arana.en_aire:
			return


func _probar() -> void:
	var e: Node3D = load("res://jefes/kuroyama/ver_kuroyama.tscn").instantiate()
	root.add_child(e)
	for i in 10:
		await physics_frame
	e.get_node("Salida").free()
	arana = e.get_node("Arana")
	arana.controlada = false
	arana.corriendo = true
	arena = e.get_node("Terrario")
	_ver("la arena avisa su tamaño", Terrario.INTERIOR.is_equal_approx(AABB(Vector3(-36, -4, -28), Vector3(72, 25.5, 56))), Terrario.INTERIOR)

	var estorba := []
	for x in range(-15, 16):
		for z in range(-15, 16):
			if Vector2(x, z).length() <= ArenaKuroyama.RING and absf(_toca(Vector3(x + 0.1, 12.5, z + 0.2) if absf(x) < 9 else Vector3(x + 0.1, 9.5, z + 0.2), Vector3.DOWN).y) > 0.01:
				estorba.append(Vector2(x, z))
	_ver("la arcilla está libre y pareja", estorba.is_empty(), estorba)
	_ver("él, parado, no toca el techito", is_equal_approx(_toca(Vector3(0, 1, 0), Vector3.UP).y, ArenaKuroyama.ALERO), _toca(Vector3(0, 1, 0), Vector3.UP))

	for cruce: Array in [[Vector3(-17, 0, 0), Vector3(17, 0, 0)], [Vector3(0, 0, 17), Vector3(0, 0, -17)], [Vector3(-23, -4, 18), Vector3(-23, -4, -14)], [Vector3(-33.5, -4, -12), Vector3(-33.5, -4, 18)], [Vector3(27, -4, 12), Vector3(26, -4, -18)], [Vector3(-20, -4, 18), Vector3(18, -4, 22)]]:
		arana.colocar(cruce[0])
		var tarda := await _camina(cruce[1])
		_ver("cruza de %s a %s" % cruce, tarda < INF and absf(arana.position.y - cruce[1].y) < 0.1, [tarda, arana.position])

	# si la sacan: camina contra el tronco y sube sola
	for a in 8:
		var hacia := Vector3(cos(a * PI / 4), 0, sin(a * PI / 4))
		var afuera := hacia * (ArenaKuroyama.TRONCO + 3.0) + Vector3.UP * ArenaKuroyama.PISO
		if not await _cae(afuera + Vector3.UP * 1.5):
			_ver("cae parada al sacarla", false, afuera)
		await _camina(hacia * 12.0, 0.6, 5.0)
		_ver("vuelve al ring desde %d°" % (a * 45), absf(arana.position.y) < 0.1 and arena.en_el_ring(arana.position), arana.position)

	arana.corriendo = false
	for caso: Array in [["RamaLarga", [3.0, 10.0, 20.0, 30.0, 34.0], 6.0], ["RamaAlta", [6.0, 14.0, 21.0], 13.0]]:
		var rama: Node3D = arena.get_node("Modelo/" + caso[0])
		var xs: Array = caso[1]
		await _cae(rama.to_global(Vector3(xs[0], 5.0, 0)))
		var alturas := [arana.position.y]
		for x: float in xs.slice(1):
			await _camina(rama.to_global(Vector3(x, 0, 0)), 0.5, 5.0)
			alturas.append(arana.position.y)
		_ver("camina por %s para arriba" % caso[0], arana.position.y > caso[2], alturas)

	for hongo: Vector3 in [Vector3(31.0, 1.5, 5.0), Vector3(31.0, 6.0, 1.0), Vector3(31.2, 10.5, 3.8), Vector3(-28.4, 9.6, -21.2)]:
		await _cae(hongo + Vector3.UP * 2.0)
		_ver("se para en el hongo de %.1f" % hongo.y, absf(arana.position.y - hongo.y) < 0.3, arana.position)

	for nombre: String in ["BorlaVerde", "BorlaBlanca", "BorlaBordo", "BorlaNegra"]:
		var borla: Node3D = arena.get_node("Modelo/" + nombre)
		await _engancha(Vector3(borla.position.x * 0.5, 0, borla.position.z * 0.5), borla.position + Vector3.DOWN * 2.2)
		_ver("se cuelga de la " + nombre, arana.pegada and arana.position.y > 7.0, arana.position)
		for i in 60:
			await physics_frame
		_ver("y ahí se queda", arana.pegada and arana.position.y > 7.0, arana.position)
	await _engancha(Vector3(0, 0, 6), Vector3(2, 14.2, 2))
	_ver("se cuelga del techito", arana.pegada and arana.position.y > 11.0, arana.position)
	# por arriba del techito, pasando la parte más alta, camina como en el piso
	arana.corriendo = false
	arana.colocar(Vector3(-6, 0, 11))
	var en_el_piso := await _camina(Vector3(6, 0, 11), 0.3)
	for paseo: Array in [[Vector3(3, 0, 6), Vector3(3, 0, -6)], [Vector3(-3, 0, -6), Vector3(-3, 0, 6)], [Vector3(-6, 0, 4), Vector3(6, 0, -4)], [Vector3(-6, 0, 0), Vector3(6, 0, 0)]]:
		await _cae(paseo[0] + Vector3.UP * 18.2)
		var arriba := arana.position.y
		var tarda := await _camina(paseo[1], 0.3)
		var largo: float = paseo[0].distance_to(paseo[1]) / 12.0
		_ver("camina por arriba del techito de %s a %s" % paseo, arriba > 14.0 and arana.position.y > 14.0 and tarda < en_el_piso * largo * 1.25, [en_el_piso, tarda, arriba, arana.position])
	# tirada del ring, en el aire, vuelve con una borla
	await _engancha(Vector3(21, -4, 0), Vector3(10.6, 12.0, 8.2))
	_ver("desde afuera también llega a una borla", arana.pegada, arana.position)

	arana.corriendo = true
	var choque: CollisionShape3D = arana.get_node("Choque")
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.exclude = [arana.get_rid()]
	q.collision_mask = arana.collision_mask
	var tiros := 0
	var encajada := []
	for x in range(-34, 35, 4):
		for z in range(-26, 27, 4):
			if Vector2(x, z).length() < 20.0 and (x + z) % 3:
				continue
			q.transform.origin = Vector3(x, 17.0 if Vector2(x, z).length() > 19.0 else 9.0, z) + choque.position
			if root.world_3d.direct_space_state.intersect_shape(q, 1):
				continue
			tiros += 1
			if not await _cae(q.transform.origin - choque.position):
				encajada.append([Vector2(x, z), arana.global_position])
	_ver("caiga donde caiga queda parada", encajada.is_empty() and tiros > 60, [tiros, encajada])
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
