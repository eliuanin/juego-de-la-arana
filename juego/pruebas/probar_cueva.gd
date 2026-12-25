extends SceneTree
## La sala de los portales no tiene huecos, se trepa, y le entran más jefes; la madriguera se aclara cuando tapa.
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
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
