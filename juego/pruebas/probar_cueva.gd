extends SceneTree
## La sala de los portales no tiene huecos, se trepa, y le entran más jefes; la madriguera se aclara cuando tapa,
## se trepa por afuera sin trabarse ni atravesarla, y por la boca se entra caminando.
## godot --headless --path juego --script res://pruebas/probar_cueva.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _probar() -> void:
	var cueva: Node3D = load("res://terrarios/cueva.tscn").instantiate()
	var portales := cueva.get_node("Terrario/Portales")
	var original := portales.get_child(0)
	while portales.get_child_count() < Cueva.ENTRAN:  # llena, como si ya estuvieran todos los jefes
		portales.add_child(original.duplicate())
	root.add_child(cueva)
	var arana: Arana = cueva.get_node("Arana")
	arana.controlada = false
	for i in 30:
		await physics_frame
	var menor := INF
	var lista := portales.get_children()
	for i in lista.size():
		for j in i:
			menor = minf(menor, lista[i].figura.global_position.distance_to(lista[j].figura.global_position))
	_ver("entran %d jefes sin que se toquen" % Cueva.ENTRAN, menor > 7.5, menor)
	var salida: Vector3 = cueva.get_node("Salida").position
	_ver("y la salida queda libre", lista.all(func(p: PortalJefe) -> bool: return p.global_position.distance_to(salida) > 5.0 and p.figura.global_position.distance_to(salida) > 5.5))

	var bolas: Array[RigidBody3D] = []
	var azar := RandomNumberGenerator.new()
	azar.seed = 1
	for i in 120:
		var b := RigidBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = SphereShape3D.new()
		c.shape.radius = 0.3
		b.add_child(c)
		b.continuous_cd = true
		b.position = Vector3(azar.randf_range(1, 10), azar.randf_range(1, 9), 0).rotated(Vector3.UP, azar.randf() * TAU)
		b.linear_velocity = Vector3(azar.randf_range(-20, 20), azar.randf_range(-5, 15), azar.randf_range(-20, 20))
		cueva.add_child(b)
		bolas.append(b)
	for i in 400:
		await physics_frame
	var afuera := bolas.filter(func(b: RigidBody3D) -> bool: return Vector2(b.position.x, b.position.z).length() > Cueva.RADIO + 0.3 or b.position.y < 0.2 or b.position.y > 11.0)
	_ver("de la sala no se escapa nada", afuera.is_empty(), afuera.size())
	for b in bolas:
		b.queue_free()

	for giro: float in [3.0, 100.0, 200.0, 290.0]:  # corriendo contra la pared, en varios lados
		var hacia := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(giro))
		arana.colocar(hacia * 5.0)
		arana.corriendo = true
		arana.direccion = Vector2(hacia.x, hacia.z)
		for i in 300:
			await physics_frame
		var p := arana.global_position
		_ver("la araña no atraviesa la pared (%d°)" % giro, Vector2(p.x, p.z).length() < Cueva.RADIO and p.y > -0.2 and p.y < 11.0, p)
	arana.direccion = Vector2.ZERO
	cueva.free()

	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	arana = casa.get_node("Arana")
	arana.controlada = false
	casa.get_node("CamaraArana").set_process(false)
	var cuevita: Madriguera = casa.get_node("Madriguera")
	var ojo: Camera3D = casa.get_node("CamaraArana")
	arana.colocar(cuevita.to_global(Vector3(0, 0, 9)))
	ojo.global_position = cuevita.to_global(Vector3(0, 5, 16))
	for i in 10:
		await process_frame
	_ver("la madriguera se ve entera si no tapa", not cuevita._pieza.escondida)
	ojo.global_position = cuevita.to_global(Vector3(0, 4, -5))
	for i in 10:
		await process_frame
	_ver("y se aclara si tapa a la araña", cuevita._pieza.escondida)
	cuevita.get_node("EntradaCueva").free()
	var se_borra := []
	for giro in range(0, 360, 30):
		var hacia := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(giro))
		var desde := cuevita.to_global(hacia * 7.5)
		arana.colocar(Vector3(clampf(desde.x, -24, 24), 0, clampf(desde.z, -15, 14.6)))
		arana.direccion = Vector2.ZERO
		for i in 20:
			await physics_frame
		var d := cuevita.global_position - arana.global_position
		arana.direccion = Vector2(d.x, d.z).normalized()
		var trepo := false
		var arriba := false
		var baja := 0.0  # trepada, cuánto vuelve para atrás: si se traba en una unión, sube y baja
		var metida := false
		var antes := 0.0
		for i in 240:
			await physics_frame
			var p := cuevita.to_local(arana.global_position)
			trepo = trepo or arana.pegada
			arriba = arriba or (not arana.en_aire and p.y > 4.5)
			if arana.pegada:
				ojo.global_position = arana.global_position + Vector3(-arana.direccion.x * 7.0, 3.0, -arana.direccion.y * 7.0)
				await process_frame
				await process_frame
				if cuevita._pieza.escondida and not giro in se_borra:
					se_borra.append(giro)
				baja = maxf(baja, antes - p.y)
			antes = p.y if arana.pegada else -INF
			if absf(p.x) < 4.0 and absf(p.z) < 2.4 and p.y < 4.4 and not (absf(p.x) < 2.4 and p.z > -2.4):
				metida = true
			if arriba:
				break
		if giro in [0, 30, 330]:
			_ver("de frente entra caminando (%d°)" % giro, not trepo and cuevita.to_local(arana.global_position).length() < 1.4, cuevita.to_local(arana.global_position))
		else:
			_ver("por afuera se trepa hasta arriba (%d°)" % giro, trepo and arriba and baja < 0.05 and not metida, [trepo, arriba, baja, metida])
	_ver("trepándola no se pone translúcida", se_borra.is_empty(), se_borra)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
