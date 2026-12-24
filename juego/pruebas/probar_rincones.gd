extends SceneTree
## Comprueba que la araña no pueda quedar encajada entre dos cosas de la arena: la suelta desde arriba por toda
## la orilla, donde están los adornos, y a los pocos segundos tiene que estar parada en algún lado.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_rincones.gd
## Con "-- sapo" revisa la del sapo; "-- sapo 0 4" hace solo la primera de cuatro partes, para correrlas a la vez.

const ALTOS: Array[float] = [4.2, 7.0]
const ESPERA := 4.0

var fallas := 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var pide := OS.get_cmdline_user_args()
	var del_sapo := pide.size() > 0 and pide[0] == "sapo"
	var parte := int(pide[1]) if pide.size() > 2 else 0
	var partes := int(pide[2]) if pide.size() > 2 else 1
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % ("sapo" if del_sapo else "escorpion")).instantiate()
	root.add_child(e)
	await physics_frame
	e.get_node("Salida").free()
	var arana: Arana = e.get_node("Arana")
	arana.controlada = false
	var esc: Node3D = e.get_node("Sapo" if del_sapo else "Escorpion")
	esc.position = Vector3.ZERO
	esc.process_mode = Node.PROCESS_MODE_DISABLED
	var choque: CollisionShape3D = arana.get_node("Choque")
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.exclude = [arana.get_rid()]
	q.collision_mask = arana.collision_mask
	var cerca := PhysicsShapeQueryParameters3D.new()  # en el patio del sapo hay cosas: se mira qué hay alrededor
	cerca.shape = BoxShape3D.new()
	cerca.shape.size = Vector3(7.0, 10.0, 7.0)
	cerca.collision_mask = 1
	cerca.exclude = [arana.get_rid()]
	var zona := Terrario.INTERIOR.grow(-Arana.RADIO)
	var tiros := 0
	for alto in ALTOS:
		for x in range(ceili(zona.position.x), floori(zona.end.x) + 1):
			for z in range(ceili(zona.position.z), floori(zona.end.z) + 1):
				if del_sapo:
					cerca.transform.origin = Vector3(x, 5.5, z)
					if posmod(x, partes) != parte or not arana.get_world_3d().direct_space_state.intersect_shape(cerca, 1):
						continue
				elif absi(x) < 15 and absi(z) < 11:
					continue
				var desde := Vector3(x, alto, z)
				q.transform.origin = desde + choque.position
				if arana.get_world_3d().direct_space_state.intersect_shape(q, 1):
					continue
				tiros += 1
				arana.colocar(desde)
				arana.en_aire = true
				arana.patas.en_aire = true
				arana.velocity = Vector3.DOWN
				for i in int(ESPERA * 120.0):
					await physics_frame
					if not arana.en_aire:
						break
				if arana.en_aire:
					fallas += 1
					var contra := {}
					for i in arana.get_slide_collision_count():
						contra[String(arana.get_slide_collision(i).get_collider().get_path()).get_slice("Terrario/", 1)] = true
					print("FALLA  cae en %s y queda encajada en %s  %s" % [desde, arana.global_position.snapped(Vector3.ONE * 0.1), contra.keys()])
	print("LISTO, %d caídas" % tiros if fallas == 0 else "%d FALLAS de %d" % [fallas, tiros])
	quit(mini(fallas, 1))
