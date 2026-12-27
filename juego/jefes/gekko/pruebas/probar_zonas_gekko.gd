extends SceneTree
## Que los cortes le entren a Yamori donde se lo ve: compara la malla ya posada con sus zonas de golpe en plena pelea (piso, pared
## y techo, las dos fases), y le tira cortes de verdad desde cada lado.
## godot --headless --path juego --fixed-fps 60 --script res://jefes/gekko/pruebas/probar_zonas_gekko.gd -- [cuerpo|cortes]

const TOLERA := 0.12

var fallas := 0
var e: Node3D
var arana: Arana
var gekko: Gekko
var piel := []  # [hueso, dónde va en sus ejes, peso] de cada punto, de a cuatro huesos


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print(("bien   " if bien else "FALLA  ") + que + "  " + str(dato))
	fallas += int(not bien)


func _armar() -> void:
	Engine.time_scale = 1.0
	if e:
		e.free()
	await physics_frame
	e = load("res://terrarios/pelea_gekko.tscn").instantiate()
	root.add_child(e)
	await physics_frame
	arana = e.get_node("Arana")
	gekko = e.get_node("Gekko")
	arana.controlada = false
	arana.vida.maxima = 100000.0
	arana.vida.actual = 100000.0
	gekko.ataca = false
	gekko.se_mueve = false
	gekko.azar.seed = 5
	gekko._poner(gekko.sobre(Vector3.ZERO, Vector3.UP), Vector3.UP, Vector3.BACK)
	gekko.estado = "ronda"


func _leer_piel() -> void:
	piel.clear()
	var s := gekko.modelo._huesos
	for m: MeshInstance3D in gekko.modelo.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or not m.skin or String(m.name).ends_with("_tinta") or m.name in ["farol", "papel", "cadena", "soga_cola", "ojos"]:
			continue
		var a := m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var k := b.size() / v.size()
		for i in range(0, v.size(), 61):
			var punto := []
			for j in k:
				if w[i * k + j] > 0.01:
					var u := b[i * k + j]
					var h := m.skin.get_bind_bone(u)
					if h < 0:
						h = s.find_bone(m.skin.get_bind_name(u))
					punto.append([h, m.skin.get_bind_pose(u) * v[i], w[i * k + j]])
			piel.append(punto)


func _zonas() -> Array:
	return gekko.zonas.get_children().filter(func(z: Node) -> bool: return not z.is_queued_for_deletion()).map(func(z: Node) -> Array:
		var forma: CollisionShape3D = z.get_children().filter(func(n: Node) -> bool: return n is CollisionShape3D)[0]
		var c := forma.shape as CapsuleShape3D
		var medio := forma.global_basis.y * (c.height * 0.5 - c.radius)
		return [forma.global_position - medio, forma.global_position + medio, c.radius])


## Qué parte de la piel queda afuera de las zonas, y cuánto sobresale el peor punto.
func _afuera() -> Vector2:
	var s := gekko.modelo._huesos
	var poses := range(s.get_bone_count()).map(func(i: int) -> Transform3D: return s.global_transform * s.get_bone_global_pose(i))
	var zonas := _zonas()
	var n := 0
	var peor := 0.0
	for punto: Array in piel:
		var p := Vector3.ZERO
		for x: Array in punto:
			p += (poses[x[0]] as Transform3D) * (x[1] as Vector3) * (x[2] as float)
		var sale := INF
		for z: Array in zonas:
			sale = minf(sale, Geometry3D.get_closest_point_to_segment(p, z[0], z[1]).distance_to(p) - z[2])
		n += int(sale > TOLERA)
		peor = maxf(peor, sale)
	return Vector2(100.0 * n / piel.size(), peor)


func _cuerpo() -> void:
	for fase in [1, 2]:
		await _armar()
		if fase == 2:
			gekko.vida.recibir(Golpe.new(5000.0, 1.0, arana))
			for i in Engine.physics_ticks_per_second * 6:
				await physics_frame
				if gekko.fase == 2:
					break
		_leer_piel()
		arana.colocar(Vector3(0, 0, 7))
		for caso: Array in ([["ronda", Vector3.UP], ["barrida", Vector3.UP], ["embestida", Vector3.UP], ["pendulo", Vector3.DOWN], ["pesca", Vector3.DOWN], ["chasquidos", Vector3.BACK]] if fase == 1 else [["mordida", Vector3.UP], ["rebote", Vector3.BACK], ["lengua", Vector3.BACK], ["caida", Vector3.DOWN]]):
			var cara: Vector3 = caso[1]
			gekko._poner(gekko.sobre(Vector3(0, 7, -19) if cara == Vector3.BACK else Vector3(0, 0, -3), cara), cara, Vector3.DOWN if cara == Vector3.BACK else Vector3.BACK)
			for i in 20:
				await physics_frame
			gekko.atacar(caso[0])
			var suma := 0.0
			var van := 0
			var peor := 0.0
			for i in Engine.physics_ticks_per_second * 5:
				await physics_frame
				Engine.time_scale = 1.0
				if gekko.estado != "ataque":
					break
				if i % 24 == 0:
					var a := _afuera()
					suma += a.x
					peor = maxf(peor, a.y)
					van += 1
			_ver("fase %d, %s: la zona cubre lo que se ve" % [fase, caso[0]], suma / van < 3.0 and peor < 0.75, "afuera %.1f%%, lo que más sale %.2f" % [suma / van, peor])


## Desde qué distancia de lo que se ve le entra un corte, de cada lado.
func _cortes() -> void:
	for lado: Array in [["de frente", 0.0, 7.0], ["de costado", 90.0, 4.5], ["en diagonal", 135.0, 5.0], ["de atrás", 180.0, 8.5]]:
		var llega := 0.0
		for lejos: float in [3.0, 3.5, 4.0, 4.5, 5.0, 5.5, 6.0, 6.5, 7.0, 7.5, 8.0, 9.0, 10.0, 11.0, 12.0]:
			await _armar()
			var va := Vector3(sin(deg_to_rad(lado[1])), 0, cos(deg_to_rad(lado[1])))
			arana.colocar(va * lejos)
			arana.mirar_hacia(Vector2(-va.x, -va.z))
			for i in 6:
				await physics_frame
			gekko._poner(gekko.sobre(Vector3.ZERO, Vector3.UP), Vector3.UP, Vector3.BACK)
			await physics_frame
			gekko.set_physics_process(false)
			var antes := gekko.vida.actual
			arana.katana.atacar()
			for i in Engine.physics_ticks_per_second / 2:
				await physics_frame
				Engine.time_scale = 1.0
			if gekko.vida.actual < antes:
				llega = lejos
		_ver("un corte %s entra desde lejos" % lado[0], llega >= lado[2], "hasta %.1f" % llega)


func _probar() -> void:
	var a := OS.get_cmdline_user_args()
	if not a or a[0] == "cuerpo":
		await _cuerpo()
	if not a or a[0] == "cortes":
		await _cortes()
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
