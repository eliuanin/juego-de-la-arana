extends SceneTree
## Tira bolas por todo el terrario, contra las paredes y el techo, y comprueba que ninguna se escape.
## godot --headless --path juego --script res://pruebas/probar_terrario.gd

func _initialize() -> void:
	_probar()


func _probar() -> void:
	var t: Node3D = load("res://terrarios/terrario_base.tscn").instantiate()
	root.add_child(t)
	await process_frame
	var bolas: Array[RigidBody3D] = []
	var azar := RandomNumberGenerator.new()
	azar.seed = 1
	for i in 150:
		var b := RigidBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = SphereShape3D.new()
		c.shape.radius = 0.3
		b.add_child(c)
		b.continuous_cd = true
		b.linear_damp = 0.4
		b.angular_damp = 2.0
		b.position = Vector3(azar.randf_range(-25, 25), azar.randf_range(1, 10), azar.randf_range(-16, 16))
		b.linear_velocity = Vector3(azar.randf_range(-15, 15), azar.randf_range(-5, 15), azar.randf_range(-15, 15))
		t.add_child(b)
		bolas.append(b)
	for i in 600:
		await physics_frame
	var afuera := 0
	var minimo := INF
	for b in bolas:
		var p := b.global_position
		minimo = minf(minimo, p.y)
		if absf(p.x) > 26.0 or absf(p.z) > 17.0 or p.y < 0.2 or p.y > 11.2:
			afuera += 1
			print("  se escapó: ", p)
	print("bolas: %d, afuera: %d, altura mínima: %.2f" % [bolas.size(), afuera, minimo])
	print("OK" if afuera == 0 else "FALLA")
	quit(0 if afuera == 0 else 1)
