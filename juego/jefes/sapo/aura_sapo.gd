class_name AuraSapo
extends MeshInstance3D
## La fuerza que junta el sapo antes de pegar, igual que el ataque cargado de la araña (arana/aura_carga.gd): hilos que
## se meten en la mano levantada, agua que le arde encima, el sello del tambor girando en el piso y un brillo justo
## antes del golpe. Al pegar revienta (salpicadura.gd). Celeste en el tambor, el redoble y el manotazo; ámbar
## en las ondas redondas y el salto; rosa, en la boca, antes de la lengua. El color dice cómo se contesta, igual que el sonido.
## Es solo dibujo: le pregunta a sapo.gd cuánto le falta para pegar.

const TINTA := Color(0.106, 0.071, 0.094)
const AGUA := Color(0.16, 0.72, 0.76)
const AGUA_CLARA := Color(0.80, 1.0, 0.96)
const ORO := Color(1.0, 0.66, 0.16)
const ORO_CLARO := Color(1.0, 0.97, 0.84)
const ROSA := Color(0.95, 0.30, 0.42)
const ROSA_CLARO := Color(1.0, 0.86, 0.86)

## Dónde está el tambor, y el tamaño del sello del piso debajo de él y debajo del cuerpo (en el salto).
const TAMBOR := Vector3(0, 0.12, 5.9)
const SELLO_TAMBOR := 4.6
const SELLO_CUERPO := 7.4
## Desde qué parte de la carga se ve, y en qué parte brilla: ahí ya no vuelve a apuntar.
const EMPIEZA := 0.22
const BRILLA := 0.74
const BRILLO_DURA := 0.30
const BRILLA_BOCA := 0.35     # la lengua no carga nada en la mano: avisa antes
const HILOS := 26
const PUNTAS := 11

var sapo: Sapo
var _t := 0.0
var _junta := 0.0
var _brillo := INF       # cuánto hace que brilló
var _antes := 0.0
var _ambar := false
var _azar := PackedFloat32Array()
var _im := ImmediateMesh.new()
var _sellos: Array[MeshInstance3D] = []   # el celeste y el ámbar


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _im
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-120, -50, -120), Vector3(240, 100, 240))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.render_priority = 1
	material_override = m
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	for i in 140:
		_azar.append(azar.randf())
	for ambar: bool in [false, true]:
		var sello := AguaTambor.pieza("sello", ambar)
		sello.hide()
		add_child(sello)
		_sellos.append(sello)


func _process(delta: float) -> void:
	_t += delta
	_brillo += delta
	var carga := sapo.carga()
	if carga > 0.0:
		_ambar = sapo.ataque in ["grave", "doble", "salto"]
	var meta := clampf((carga - EMPIEZA) / (BRILLA - EMPIEZA), 0.0, 1.0)
	_junta = meta if meta > _junta else move_toward(_junta, meta, 7.0 * delta)
	var brilla := BRILLA_BOCA if sapo.ataque == "lengua" else BRILLA
	if _antes < brilla and carga >= brilla:
		_brillo = 0.0
	_antes = carga
	_dibujar_sello()
	_im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if not cam or (_junta <= 0.0 and _brillo >= BRILLO_DURA):
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for mano in sapo.manos():
		var donde: Vector3 = sapo.modelo.lugar_mano(mano)
		if _junta > 0.0:
			_dibujar_hilos(donde, cam.global_position)
			_dibujar_fuego(donde, cam)
		if _brillo < BRILLO_DURA:
			_dibujar_brillo(donde, cam)
	if sapo.ataque == "lengua":
		var boca: Vector3 = sapo.modelo.lugar_boca()
		if _junta > 0.0:
			_dibujar_hilos(boca, cam.global_position)
		if _brillo < BRILLO_DURA:
			_dibujar_brillo(boca, cam, 4.0)
	if sapo.ataque == "salto" and _junta > 0.0:
		_dibujar_hilos(sapo.global_position + Vector3.UP * 2.0, cam.global_position, 2.2)
	_triangulo(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Color(0, 0, 0, 0))  # una superficie vacía da error
	_im.surface_end()


## Ya pegó, y el agua salta en otro lado (el manotazo).
func soltar() -> void:
	_junta = 0.0
	_brillo = INF


## Con la fuerza justa del golpe, el agua salta alrededor del tambor.
func golpear(fuerza: float, ambar: bool) -> void:
	_junta = 0.0
	_brillo = INF
	Salpicadura.corona(sapo.get_parent(), sapo.to_global(TAMBOR), 3.9 * fuerza, 3.3 * fuerza, ambar)


## La caída del salto: revienta alrededor de todo el cuerpo.
func caer() -> void:
	_junta = 0.0
	Salpicadura.corona(sapo.get_parent(), sapo.global_position + Vector3.UP * 0.1, 6.0, 3.4, true)


func _dibujar_sello() -> void:
	for i in 2:
		_sellos[i].visible = _junta > 0.0 and i == int(_ambar)
	if _junta <= 0.0 or sapo.ataque in ["manotazo", "lengua"]:  # el sello es del tambor
		for sello in _sellos:
			sello.hide()
		return
	var salta := sapo.ataque == "salto"
	var tamano := (SELLO_CUERPO if salta else SELLO_TAMBOR) * lerpf(0.45, 1.0, smoothstep(0.0, 1.0, _junta))
	var lugar := sapo.global_position + Vector3.UP * TAMBOR.y if salta else sapo.to_global(TAMBOR)
	var sello := _sellos[int(_ambar)]
	sello.global_transform = Transform3D(Basis(Vector3.UP, _t * 2.2).scaled(Vector3(tamano, 1.0, tamano)), lugar)
	AguaTambor.aclarar(sello, 0.85 * smoothstep(0.0, 0.5, _junta))


## Una llama de tinta y agua alrededor de la mano, que tira para arriba.
func _dibujar_fuego(donde: Vector3, cam: Camera3D) -> void:
	var mira := (cam.global_position - donde).normalized()
	var x := Vector3.UP.cross(mira).normalized()
	var y := mira.cross(x)
	donde -= mira * 0.5  # detrás de la mano, para que se siga viendo
	var grande := 1.75 * (0.25 + 0.75 * _junta) * (1.0 + 0.08 * sin(_t * 19.0))
	for capa: Array in [[1.0, 0.12, TINTA], [1.0, 0.0, _color()], [0.62, 0.0, _claro()]]:
		var previo := Vector3.ZERO
		for i in PUNTAS * 2 + 1:
			var a := TAU * i / (PUNTAS * 2.0)
			var pico := 1.0 if i % 2 == 0 else 0.62
			var sube := maxf(sin(a), 0.0)
			var r: float = grande * capa[0] * (0.72 * pico + 0.10 * sin(_t * 21.0 + (i % (PUNTAS * 2)) * 2.1) + 0.55 * sube * sube * pico) + capa[1]
			var este := donde + x * cos(a) * r + y * sin(a) * r
			if i > 0:
				_triangulo(donde, previo, este, Color(capa[2], 0.95))
			previo = este


## Hilos de fuerza que vienen de todos lados y se meten en la mano.
func _dibujar_hilos(donde: Vector3, ojo: Vector3, agranda := 1.0) -> void:
	for i in HILOS:
		var fase := fposmod(_t * (1.4 + _junta) + _azar[i], 1.0)
		var giro := _azar[i + 30] * TAU + floorf(_t * 1.4 + _azar[i]) * 2.4
		var sube := lerpf(-0.5, 0.9, _azar[i + 60])
		var dir := Vector3(cos(giro) * cos(sube), sin(sube), sin(giro) * cos(sube))
		var lejos := lerpf(5.2, 0.6, fase) * agranda
		var largo := (0.8 + 1.1 * _azar[i + 90]) * minf(lejos * 0.6, 1.0)
		var color := TINTA if i % 4 == 0 else _color().lerp(_claro(), _azar[i + 50])
		var desde := donde + dir * lejos
		var costado := dir.cross(ojo - desde).normalized() * 0.085
		var alfa := sqrt(sin(fase * PI)) * (0.3 + 0.7 * _junta)
		_triangulo(desde - costado, desde + costado, desde + dir * largo, Color(color, alfa))


## El aviso: un brillo de cuatro puntas en la mano.
func _dibujar_brillo(donde: Vector3, cam: Camera3D, adelante := 1.4) -> void:
	var s := _brillo / BRILLO_DURA
	donde += (cam.global_position - donde).normalized() * adelante
	var tamano := 4.4 * sin(minf(s * 1.5, 1.0) * PI)
	var x := cam.global_basis.x.rotated(cam.global_basis.z, 0.4 + s * 0.9)
	var y := cam.global_basis.z.cross(x)
	for capa: Array in [[1.14, 0.15, TINTA], [1.0, 0.10, _color()], [0.72, 0.065, _claro()]]:
		for eje: Array in [[x, y, 1.0], [y, x, 0.62]]:
			var largo: Vector3 = eje[0] * tamano * capa[0] * eje[2]
			var fino: Vector3 = eje[1] * tamano * capa[1]
			_triangulo(donde - fino, donde + fino, donde + largo, capa[2])
			_triangulo(donde - fino, donde + fino, donde - largo, capa[2])


func _color() -> Color:
	return ROSA if sapo.ataque == "lengua" else ORO if _ambar else AGUA


func _claro() -> Color:
	return ROSA_CLARO if sapo.ataque == "lengua" else ORO_CLARO if _ambar else AGUA_CLARA


func _triangulo(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for v: Vector3 in [a, b, c]:
		_im.surface_set_color(color)
		_im.surface_add_vertex(v)
