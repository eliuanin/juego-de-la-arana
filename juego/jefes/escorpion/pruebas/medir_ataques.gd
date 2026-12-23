extends SceneTree
## Mide sobre la malla deformada hasta dónde llega cada ataque. Distancias desde el centro del escorpión.
## godot --headless --path juego --script res://jefes/escorpion/pruebas/medir_ataques.gd

const ATAQUES := {
	"pinzazo": [["pinza_R", "dedo_R"], 21, 26], "tenaza": [["pinza_L", "dedo_L", "pinza_R", "dedo_R"], 19, 24],
	"aguijonazo": [["aguijon"], 26, 31], "coletazo": [["cola2", "cola3", "cola4", "cola5", "aguijon"], 19, 30]}

var sk: Skeleton3D
var puntos := {}   # hueso -> puntos en sus ejes


func _initialize() -> void:
	_medir()


func _medir() -> void:
	var m: Node3D = load("res://jefes/escorpion/escorpion.glb").instantiate()
	root.add_child(m)
	await process_frame
	sk = m.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	for malla: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var d := malla.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var h: PackedInt32Array = d[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = d[Mesh.ARRAY_WEIGHTS]
		var n := h.size() / v.size()
		for i in v.size():
			var k := 0
			for j in n:
				if w[i * n + j] > w[i * n + k]: k = j
			var enlace := h[i * n + k]
			var hueso := malla.skin.get_bind_name(enlace)
			if hueso == &"": hueso = sk.get_bone_name(malla.skin.get_bind_bone(enlace))
			if not puntos.has(String(hueso)): puntos[String(hueso)] = PackedVector3Array()
			puntos[String(hueso)].append(malla.skin.get_bind_pose(enlace) * v[i])
	for a: String in ATAQUES:
		var c: Array = ATAQUES[a]
		print("== %s (daño en el documento: %d a %d)" % [a, c[1], c[2]])
		ap.play(a)
		var todo := []
		for f in int(round(ap.get_animation(a).length * 30)) + 1:
			ap.seek(f / 30.0, true)
			todo.append([f] + _cajas(c[0]))
		var mejor := 0.0
		for r: Array in todo: mejor = maxf(mejor, r[4] if a == "coletazo" else r[1])
		var rango := todo.filter(func(r: Array) -> bool: return (r[4] if a == "coletazo" else r[1]) > mejor - 0.4).map(func(r: Array) -> int: return r[0])
		print("  máximo %.2f; a menos de 0,4 del máximo en los cuadros %s" % [mejor, rango])
		for r: Array in todo:
			if r[0] >= c[1] - 6 and r[0] <= c[2] + 7:
				print("  %2d%s adelante %.2f atrás %.2f costado %.2f radio %.2f alto %.2f a %.2f" % [r[0], "*" if r[0] >= c[1] and r[0] <= c[2] else " ", r[1], r[2], r[3], r[4], r[5], r[6]])
		if a == "coletazo":
			_por_distancia(ap, c)
	quit()


func _cajas(huesos: Array) -> Array:
	var z1 := -99.0; var z0 := 99.0; var x := 0.0; var r := 0.0; var y0 := 99.0; var y1 := -99.0
	for h: String in huesos:
		var t := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(h))
		for p in t * puntos[h]:
			z1 = maxf(z1, p.z); z0 = minf(z0, p.z); x = maxf(x, absf(p.x)); r = maxf(r, Vector2(p.x, p.z).length()); y0 = minf(y0, p.y); y1 = maxf(y1, p.y)
	return [z1, -z0, x, r, y0, y1]


## Alto de la cola que barre según a qué distancia del centro está parada la araña.
func _por_distancia(ap: AnimationPlayer, c: Array) -> void:
	var y0 := {}; var y1 := {}
	for f in range(c[1], c[2] + 1):
		ap.seek(f / 30.0, true)
		for h: String in c[0]:
			var t := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(h))
			for p in t * puntos[h]:
				var k := int(Vector2(p.x, p.z).length())
				y0[k] = minf(y0.get(k, 99.0), p.y); y1[k] = maxf(y1.get(k, -99.0), p.y)
	for k in range(1, 9):
		if y0.has(k): print("  a %d-%d del centro: alto %.2f a %.2f" % [k, k + 1, y0[k], y1[k]])
