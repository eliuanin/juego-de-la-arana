class_name TiroKuroyama
extends Node3D
## Lo que Kuroyama tira de lejos: el puñado de sal, y la onda de viento con la que baja a la araña del techo o de una pared.
## Va derecho a donde ella estaba cuando lo tiró, así un dash la esquiva. Con F se frena. Si ella está abajo del tronco, va por
## arriba, para pasar el borde.

const SAL := Color(0.97, 0.97, 1.0)
const AIRE := Color(0.80, 0.93, 1.0)
## A qué velocidad van, a cuánto de la araña le dan, y hasta dónde siguen después de pasarla.
const VA := {"sal": 24.0, "viento": 27.0}
const TOCA := {"sal": 1.9, "viento": 2.6}
const SIGUE := 5.0
const MEDIO := 1.1
## Por arriba: cuánto se levanta, y en cuánto llega.
const COMBA := 7.5
const TARDA := 0.85

## Cuánto más grande que lo normal, y qué pasa si le entra entero.
var ancho := 1.0
var al_dar := Callable()
var _golpe: Golpe
var _viento := false
var _hacia := Vector3.ZERO
var _queda := 0.0
var _va := 0.0
var _comba := 0.0
var _larga := 1.0
var _recto := Vector3.ZERO
var _aire: StandardMaterial3D
static var _arco: ArrayMesh


static func tirar(en: Node, desde: Vector3, a: Vector3, golpe: Golpe, viento := false, comba := false) -> TiroKuroyama:
	var t := TiroKuroyama.new()
	t._golpe = golpe
	t._viento = viento
	t._hacia = (a - desde).normalized()
	t._va = VA["viento" if viento else "sal"]
	t._larga = desde.distance_to(a)
	t._queda = t._larga + SIGUE
	t._recto = desde
	if comba:
		t._comba = COMBA
		t._va = maxf(t._va, t._larga / TARDA)
	en.add_child(t)
	t.add_to_group("tiros")
	t.global_position = desde
	var arriba := Vector3.UP if absf(t._hacia.y) < 0.95 else Vector3.RIGHT
	t.look_at(desde + t._hacia, arriba)
	golpe.de_lejos = true
	golpe.direccion = t._hacia
	if viento:
		t._armar_viento()
	else:
		t._armar_sal()
	return t


func _physics_process(delta: float) -> void:
	var paso := _va * delta
	_recto += _hacia * paso
	var s := 1.0 - (_queda - SIGUE - paso) / _larga
	global_position = _recto + Vector3.UP * _comba * 4.0 * s * (1.0 - s)
	_queda -= paso
	if _viento:
		rotate_object_local(Vector3.FORWARD, 5.0 * delta)
		scale = Vector3.ONE * minf(scale.x + 2.4 * ancho * delta, 1.9 * ancho)
		_aire.albedo_color.a = 0.9 * clampf(_queda / SIGUE, 0.0, 1.0)
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if _golpe and arana and arana.vida.actual > 0.0 and not arana.agarrada:
		var medio := arana.global_position + arana.global_basis.y * MEDIO
		if medio.distance_to(global_position) < TOCA["viento" if _viento else "sal"] * lerpf(1.0, ancho, 0.5):
			_golpe.punto = medio
			arana.vida.recibir(_golpe)
			Impacto.mostrar(get_parent(), _golpe)
			if _golpe.resultado == Golpe.Resultado.RECIBIDO and al_dar.is_valid():
				al_dar.call()
			var frenado := _golpe.resultado in [Golpe.Resultado.DESVIADO, Golpe.Resultado.GUARDIA]
			_golpe = null
			if frenado or not _viento:
				queue_free()
				return
	if _queda <= 0.0:
		queue_free()


## Se lo lleva el Vendaval de la araña: ya no le pega a nadie.
func llevarselo(hacia: Vector3) -> void:
	_golpe = null
	_hacia = hacia
	_comba = 0.0
	_recto = global_position
	_queda = SIGUE


func _armar_sal() -> void:
	var grano := BoxMesh.new()
	grano.size = Vector3.ONE * 0.2
	grano.material = _material(SAL)
	for i in 26:
		var m := MeshInstance3D.new()
		m.mesh = grano
		m.position = Vector3(randfn(0.0, 0.45), randfn(0.0, 0.45), randfn(0.0, 0.8))
		m.rotation = Vector3(randf(), randf(), randf()) * TAU
		m.scale = Vector3.ONE * randf_range(0.5, 1.5)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


func _armar_viento() -> void:
	_aire = aire()
	scale = Vector3.ONE * 0.9
	for i in 9:  # medialunas de aire, una atrás de otra
		var m := MeshInstance3D.new()
		m.mesh = arco()
		m.material_override = _aire
		m.position.z = 0.55 * (i / 3) + 0.15 * (i % 3)
		m.rotation.z = TAU * i / 3.0 + 0.5 * (i / 3)
		m.scale = Vector3.ONE * (1.7 - 0.35 * (i / 3))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


static func aire() -> StandardMaterial3D:
	var m := _material(AIRE)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.9
	return m


## Una medialuna de aire.
static func arco() -> ArrayMesh:
	if not _arco:
		_arco = _cinta()
	return _arco


static func _cinta() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := 14
	for i in n + 1:
		var a := 1.7 * (float(i) / n - 0.5)
		var ancho := 0.34 * sin(PI * i / n)
		v.append(Vector3(cos(a), sin(a), 0.0) * (1.0 + ancho))
		v.append(Vector3(cos(a), sin(a), 0.0) * (1.0 - ancho) + Vector3(0, 0, ancho))
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, datos)
	return m


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m
