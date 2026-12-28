class_name MarcasObi
extends Node3D
## Las marcas que deja el obi de Kiyohime en un enemigo. Cada golpe del combo pone una escama, el triángulo del dibujo de la tela,
## hasta cinco: con el lugar de la sexta forman un triángulo grande. Por cada una, el golpe que sigue pega más. El que cierra
## el combo pone la última: la tela le da vueltas al enemigo, aprieta, y las descarga juntas en un solo número.
## Cuelga de la Vida del marcado. Cuándo está atado el obi lo decide arana/katana.gd.

const TOPE := 5
## Cuánto más pega cada golpe por marca, y cuánto daño suma cada una al descargarlas.
const SUMA := 0.04
const DESCARGA := 13.0
## Cuánto tarda la tela en cerrarse, y con cuánta fuerza sacude.
const APRIETA := 0.24
const FUERZA := 2.4
const JADE := Color("1a9e8c")
const JADE_HONDO := Color("0f5b56")
const COBRE := Color("d97c41")
const CLARO := Color("ffe2bd")
const TINTA := Color(0.106, 0.071, 0.094)
## El dibujo: el lado de cada escama, y cuánto se acerca a la cámara para que no la tape el cuerpo.
const LADO := 0.42
const ADELANTE := 0.6
## Dónde va cada una, en filas: tres abajo, dos en el medio y la que cierra arriba.
const LUGARES: Array[Vector2] = [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0, 1)]
## Las vueltas de tela que lo aprietan: de qué radio a cuál, y su medio ancho.
const VUELTAS := 3
const RADIO := Vector2(2.1, 0.45)
const ANCHO := 0.17
const LADOS := 28
const SE_VA := 0.3

var vida: Vida
var cuantas := 0
var _arana: Node3D
var _zona: ZonaGolpeable
var _punto := Vector3.ZERO     # dónde pegó el último, en los ejes de esa zona
var _nacen := PackedFloat32Array()   # hace cuánto está cada una
var _t := 0.0
var _apretando := -1.0         # hace cuánto; negativo, todavía no
var _yendo := -1.0
var _descarga := 0
var _dibujo := ImmediateMesh.new()
var _tela := ImmediateMesh.new()


static func de(quien: Vida) -> MarcasObi:
	for n in quien.get_children():
		if n is MarcasObi and not n.is_queued_for_deletion() and n._yendo < 0.0:
			return n
	return null


## Al golpe le agrega lo que valen las marcas que ya tiene. Lo llama la vida que lo recibe, antes de defenderse.
static func sumar(quien: Vida, golpe: Golpe) -> void:
	if golpe.sin_marcas < 0.0:
		golpe.sin_marcas = golpe.dano
	var m := de(quien)
	golpe.dano = golpe.sin_marcas * (1.0 + SUMA * (m.cuantas if m else 0))


## El corte ya entró: deja la marca, o las descarga si cierra. Lo que se frena o rebota no marca.
static func pegar(arana: Node3D, zona: ZonaGolpeable, golpe: Golpe) -> void:
	if golpe.resultado != Golpe.Resultado.RECIBIDO or golpe.duro or zona.vida.actual <= 0.0:
		return
	var m := de(zona.vida)
	if m and m._apretando >= 0.0:
		return
	if golpe.cierra:
		if m:
			m._mover_a(zona, golpe.punto)
			m._apretar()
		return
	if not m:
		m = MarcasObi.new()
		m.vida = zona.vida
		m._arana = arana
		zona.vida.add_child(m)
	m._mover_a(zona, golpe.punto)
	m._marcar()


func _ready() -> void:
	add_to_group("marcas_obi")
	top_level = true
	for capa: Array in [[_dibujo, true], [_tela, false]]:
		var malla := MeshInstance3D.new()
		malla.mesh = capa[0]
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malla.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.no_depth_test = capa[1]
		m.render_priority = 20 if capa[1] else 2
		malla.material_override = m
		add_child(malla)


func _mover_a(zona: ZonaGolpeable, punto: Vector3) -> void:
	_zona = zona
	_punto = zona.to_local(punto)


func _marcar() -> void:
	if cuantas >= TOPE:
		return
	cuantas += 1
	_nacen.append(0.0)
	Sonidos.tocar(_arana, "tela_pega", -2.0, 0.9 + 0.12 * cuantas)


func _apretar() -> void:
	_apretando = 0.0
	_descarga = cuantas
	_nacen.append(0.0)
	Sonidos.tocar(_arana, "tela_tira", 3.0, 0.65)


## Se deshace sin descargar: al obi se le acabó el tiempo.
func irse() -> void:
	if _apretando < 0.0 and _yendo < 0.0:
		_yendo = 0.0


func _physics_process(delta: float) -> void:
	if _apretando >= 0.0 and _yendo < 0.0:
		_apretando += delta
		if _apretando >= APRIETA:
			_yendo = 0.0
			_descargar()


func _descargar() -> void:
	if not is_instance_valid(_arana) or not is_instance_valid(_zona) or vida.actual <= 0.0:
		return
	var golpe := Golpe.new(DESCARGA * _descarga, FUERZA, _arana)
	golpe.aprieta = true
	golpe.corta = true
	golpe.de_lejos = true  # no es la katana: no se la frena ni se la contesta
	golpe.zona = _zona
	golpe.punto = _zona.to_global(_punto)
	golpe.direccion = ((golpe.punto - _arana.global_position) * Vector3(1, 0, 1)).normalized()
	vida.recibir(golpe)
	Impacto.mostrar(_arana.get_parent(), golpe)
	Sonidos.tocar(_arana, "serpiente_campana", 0.0, 1.25)


func _process(delta: float) -> void:
	_t += delta
	for i in _nacen.size():
		_nacen[i] += delta
	if _yendo >= 0.0:
		_yendo += delta
	if _yendo > SE_VA or not is_instance_valid(_zona):
		queue_free()
		return
	if vida.actual <= 0.0:
		irse()
	global_transform = Transform3D(Basis.IDENTITY, _zona.to_global(_punto))
	_dibujo.clear_surfaces()
	_tela.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam:
		_dibujar_escamas(cam)
		if _apretando >= 0.0:
			_dibujar_vueltas()


# ---- las escamas

func _dibujar_escamas(cam: Camera3D) -> void:
	var a := cam.global_basis.x
	var b := cam.global_basis.y
	var centro := (cam.global_position - global_position).normalized() * ADELANTE
	var queda := 1.0 - clampf(_yendo / SE_VA, 0.0, 1.0) if _yendo >= 0.0 else 1.0
	var junta := 1.0
	if _apretando >= 0.0:  # se cierran con la tela, y al soltarse vuelan
		junta = lerpf(1.0, 0.55, clampf(_apretando / APRIETA, 0.0, 1.0)) if _yendo < 0.0 else lerpf(0.55, 3.2, 1.0 - queda * queda)
	_dibujo.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in LUGARES.size():
		var esta := i < cuantas or i == LUGARES.size() - 1 and _apretando >= 0.0
		var lugar := centro + (a * LUGARES[i].x + b * LUGARES[i].y * 0.866) * LADO * 1.06 * junta
		if not esta:  # el hueco que falta llenar
			if _apretando < 0.0:
				_escama(lugar, a, b, LADO * 0.80, Color(JADE_HONDO, 0.30 * queda))
			continue
		var nace: float = _nacen[mini(i, _nacen.size() - 1)]
		var grande := 1.0 + 1.4 * pow(1.0 - clampf(nace / 0.16, 0.0, 1.0), 2.0)
		var late := 0.5 + 0.5 * sin(_t * 7.0 - i * 0.7)
		var prende := clampf(1.0 - nace / 0.22, 0.0, 1.0) if _apretando < 0.0 else 1.0
		var color := COBRE.lerp(CLARO, maxf(prende, 0.25 * late * cuantas / TOPE))
		_escama(lugar, a, b, LADO * 1.20 * grande, Color(TINTA, queda))
		_escama(lugar, a, b, LADO * 0.98 * grande, Color(JADE, queda))
		_escama(lugar, a, b, LADO * 0.64 * grande, Color(color, queda))
	_dibujo.surface_end()


## Un triángulo con el centro ahí.
func _escama(centro: Vector3, a: Vector3, b: Vector3, lado: float, color: Color) -> void:
	for q: Vector2 in [Vector2(-0.5, -0.289), Vector2(0.0, 0.577), Vector2(0.5, -0.289)]:
		_dibujo.surface_set_color(color)
		_dibujo.surface_add_vertex(centro + (a * q.x + b * q.y) * lado)


# ---- la tela que aprieta

func _dibujar_vueltas() -> void:
	var s := clampf(_apretando / APRIETA, 0.0, 1.0)
	var radio := lerpf(RADIO.x, RADIO.y, s * s)
	var alfa := smoothstep(0.0, 0.15, s)
	if _yendo >= 0.0:  # reventó
		var q := _yendo / SE_VA
		radio = lerpf(RADIO.y, RADIO.x * 1.3, 1.0 - pow(1.0 - q, 3.0))
		alfa = 1.0 - q
	for n in VUELTAS:
		var ejes := Basis(Vector3.RIGHT.rotated(Vector3.UP, n * 2.1), 0.42) * Basis(Vector3.UP, s * 7.0 + n * 2.1)
		var alto := Vector3.UP * (n - 1) * 0.42 * lerpf(1.0, 0.5, s)
		_tela.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in LADOS:
			var u := ejes * Vector3(sin(TAU * i / LADOS), 0, cos(TAU * i / LADOS)) * radio + alto
			var v := ejes * Vector3(sin(TAU * (i + 1) / LADOS), 0, cos(TAU * (i + 1) / LADOS)) * radio + alto
			var w := ejes.y * ANCHO
			_faja(u, v, w * 1.22, w, TINTA, alfa)
			_faja(u, v, -w * 1.22, -w, TINTA, alfa)
			_faja(u, v, w, -w, JADE if i % 2 == 0 else JADE_HONDO.lerp(JADE, 0.7), alfa)
			for q: Vector3 in [u - w * 0.6, (u + v) * 0.5 + w * 0.6, v - w * 0.6]:  # la escama de cobre del dibujo
				_tela.surface_set_color(Color(COBRE, alfa))
				_tela.surface_add_vertex(q * 1.004)
		_tela.surface_end()


func _faja(u: Vector3, v: Vector3, arriba: Vector3, abajo: Vector3, color: Color, alfa: float) -> void:
	for q: Vector3 in [u + arriba, v + arriba, u + abajo, v + arriba, v + abajo, u + abajo]:
		_tela.surface_set_color(Color(color, alfa))
		_tela.surface_add_vertex(q)
