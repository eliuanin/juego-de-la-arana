extends SceneTree
## La pecera de la mantis es toda lisa: se cruza de pared a pared por el tatami, el río y el musgo sin trabarse, y
## no hay nada en el aire donde pararse.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_arena_mantis.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_mantis.tscn").instantiate()
	root.add_child(e)
	for i in 30:
		await physics_frame
	e.get_node("Salida").free()
	var arana: Arana = e.get_node("Arana")
	arana.controlada = false
	arana.corriendo = true
	var mantis: Node3D = e.get_node("Mantis")
	mantis.process_mode = Node.PROCESS_MODE_DISABLED
	mantis.position = Vector3(0, 0, 60)
	var zona := Terrario.INTERIOR.grow(-Arana.RADIO - 0.6)
	var fin := zona.end
	for cruce: Array in [[Vector3(-fin.x, 0, 0), Vector3(fin.x, 0, 0)], [Vector3(0, 0, fin.z), Vector3(0, 0, -fin.z)],
			[Vector3(fin.x, 0, fin.z), Vector3(-fin.x, 0, -fin.z)], [Vector3(-fin.x, 0, fin.z), Vector3(fin.x, 0, -fin.z)],
			[Vector3(-fin.x, 0, -fin.z), Vector3(-fin.x, 0, fin.z)], [Vector3(-fin.x, 0, fin.z), Vector3(fin.x, 0, fin.z)]]:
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
		_ver("cruza de %s a %s sin trabarse ni subir" % cruce, tarda < 1200 and alto < 0.1 and not arana.pegada, [tarda / 120.0, alto])
	# rayos para abajo desde el techo: lo primero que se toca es el piso. Corridos del centro justo, donde se juntan
	# los triángulos del piso y un rayo puede pasar entre los dos
	var estorba := []
	for x in range(-23, 24):
		for z in range(-18, 19):
			var q := PhysicsRayQueryParameters3D.create(Vector3(x + 0.1, 14.9, z + 0.2), Vector3(x + 0.1, -1, z + 0.2), 1)
			q.exclude = [arana.get_rid()]
			var r := root.world_3d.direct_space_state.intersect_ray(q)
			if not r or absf(r.position.y) > 0.01:
				estorba.append(Vector2(x, z))
	_ver("sin plataformas ni nada colgado", estorba.is_empty(), estorba)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
