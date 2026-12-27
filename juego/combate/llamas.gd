class_name Llamas
extends Node3D
## El dibujo de una mancha de fuego en el piso: lenguas, llamas que se sueltan, chispas y el suelo hecho brasa. Solo dibujo.
## Lo usa FuegoPiso (jefes/gekko/fuego_piso.gd), y por él también el farolazo de la araña.
## Cada mancha son dos mallas, compartidas por todas: el movimiento lo hace llamas.gdshader.

const LADOS := 9
const ANILLOS := 11
const PRENDE_EN := 0.3

static var _hechas := {}
static var _fuego: ShaderMaterial
static var _brasas: ShaderMaterial

var _lenguas := MeshInstance3D.new()
var _suelo := MeshInstance3D.new()
var _prende := -1.0


static func crear(radio: float, chica: bool) -> Llamas:
	var l := Llamas.new()
	if not _fuego:
		_fuego = ShaderMaterial.new()
		_fuego.shader = preload("res://combate/llamas.gdshader")
		_brasas = ShaderMaterial.new()
		_brasas.shader = preload("res://combate/brasas.gdshader")
	if not _hechas.has(chica):
		_hechas[chica] = _malla(chica)
	if not _hechas.has(radio):
		_hechas[radio] = _disco(radio)
	l._lenguas.mesh = _hechas[chica]
	l._lenguas.material_override = _fuego
	l._lenguas.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 4, 4))
	l._suelo.mesh = _hechas[radio]
	l._suelo.material_override = _brasas
	l._suelo.position.y = 0.04
	for m: MeshInstance3D in [l._lenguas, l._suelo]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.add_child(m)
	l.rotation.y = randf() * TAU
	l.arder(0.0, 1.0)
	return l


## edad: hace cuánto prendió. queda: 1 mientras arde y baja a 0 al apagarse.
func arder(edad: float, queda: float) -> void:
	var p := minf(clampf(edad / PRENDE_EN, 0.0, 1.0), queda)
	if p == _prende:
		return
	_prende = p
	_lenguas.set_instance_shader_parameter("prende", p)
	_suelo.set_instance_shader_parameter("prende", p)


static func _malla(chica: bool) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# cuántas, a qué distancia del centro, alto y ancho
	var coronas := [[3, 0.34, 1.75, 0.34], [6, 0.92, 1.00, 0.21]] if chica else [[1, 0.0, 2.35, 0.44], [5, 0.52, 1.60, 0.31], [9, 1.08, 0.95, 0.20]]
	for c: Array in coronas:
		var gira := azar.randf() * TAU
		for i: int in c[0]:
			var a: float = gira + TAU * (i + azar.randf_range(-0.22, 0.22)) / c[0]
			var pie: Vector2 = Vector2(cos(a), sin(a)) * c[1] * azar.randf_range(0.85, 1.12)
			_lengua(st, pie, c[2] * azar.randf_range(0.82, 1.15), c[3] * azar.randf_range(0.88, 1.12), azar.randf(), 0.0)
	for i in 2 if chica else 4:
		_lengua(st, Vector2.from_angle(azar.randf() * TAU) * 0.6, 0.55, 0.15, azar.randf(), 0.5)
	for i in 4 if chica else 9:
		_lengua(st, Vector2.from_angle(azar.randf() * TAU) * 0.95, 0.10, 0.030, azar.randf(), 1.0, 4, 3)
	st.index()
	return st.commit()


## Una gota parada: panza abajo y punta fina arriba.
static func _lengua(st: SurfaceTool, pie: Vector2, alto: float, ancho: float, azar: float, clase: float, lados := LADOS, anillos := ANILLOS) -> void:
	for j in anillos:
		for i in lados:
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var h := float(j + e.y) / anillos
				var a := TAU * ((i + e.x) % lados) / lados
				var cae := (_perfil(h + 0.01) - _perfil(h - 0.01)) / 0.02 * ancho / alto
				st.set_normal(Vector3(cos(a), clampf(-cae, -2.0, 2.0), sin(a)).normalized())
				st.set_uv(Vector2(a / TAU, h))
				st.set_uv2(pie)
				st.set_color(Color(azar, clase, 0))
				st.add_vertex(Vector3(cos(a) * _perfil(h) * ancho, h * alto, sin(a) * _perfil(h) * ancho))


static func _perfil(h: float) -> float:
	h = clampf(h, 0.0, 1.0)
	return 2.75 * pow(h, 0.42) * pow(1.0 - h, 1.5)


static func _disco(radio: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 24:
		for uv: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / 24), Vector2.from_angle(TAU * (i + 1) / 24)]:
			st.set_uv(uv * 1.1)
			st.add_vertex(Vector3(uv.x, 0, uv.y) * radio * 1.1)
	return st.commit()
