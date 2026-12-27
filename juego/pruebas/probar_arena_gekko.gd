extends SceneTree
## El puesto de guardia de Yamori: donde pelea no hay nada en el piso, las paredes y el techo son lisos y ningún dibujo
## sobresale; se cruza sin trabarse, y cayendo en los rincones la araña no queda encajada.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_arena_gekko.gd

## Lo que Yamori usa: medio piso, y desde qué distancia de los bordes camina por paredes y techo (Gekko.BORDE).
const PISO := Vector2(24, 18)

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


## Lo primero que se toca desde ahí para ese lado.
func _toca(desde: Vector3, hacia: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(desde, desde + hacia * 60.0, 1)
	return root.world_3d.direct_space_state.intersect_ray(q).get("position", Vector3.INF)


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_gekko.tscn").instantiate()
	root.add_child(e)
	for i in 30:
		await physics_frame
	e.get_node("Salida").free()
	var arana: Arana = e.get_node("Arana")
	arana.controlada = false
	arana.corriendo = true
	arana.colocar(Vector3(0, 0, 60))
	var gekko: Gekko = e.get_node("Gekko")
	gekko.process_mode = Node.PROCESS_MODE_DISABLED
	gekko.position = Vector3(0, 0, 60)
	var zona := Terrario.INTERIOR
	var arena: ArenaGuardia = e.get_node("Terrario")
	_ver("mide lo que la pelea necesita", zona.size.is_equal_approx(Vector3(58, 13, 46)), zona)

	# Rayos corridos del centro justo, donde se juntan los triángulos y un rayo puede pasar entre los dos
	var estorba := []
	for x in range(int(-PISO.x), int(PISO.x) + 1):
		for z in range(int(-PISO.y), int(PISO.y) + 1):
			var p := Vector3(x + 0.1, 7.3, z + 0.2)
			if absf(_toca(p, Vector3.DOWN).y) > 0.01 or absf(_toca(p, Vector3.UP).y - zona.end.y) > 0.01:
				estorba.append(p)
	for y in range(2, int(zona.end.y)):
		for x in range(-24, 25):
			for lado: float in [-1.0, 1.0]:
				if absf(absf(_toca(Vector3(x + 0.1, y + 0.2, 0), Vector3.BACK * lado).z) - zona.end.z) > 0.01:
					estorba.append(Vector3(x, y, lado * zona.end.z))
		for z in range(-18, 19):
			for lado: float in [-1.0, 1.0]:
				if absf(absf(_toca(Vector3(0, y + 0.2, z + 0.1), Vector3.RIGHT * lado).x) - zona.end.x) > 0.01:
					estorba.append(Vector3(lado * zona.end.x, y, z))
	_ver("piso, paredes y techo libres donde camina", estorba.is_empty(), estorba)

	# lo que se ve de cada pared y del techo queda detrás del choque; se perdona el bronce de los adornos
	var sale := {}
	for parte: String in ["ParedFondo", "ParedFrente", "ParedIzquierda", "ParedDerecha", "Tapa"]:
		for malla: MeshInstance3D in arena.modelo.get_node(parte + "/Vista").find_children("*", "MeshInstance3D", true, false):
			var caja := arena.global_transform.affine_inverse() * malla.global_transform * malla.get_aabb()
			var medio := caja.get_center()
			var adentro: float
			match parte:
				"ParedFondo": adentro = caja.end.z - zona.position.z
				"ParedFrente": adentro = zona.end.z - caja.position.z
				"ParedIzquierda": adentro = caja.end.x - zona.position.x
				"ParedDerecha": adentro = zona.end.x - caja.position.x
				"Tapa": adentro = zona.end.y - caja.position.y
			if adentro > 0.06:
				sale[parte] = [adentro, medio]
	_ver("ningún dibujo sobresale", sale.is_empty(), sale)

	for cruce: Array in [[Vector3(-27, 0, 0), Vector3(27, 0, 0)], [Vector3(0, 0, 21), Vector3(0, 0, -21)],
			[Vector3(24, 0, 18), Vector3(-24, 0, -18)], [Vector3(-24, 0, 18), Vector3(24, 0, -18)]]:
		arana.colocar(cruce[0])
		var alto := 0.0
		var tarda := 0
		while tarda < 1200 and Vector2(arana.position.x - cruce[1].x, arana.position.z - cruce[1].z).length() > 0.5:
			var falta: Vector3 = cruce[1] - arana.position
			arana.direccion = Vector2(falta.x, falta.z).normalized()
			await physics_frame
			tarda += 1
			alto = maxf(alto, absf(arana.position.y))
		arana.direccion = Vector2.ZERO
		_ver("cruza de %s a %s sin trabarse" % cruce, tarda < 1200 and alto < 0.1 and not arana.pegada, [tarda / 120.0, alto])

	var choque: CollisionShape3D = arana.get_node("Choque")
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.exclude = [arana.get_rid()]
	q.collision_mask = arana.collision_mask
	var tiros := 0
	var encajada := []
	for alto: float in [4.6, 8.0]:
		for x in range(21, 28):
			for z in range(15, 22):
				for lado: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1)]:
					var desde := Vector3(x * lado.x, alto, z * lado.y)
					q.transform.origin = desde + choque.position
					if root.world_3d.direct_space_state.intersect_shape(q, 1):
						continue
					tiros += 1
					arana.colocar(desde)
					arana.en_aire = true
					arana.patas.en_aire = true
					arana.velocity = Vector3.DOWN
					for i in 480:
						await physics_frame
						if not arana.en_aire:
							break
					if arana.en_aire:
						encajada.append([desde, arana.global_position])
	_ver("cae en los rincones y siempre queda parada", encajada.is_empty() and tiros > 100, [tiros, encajada])

	arena.noche = 1.0
	var oscuro: float = arena.get_node("Sol").light_energy
	arena.noche = 0.0
	_ver("la noche se cierra y se vuelve a abrir", oscuro < arena.get_node("Sol").light_energy * 0.5, oscuro)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
