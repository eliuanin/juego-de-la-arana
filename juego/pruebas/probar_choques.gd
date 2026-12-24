extends SceneTree
## Comprueba que los choques de la arena del escorpión coincidan con lo que se ve: tira rayos a cada pieza desde
## los costados y desde arriba, y compara dónde pega contra el dibujo y dónde contra el choque.
## godot --headless --path juego --script res://pruebas/probar_choques.gd

## Tres de cada cuatro rayos pegan en el choque a esta distancia, o menos, de donde pegan en el dibujo.
const HOLGURA := 0.45
## Se toleran huecos y flecos: hasta esta parte de los rayos puede pegar en uno solo de los dos.
const SUELTOS := 0.3
## Hojas, ramitas y papeles que cuelgan: el choque es lo macizo del medio.
const RAMAJE: Array[String] = ["Arbol"]
## Hojas blandas, finitos, o pegados al vidrio donde el cuerpo de la araña no llega: no llevan choque.
const SIN_CHOQUE: Array[String] = ["Agave", "Espadas", "Estandarte", "Reloj", "Detalles", "Laja", "BarraLampara"]

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _probar() -> void:
	var arena: Node3D = load("res://terrarios/arena_desierto.tscn").instantiate()
	root.add_child(arena)
	for i in 5:
		await physics_frame
	var piezas: Array[Node3D] = []
	for n: Node3D in arena.get_node("Modelo").get_children():
		if n.name.begins_with("Salientes"):
			for s: Node3D in n.get_children():
				piezas.append(s)
		elif not n.name.begins_with("Pared") and not n.name in [&"Piso", &"Tapa"]:
			piezas.append(n)
	for n: Node3D in arena.get_node("Decorado").get_children():
		piezas.append(n)
	for p in piezas:
		if not SIN_CHOQUE.any(func(x: String) -> bool: return p.name.begins_with(x)):
			_medir(p)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _medir(pieza: Node3D) -> void:
	var mallas := []
	var caja := AABB()
	for m: MeshInstance3D in pieza.find_children("*", "MeshInstance3D", true, false):
		if String(m.get_path()).contains("Sogas"):
			continue
		var suya := m.global_transform * m.get_aabb()
		caja = suya if mallas.is_empty() else caja.merge(suya)
		mallas.append([m.global_transform.affine_inverse(), m.mesh.generate_triangle_mesh(), m.global_transform])
	# solo lo que queda adentro de la pecera
	caja = caja.intersection(AABB(Terrario.INTERIOR.position + Vector3(0.05, 0.4, 0.05), Terrario.INTERIOR.size - Vector3(0.1, 0.4, 0.1)))
	var separa := PackedFloat32Array()
	var pegan := 0
	var uno_solo := 0
	var azar := RandomNumberGenerator.new()
	azar.seed = 3
	var plana := caja.size.x > 40.0 and caja.size.z > 30.0  # los médanos: solo desde arriba
	for i in 400:
		var a := caja.position + caja.size * Vector3(azar.randf(), azar.randf(), azar.randf())
		var dir: Vector3 = [Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][0 if plana else i % 5]
		var desde := a - dir * 60.0
		# de los costados, solo desde adentro: por el vidrio no llega nadie
		if absf(dir.x) > 0.5 and signf(dir.x) != signf(caja.get_center().x) and absf(caja.get_center().x) > 12.0:
			continue
		if absf(dir.z) > 0.5 and signf(dir.z) != signf(caja.get_center().z) and absf(caja.get_center().z) > 12.0:
			continue
		var dibujo := INF
		for m: Array in mallas:
			var r: Dictionary = m[1].intersect_ray(m[0] * desde, (m[0].basis * dir).normalized())
			if r:
				dibujo = minf(dibujo, desde.distance_to(m[2] * r.position))
		var choque := INF
		var q := PhysicsRayQueryParameters3D.create(desde, a + dir * 60.0, 1)
		var saltear: Array[RID] = []
		for k in 12:
			var r := pieza.get_world_3d().direct_space_state.intersect_ray(q)
			if not r:
				break
			if r.collider == pieza or pieza.is_ancestor_of(r.collider):
				choque = desde.distance_to(r.position)
				break
			saltear.append(r.rid)
			q.exclude = saltear
		if dibujo == INF and choque == INF:
			continue
		if dibujo == INF or choque == INF:
			uno_solo += 1
		else:
			separa.append(absf(dibujo - choque))
			pegan += 1
	if pegan + uno_solo == 0:
		return
	separa.sort()
	var casi: float = separa[separa.size() * 3 / 4] if separa else INF
	var ramaje := RAMAJE.any(func(x: String) -> bool: return pieza.name.begins_with(x))
	var sueltos := float(uno_solo) / (pegan + uno_solo)
	_ver("%s/%s" % [pieza.get_parent().name, pieza.name], pegan > 0 and (casi < HOLGURA and sueltos < SUELTOS or ramaje and casi < HOLGURA * 2.0),
		"se separa %.2f o menos, sueltos %d%%" % [casi, roundi(sueltos * 100)])
