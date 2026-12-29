class_name VientoChupa
extends Node3D
## El viento al revés: tiras de aire que salen de donde está la araña, pasan por arriba del borde del tronco y se meten en el
## abanico. Es el aviso de que la va a chupar, y sigue mientras la trae.

const TIRAS := 34
const ANCHO := 2.6
const LARGO := Vector2(2.2, 4.2)
const GRUESO := 0.11
const ALTO := 9.0
## Vueltas de aire por segundo, y en cuánto aparece y se va.
const VA := 1.5
const APARECE := 0.35

var _jefe: Kuroyama
var _t := 0.0
var _dura := 1.0
var _de := Vector3.ZERO
var _aire: StandardMaterial3D
var _tiras: Array[MeshInstance3D] = []
static var _hebra: ArrayMesh


## Con jefe nulo queda quieta en el lugar: así la dibuja la precarga.
static func soplar(en: Node, jefe: Kuroyama, dura: float) -> VientoChupa:
	var v := VientoChupa.new()
	v._jefe = jefe
	v._dura = dura
	v._aire = TiroKuroyama.aire()
	v._aire.albedo_color.a = 0.0 if jefe else 0.8
	if not _hebra:
		_hebra = _hilo()
	for i in TIRAS:
		var m := MeshInstance3D.new()
		m.mesh = _hebra
		m.material_override = v._aire
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v._tiras.append(m)
		v.add_child(m)
	en.add_child(v)
	return v


## El camino de abajo del tronco hasta adentro del ring: primero para arriba y después para el medio, así no raspa el borde.
static func camino(de: Vector3, a: Vector3, s: float) -> Vector3:
	var alto := Vector3(de.x, maxf(a.y, de.y) + ALTO, de.z)
	return de.lerp(alto, s).lerp(alto.lerp(a, s), s)


func _physics_process(delta: float) -> void:
	if not _jefe:
		return
	_t += delta
	if _t >= _dura or not is_instance_valid(_jefe):
		queue_free()
		return
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if arana and not arana.agarrada:
		_de = arana.global_position + Vector3.UP
	var a := _jefe.modelo.lugar("abanico", Vector3(0, 1.9, 0))
	_aire.albedo_color.a = 0.85 * minf(_t / APARECE, 1.0) * clampf((_dura - _t) / APARECE, 0.0, 1.0)
	for i in TIRAS:
		var s := fposmod(float(i) / TIRAS + _t * VA * (0.6 + 0.4 * minf(_t, 1.0)), 1.0)
		var p := camino(_de, a, s)
		var sigue := camino(_de, a, minf(s + 0.02, 1.02)) - p
		var gira := TAU * (i * 0.382 + _t * 0.9 + s)
		var ancho := lerpf(ANCHO, 0.35, s) * (0.45 + 0.55 * fposmod(i * 0.618, 1.0))
		var largo := lerpf(LARGO.x, LARGO.y, fposmod(i * 0.755, 1.0)) * smoothstep(0.0, 0.15, s) * smoothstep(1.0, 0.85, s) + 0.01
		var base := Basis.looking_at(sigue.normalized(), Vector3.RIGHT if absf(sigue.normalized().y) > 0.95 else Vector3.UP)
		base *= Basis(Vector3.FORWARD, gira)
		_tiras[i].global_transform = Transform3D(base.scaled_local(Vector3(1.0, 1.0, largo)), p + base.y * ancho)


## Una raya de aire, de punta a punta en Z, en cruz para que se vea de cualquier lado.
static func _hilo() -> ArrayMesh:
	var v := PackedVector3Array()
	for lado: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		for i in 6:
			var a := i / 6.0
			var b := (i + 1) / 6.0
			var ga := lado * GRUESO * sin(PI * a)
			var gb := lado * GRUESO * sin(PI * b)
			var pa := Vector3(0, 0, a - 0.5)
			var pb := Vector3(0, 0, b - 0.5)
			v.append_array([pa - ga, pa + ga, pb + gb, pa - ga, pb + gb, pb - gb])
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return m
