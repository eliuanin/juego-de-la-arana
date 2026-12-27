class_name CadenaGecko
extends Node3D
## La cadena que engancha el farol de Yamori a la argolla de su cola. Se mueve sola entre las dos puntas: cuelga, hace
## panza cuando está floja y se tensa en los golpes. Los eslabones no se estiran: si el farol se aleja, salen más de la argolla.
## Sigue a la cola y al farol en cualquier animación, así que al animar no hay que tocarla.

## Un eslabón: largo de punta a punta, ancho y grosor del alambre. Se enganchan uno adentro del otro, de a uno acostado y
## uno parado.
const LARGO := 0.34
const ANCHO := 0.23
const ALAMBRE := 0.048
const PASO := LARGO - ALAMBRE * 2.0
const MAXIMO := 90
const HIERRO := Color("4d4a57")
const TINTA := 2.0
## Cómo cae: en cuántos tramos se calcula, cuánto pesa, cuánto se frena, y cuánto más larga es que la distancia.
const TRAMOS := 14
const CAIDA := 45.0
const ROCE := 5.0
const FLOJA := 1.03
const VUELTAS := 8

var _puntos: Array[Vector3] = []
var _antes: Array[Vector3] = []
var _eslabones := MultiMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_eslabones.transform_format = MultiMesh.TRANSFORM_3D
	_eslabones.mesh = _eslabon()
	_eslabones.instance_count = MAXIMO
	_eslabones.visible_instance_count = 0
	var tinta := ShaderMaterial.new()
	tinta.shader = EstiloComic.TINTA
	tinta.set_shader_parameter("grosor", TINTA)
	tinta.set_shader_parameter("distancia_ref", 9.0)
	for material: Material in [EstiloComic.pintura(null, HIERRO, 0.6, 0.85), tinta]:
		var m := MultiMeshInstance3D.new()
		m.multimesh = _eslabones
		m.material_override = material
		m.custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
		if material == tinta:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


## Derecha entre las dos puntas, sin envión.
func plantar(de: Vector3, hasta: Vector3) -> void:
	_puntos.clear()
	for i in TRAMOS + 1:
		_puntos.append(de.lerp(hasta, float(i) / TRAMOS))
	_antes = _puntos.duplicate()


func pasar(delta: float, de: Vector3, hasta: Vector3) -> void:
	if not _puntos or _puntos[0].distance_to(de) > 6.0:
		plantar(de, hasta)
	var tramo := de.distance_to(hasta) * FLOJA / TRAMOS
	var frena := exp(-ROCE * delta)
	for i in range(1, TRAMOS):
		var ahora := _puntos[i]
		_puntos[i] += (ahora - _antes[i]) * frena + Vector3.DOWN * CAIDA * delta * delta
		_antes[i] = ahora
	_puntos[0] = de
	_puntos[TRAMOS] = hasta
	for vuelta in VUELTAS:
		for i in TRAMOS:
			var d := _puntos[i + 1] - _puntos[i]
			var largo := d.length()
			if largo < 0.0001:
				continue
			var corrige := d * (1.0 - tramo / largo)
			if i == 0:
				_puntos[1] -= corrige
			elif i == TRAMOS - 1:
				_puntos[i] += corrige
			else:
				_puntos[i] += corrige * 0.5
				_puntos[i + 1] -= corrige * 0.5
	var zona := Terrario.INTERIOR.grow(-0.08)
	for i in range(1, TRAMOS):
		_puntos[i] = _puntos[i].clamp(zona.position, zona.end)
	_poner()


## Engancha los eslabones desde el farol para arriba; el último queda a medio salir de la argolla.
func _poner() -> void:
	var n := 0
	var i := TRAMOS
	var p := _puntos[TRAMOS]
	var lado := Vector3.RIGHT
	while n < MAXIMO:
		var q := p
		var falta := PASO
		while i > 0:  # avanza un paso por la línea quebrada
			var tramo := q.distance_to(_puntos[i - 1])
			if tramo >= falta:
				q = q.move_toward(_puntos[i - 1], falta)
				falta = 0.0
				break
			falta -= tramo
			q = _puntos[i - 1]
			i -= 1
		if falta > PASO * 0.6:
			break
		var y := (q - p).normalized()
		lado = lado.slide(y)
		lado = lado.normalized() if lado.length() > 0.05 else y.cross(Vector3.BACK).normalized()
		var x := lado if n % 2 == 0 else y.cross(lado)
		_eslabones.set_instance_transform(n, Transform3D(Basis(x, y, x.cross(y)), p + y * PASO * 0.5))
		n += 1
		p = q
		if falta > 0.0:
			break
	_eslabones.visible_instance_count = n


## Un óvalo de alambre redondo, parado en Y.
static func _eslabon() -> ArrayMesh:
	var toro := TorusMesh.new()
	var radio := ANCHO * 0.5 - ALAMBRE
	toro.inner_radius = radio - ALAMBRE * 0.5
	toro.outer_radius = radio + ALAMBRE * 1.5
	toro.rings = 16
	toro.ring_segments = 7
	var datos := toro.get_mesh_arrays()
	var v: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = datos[Mesh.ARRAY_NORMAL]
	var alarga := (LARGO - ANCHO) * 0.5
	for k in v.size():
		v[k] = Vector3(v[k].x, v[k].z + alarga * clampf(v[k].z * 30.0, -1.0, 1.0), v[k].y)
		n[k] = Vector3(n[k].x, n[k].z, n[k].y)
	datos[Mesh.ARRAY_VERTEX] = v
	datos[Mesh.ARRAY_NORMAL] = n
	var orden: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	for k in range(0, orden.size(), 3):  # cambiar dos ejes da vuelta las caras
		var guarda := orden[k + 1]
		orden[k + 1] = orden[k + 2]
		orden[k + 2] = guarda
	datos[Mesh.ARRAY_INDEX] = orden
	datos[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return m
