extends SceneTree
## Hace juego/terrarios/escorpion/piso.png: la sombra de contacto de lo que apoya en la arena, vista desde arriba.
## Volver a correrlo al mover algo del piso:
## godot --headless --path juego --script ../terrario/fuentes/escorpion/sombras_piso.gd
const POR_METRO := 8
const ALTO := 2.2  # lo que está más arriba no apoya


func _initialize() -> void:
	_hacer()


func _hacer() -> void:
	var arena: Node3D = load("res://terrarios/arena_desierto.tscn").instantiate()
	root.add_child(arena)
	for i in 4:
		await physics_frame
	var medida := Terrario.INTERIOR.size
	var im := Image.create(int(medida.x) * POR_METRO, int(medida.z) * POR_METRO, false, Image.FORMAT_L8)
	var espacio := arena.get_world_3d().direct_space_state
	var saltear: Array[RID] = []
	for c in arena.get_node("Decorado/Medanos").find_children("*", "CollisionObject3D", true, false):
		saltear.append(c.get_rid())
	for y in im.get_height():
		for x in im.get_width():
			var p := Vector3((x + 0.5) / POR_METRO - medida.x / 2.0, 0.35, (y + 0.5) / POR_METRO - medida.z / 2.0)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * ALTO, p, 1)
			q.hit_from_inside = true
			q.exclude = saltear
			if espacio.intersect_ray(q):
				im.set_pixel(x, y, Color.WHITE)
	# desenfocar achicando y agrandando
	var chica := im.duplicate() as Image
	chica.resize(im.get_width() / 8, im.get_height() / 8, Image.INTERPOLATE_BILINEAR)
	chica.resize(im.get_width(), im.get_height(), Image.INTERPOLATE_CUBIC)
	chica.save_png("res://terrarios/escorpion/piso.png")
	print("listo")
	quit()
