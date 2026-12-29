extends SceneTree
## Arma lo que deja Kuroyama, a partir de su propio modelo: trofeos/abanico.glb (el abanico, el cinto ya acomodado al cuerpo
## de la araña, el mismo cordón enrollado para el mueble, y el delantal), trofeos/percha_kuroyama.glb (el marco) y
## trofeos/almohadon.glb (el mueble). Las pinturas las ponen trofeos/abanico.gd y estilo/estilo_mundo.gd.
## godot --headless --path juego --script RUTA/terrario/fuentes/trofeos/kuroyama.gd ; después, --import.

## Lo que mide el modelo del juego por cada unidad de Blender (piezas_kuroyama.py), y el centro del cordón ahí.
const U := 0.7
## El cinto: a qué altura del cuerpo va (ejes de la araña, +Z adelante), y cuánto mide el cordón contra el del jefe.
const CINTO_Z := -0.66
const CINTO := 0.25
## Cuánto se separa el medio del cordón de la piel: la mitad de su grueso, un poco hundido en el pelo.
const SEPARA := 0.045
## El cuerpo ahí, medido para el obi (trofeos/obi.gd): según z, la mitad del ancho y del alto.
const CUERPO := [[-1.80, 0.12, 0.12], [-1.62, 0.42, 0.40], [-1.45, 0.55, 0.52], [-1.25, 0.61, 0.58], [-1.10, 0.60, 0.57], [-0.95, 0.56, 0.54], [-0.80, 0.51, 0.48], [-0.64, 0.475, 0.42], [-0.50, 0.40, 0.36]]
const ALTO := 0.77


func _initialize() -> void:
	var k: Node3D = load("res://jefes/kuroyama/kuroyama.glb").instantiate()
	var sk: Skeleton3D = k.find_children("*", "Skeleton3D", true, false)[0]
	var raiz := Node3D.new()
	# el abanico: el origen en la mano, +Y a lo largo del mango y +Z la cara
	var mano := sk.get_bone_global_rest(sk.find_bone("abanico")).orthonormalized()
	var y := mano.basis.y
	var z := Vector3(sin(-0.25), 0.0, cos(-0.25))
	z = (z - y * z.dot(y)).normalized()
	var suyo := Transform3D(Basis(y.cross(z), y, z), mano.origin).affine_inverse()
	_sumar(raiz, "abanico", _malla(k, "gunbai", func(p: Vector3, _caja: AABB) -> Vector3: return suyo * p, 7000))
	_sumar(raiz, "cinto", _malla(k, "soga", _al_cuerpo, 15000))
	_sumar(raiz, "cordon", _malla(k, "soga", func(p: Vector3, _caja: AABB) -> Vector3: return (p - Vector3(0, 2.25, -0.15)) * 0.36, 15000))
	# el delantal: cuelga de su borde de arriba y casi sin la panza
	_sumar(raiz, "delantal", _malla(k, "delantal", func(p: Vector3, _caja: AABB) -> Vector3: return Vector3(p.x, p.y - 2.219, (p.z - 2.3) * 0.30), 0))
	_guardar(raiz, "abanico")
	_guardar(_marco(), "percha_kuroyama")
	_guardar(_almohadon(), "almohadon")
	quit()


func _guardar(raiz: Node3D, nombre: String) -> void:
	raiz.name = "raiz"  # con otro nombre que las piezas, si no Godot las renombra
	root.add_child(raiz)
	for n in raiz.get_children():
		n.owner = raiz
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	doc.append_from_scene(raiz, estado)
	print(nombre, " ", error_string(doc.write_to_filesystem(estado, "res://trofeos/%s.glb" % nombre)))


func _sumar(raiz: Node3D, nombre: String, malla: Mesh) -> void:
	var m := MeshInstance3D.new()
	m.name = nombre
	m.mesh = malla
	raiz.add_child(m)


# ---- el cinto

func _mide(z: float) -> Vector2:
	for i in CUERPO.size() - 1:
		if z <= CUERPO[i + 1][0]:
			var q := clampf(inverse_lerp(CUERPO[i][0], CUERPO[i + 1][0], z), 0.0, 1.0)
			return Vector2(lerpf(CUERPO[i][1], CUERPO[i + 1][1], q), lerpf(CUERPO[i][2], CUERPO[i + 1][2], q))
	return Vector2(CUERPO[-1][1], CUERPO[-1][2])


## Un punto sobre el cuerpo: giro (0 arriba, positivo a su izquierda), lugar a lo largo, y cuánto afuera de la piel.
func _sobre(giro: float, z: float, afuera: float) -> Vector3:
	var m := _mide(z)
	return Vector3(sin(giro) * (m.x + afuera), ALTO + cos(giro) * (m.y + afuera), z)


## Lleva un punto del cordón del jefe a la cintura de la araña. La vuelta se ajusta a su cuerpo; el moño y las puntas quedan
## acostados sobre el lomo, siguiéndole la forma.
func _al_cuerpo(p: Vector3, caja: AABB) -> Vector3:
	var x := p.x / U
	var fondo := -p.z / U   # para atrás del jefe
	var alto := p.y / U
	const E := CINTO * U
	if caja.size.x > 5.0:  # la vuelta
		var a := atan2(fondo - 0.22, x)
		var medio := Vector2(3.72 * cos(a), 3.62 * sin(a)).length()
		var afuera := (Vector2(x, fondo - 0.22).length() - medio) * E
		var largo := (alto - (3.62 - 0.38 * maxf(0.0, -sin(a)))) * E
		return _sobre(atan2(-cos(a), sin(a)), CINTO_Z - largo, SEPARA + afuera)
	var sube := (fondo - 3.84) * E
	if caja.position.y < 1.2:  # las puntas con borla: bajan una por cada costado
		var lado := clampf(x / 0.35, -1.0, 1.0)
		var baja := (3.6 - alto) * E
		return _sobre(-lado * (0.10 + baja * 2.3), CINTO_Z - 0.03 - absf(x) * E * 0.75, SEPARA + sube * 0.7)
	var z := CINTO_Z - (alto - 3.66) * E
	return _sobre(-x * E / 0.50, z, SEPARA + sube)


## Una pieza del jefe, quieta y sin huesos, pasada por esa función, y con menos triángulos si hace falta.
func _malla(k: Node, nombre: String, lleva: Callable, triangulos: int) -> ArrayMesh:
	var datos := (k.find_child(nombre) as MeshInstance3D).mesh.surface_get_arrays(0)
	var v: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = datos[Mesh.ARRAY_TEX_UV]
	var tris: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	var mismo := _pegar(v)
	var padre := PackedInt32Array()
	for i in v.size():
		padre.append(i)
	for t in range(0, tris.size(), 3):
		for q in [1, 2]:
			padre[_raiz(padre, mismo[tris[t + q]])] = _raiz(padre, mismo[tris[t]])
	var cajas := {}
	for i in v.size():
		var r := _raiz(padre, mismo[i])
		cajas[r] = (cajas[r] as AABB).expand(v[i]) if cajas.has(r) else AABB(v[i], Vector3.ZERO)
	var nuevos := PackedVector3Array()
	for i in v.size():
		nuevos.append(lleva.call(v[i], cajas[_raiz(padre, mismo[i])]))
	var normales := PackedVector3Array()
	normales.resize(v.size())
	for t in range(0, tris.size(), 3):
		var a := nuevos[tris[t]]
		var n := (nuevos[tris[t + 2]] - a).cross(nuevos[tris[t + 1]] - a)
		for q in 3:
			normales[mismo[tris[t + q]]] += n
	for i in v.size():
		normales[i] = normales[mismo[i]].normalized()
	var salida := []
	salida.resize(Mesh.ARRAY_MAX)
	salida[Mesh.ARRAY_VERTEX] = nuevos
	salida[Mesh.ARRAY_NORMAL] = normales
	salida[Mesh.ARRAY_TEX_UV] = uv
	salida[Mesh.ARRAY_INDEX] = tris
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, salida)
	if triangulos > 0:
		var st := SurfaceTool.new()
		st.create_from(malla, 0)
		var menos := st.generate_lod(0.02, triangulos * 3)
		print(nombre, " ", tris.size() / 3, " -> ", menos.size() / 3)
		var nuevo := {}  # los puntos que ya no usa nadie, afuera
		var quedan := PackedInt32Array()
		for i in menos.size():
			if not nuevo.has(menos[i]):
				nuevo[menos[i]] = quedan.size()
				quedan.append(menos[i])
			menos[i] = nuevo[menos[i]]
		for cual: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV]:
			var todos: Variant = salida[cual]
			var algunos: Variant = todos.duplicate()
			algunos.resize(quedan.size())
			for i in quedan.size():
				algunos[i] = todos[quedan[i]]
			salida[cual] = algunos
		salida[Mesh.ARRAY_INDEX] = menos
		malla = ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, salida)
	return malla


## Para cada punto, el primero que está en el mismo lugar.
func _pegar(v: PackedVector3Array) -> PackedInt32Array:
	var vistos := {}
	var mismo := PackedInt32Array()
	for i in v.size():
		var c := Vector3i((v[i] * 2000.0).round())
		if not vistos.has(c):
			vistos[c] = i
		mismo.append(vistos[c])
	return mismo


func _raiz(padre: PackedInt32Array, i: int) -> int:
	while padre[i] != i:
		padre[i] = padre[padre[i]]
		i = padre[i]
	return i


# ---- los muebles

func _material(nombre: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = nombre
	return m


## Junta formas simples por material: {material: [[malla, lugar], ...]}.
func _juntar(raiz: Node3D, nombre: String, partes: Dictionary) -> void:
	var malla := ArrayMesh.new()
	for material: String in partes:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in partes[material]:
			st.append_from(p[0], 0, p[1])
		st.set_material(_material(material))
		st.commit(malla)
	_sumar(raiz, nombre, malla)


func _caja(tamano: Vector3, lugar: Vector3, giro := Vector3.ZERO) -> Array:
	var c := BoxMesh.new()
	c.size = tamano
	return [c, Transform3D(Basis.from_euler(giro), lugar)]


func _tubo(abajo: float, arriba: float, alto: float, lugar: Vector3, giro := Vector3.ZERO, lados := 20) -> Array:
	var c := CylinderMesh.new()
	c.bottom_radius = abajo
	c.top_radius = arriba
	c.height = alto
	c.radial_segments = lados
	c.rings = 1
	return [c, Transform3D(Basis.from_euler(giro), lugar)]


func _aro(adentro: float, afuera: float, lugar: Vector3, giro := Vector3.ZERO) -> Array:
	var c := TorusMesh.new()
	c.inner_radius = adentro
	c.outer_radius = afuera
	c.rings = 20
	c.ring_segments = 8
	return [c, Transform3D(Basis.from_euler(giro), lugar)]


## El marco: dos postes de madera con puntas doradas, una vara de cada lado de la tela, y la tapita con sal al pie.
func _marco() -> Node3D:
	var raiz := Node3D.new()
	var madera := []
	var oro := []
	var soga := []
	var piedra := []
	for lado: float in [-1.0, 1.0]:
		madera.append(_tubo(0.30, 0.25, 7.3, Vector3(lado * 2.95, 3.65, 0)))
		piedra.append(_caja(Vector3(1.0, 0.42, 1.0), Vector3(lado * 2.95, 0.18, 0)))
		oro.append(_tubo(0.33, 0.33, 0.22, Vector3(lado * 2.95, 6.95, 0)))
		oro.append(_tubo(0.30, 0.04, 0.42, Vector3(lado * 2.95, 7.42, 0)))
		oro.append(_tubo(0.335, 0.335, 0.30, Vector3(lado * 2.95, 0.55, 0)))
		for alto: float in [6.35, 2.95]:
			soga.append(_aro(0.25, 0.40, Vector3(lado * 2.95, alto + 0.10, 0), Vector3(0, 0, lado * 0.35)))
			soga.append(_aro(0.25, 0.40, Vector3(lado * 2.95, alto - 0.06, 0), Vector3(0, 0, -lado * 0.35)))
			oro.append(_tubo(0.21, 0.21, 0.16, Vector3(lado * 3.72, alto, 0), Vector3(0, 0, PI / 2.0)))
	madera.append(_tubo(0.18, 0.18, 7.4, Vector3(0, 6.35, 0), Vector3(0, 0, PI / 2.0)))
	madera.append(_tubo(0.14, 0.14, 7.4, Vector3(0, 2.95, 0), Vector3(0, 0, PI / 2.0)))
	var chapa := [_tubo(0.66, 0.60, 0.20, Vector3(0, 0.12, 0.55))]
	for i in 21:
		var a := TAU * i / 21.0
		chapa.append(_tubo(0.05, 0.05, 0.20, Vector3(sin(a) * 0.65, 0.12, 0.55 + cos(a) * 0.65), Vector3.ZERO, 6))
	_juntar(raiz, "marco", {"sumo_corteza": madera, "sumo_oro": oro, "sumo_soga": soga, "granito": piedra, "sumo_chapa_azul": chapa,
		"sumo_sal": [_tubo(0.50, 0.03, 0.72, Vector3(0, 0.55, 0.55), Vector3.ZERO, 24)]})
	return raiz


## Un almohadón de luchador, sobre una tarima baja.
func _almohadon() -> Node3D:
	var raiz := Node3D.new()
	var tela := SurfaceTool.new()
	tela.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 20
	for cara: float in [1.0, -1.0]:
		for i in N:
			for j in N:
				var q: Array[Vector3] = []
				for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					var a := (Vector2(i, j) + d) / N * 2.0 - Vector2.ONE
					var gordo := 0.30 * pow(maxf((1.0 - pow(absf(a.x), 4.0)) * (1.0 - pow(absf(a.y), 4.0)), 0.0), 0.5)
					var hunde := 0.10 * exp(-a.length_squared() * 14.0)
					q.append(Vector3(a.x * (1.18 - 0.07 * (1.0 - a.y * a.y)), 0.62 + cara * gordo - maxf(cara, 0.0) * hunde, a.y * (1.18 - 0.07 * (1.0 - a.x * a.x))))
				for t: Array in ([[0, 1, 2], [0, 2, 3]] if cara > 0.0 else [[0, 2, 1], [0, 3, 2]]):
					for v: int in t:
						tela.add_vertex(q[v])
	tela.index()
	tela.generate_normals()
	var malla := tela.commit()
	var borlas := []
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			borlas.append(_tubo(0.09, 0.03, 0.34, Vector3(x * 1.20, 0.50, z * 1.20), Vector3(z * 0.35, 0, -x * 0.35), 10))
	_juntar(raiz, "almohadon", {"casa_azul": [[malla, Transform3D.IDENTITY]], "sumo_oro": borlas,
		"negro_laca": [_caja(Vector3(2.7, 0.16, 2.7), Vector3(0, 0.26, 0)), _caja(Vector3(0.24, 0.24, 2.3), Vector3(1.0, 0.09, 0)), _caja(Vector3(0.24, 0.24, 2.3), Vector3(-1.0, 0.09, 0))]})
	return raiz
