class_name AuraSapo
extends Node3D
## La fuerza que junta el sapo antes de pegar: una bola de agua que crece alrededor de la mano levantada, gotas que se le meten
## girando, el charco que tiembla debajo del tambor y una luz del mismo color que le pega en el cuerpo. Justo antes del golpe la
## bola se enciende y late. Al pegar revienta (salpicadura.gd). Celeste en el tambor, el redoble y el manotazo; ámbar en las
## ondas redondas y el salto; rosa, en la boca, antes de la lengua. El color dice cómo se contesta, igual que el sonido.
## Es solo dibujo: le pregunta a sapo.gd cuánto le falta para pegar.

const BOLA := preload("res://jefes/sapo/bola_agua.gdshader")
## Por color: el agua, lo claro y la luz.
const COLORES := {
	"agua": [Color("0a86b4"), Color("4fdcea"), Color("4fe3ff")],
	"oro": [Color("e06a08"), Color("ffb52e"), Color("ffa02a")],
	"rosa": [Color("d02a58"), Color("ff7d94"), Color("ff5f7f")],
}
## Dónde está el tambor, y el tamaño del charco debajo de él y debajo del cuerpo (en el salto).
const TAMBOR := Vector3(0, 0.12, 5.9)
const CHARCO_TAMBOR := 4.4
const CHARCO_CUERPO := 7.4
## Desde qué parte de la carga se ve, y en qué parte se enciende: ahí ya no vuelve a apuntar.
const EMPIEZA := 0.22
const BRILLA := 0.74
const BRILLO_DURA := 0.30
const BRILLA_BOCA := 0.35     # la lengua no carga nada en la mano: avisa antes
## Lo más grande que se hace la bola, en la mano y en la boca, y cuánto crece al encenderse.
const RADIO := 1.75
const RADIO_BOCA := 1.6
const PULSO := 0.55
const GOTAS := 16
const LUZ := 0.6
const LUZ_BRILLO := 1.3

var sapo: Sapo
var _t := 0.0
var _junta := 0.0
var _brillo := INF       # cuánto hace que se encendió
var _antes := 0.0
var _ambar := false
var _azar := PackedFloat32Array()
var _bolas: Array[MeshInstance3D] = []
var _luces: Array[OmniLight3D] = []
var _gotas: Array[MultiMeshInstance3D] = []
var _charcos: Array[MeshInstance3D] = []   # el celeste y el ámbar


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	for i in GOTAS * 4:
		_azar.append(azar.randf())
	var malla := SphereMesh.new()
	malla.radial_segments = 32
	malla.rings = 16
	malla.radius = 1.0
	malla.height = 2.0
	var gota := SphereMesh.new()
	gota.radial_segments = 8
	gota.rings = 4
	gota.radius = 0.5
	gota.height = 1.0
	for i in 2:
		var bola := MeshInstance3D.new()
		bola.mesh = malla
		var m := ShaderMaterial.new()
		m.shader = BOLA
		bola.material_override = m
		bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bola)
		_bolas.append(bola)
		var luz := OmniLight3D.new()
		luz.omni_range = 16.0
		luz.omni_attenuation = 0.4
		luz.shadow_enabled = false
		luz.light_specular = 0.3
		add_child(luz)
		_luces.append(luz)
		var g := MultiMeshInstance3D.new()
		g.multimesh = MultiMesh.new()
		g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		g.multimesh.mesh = gota
		g.multimesh.instance_count = GOTAS
		var mg := ShaderMaterial.new()
		mg.shader = BOLA
		mg.set_shader_parameter("maciza", true)
		g.material_override = mg
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.custom_aabb = AABB(Vector3(-120, -50, -120), Vector3(240, 100, 240))
		add_child(g)
		_gotas.append(g)
	for ambar: bool in [false, true]:
		var charco := AguaTambor.pieza("charco", ambar)
		charco.top_level = true
		add_child(charco)
		_charcos.append(charco)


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
	_mover_charco()
	var lugares: Array[Vector3] = []
	for mano in sapo.manos():
		lugares.append(sapo.modelo.lugar_mano(mano))
	if sapo.ataque == "lengua":
		lugares.append(sapo.modelo.lugar_boca() + sapo.global_basis.z * 2.7)
	for i in 2:
		_mover_bola(i, lugares[i] if i < lugares.size() else Vector3.INF)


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


func _mover_charco() -> void:
	for i in 2:
		_charcos[i].visible = _junta > 0.0 and i == int(_ambar) and sapo.ataque not in ["manotazo", "lengua"]  # es del tambor
	if not _charcos[int(_ambar)].visible:
		return
	var salta := sapo.ataque == "salto"
	var tamano := (CHARCO_CUERPO if salta else CHARCO_TAMBOR) * lerpf(0.45, 1.0, smoothstep(0.0, 1.0, _junta))
	var lugar := sapo.global_position + Vector3.UP * TAMBOR.y if salta else sapo.to_global(TAMBOR)
	var charco := _charcos[int(_ambar)]
	charco.global_transform = Transform3D(Basis.from_scale(Vector3(tamano, 1.0, tamano)), lugar)
	AguaTambor.aclarar(charco, smoothstep(0.0, 0.5, _junta))


## La bola de una mano (o de la boca), con su luz y las gotas que se le meten. Sin lugar, se apaga.
func _mover_bola(i: int, donde: Vector3) -> void:
	var hay := donde != Vector3.INF and _junta > 0.0
	_bolas[i].visible = hay
	_gotas[i].visible = hay
	_luces[i].visible = hay
	if not hay:
		return
	var color: Array = COLORES["rosa" if sapo.ataque == "lengua" else "oro" if _ambar else "agua"]
	var late := sin(minf(_brillo / BRILLO_DURA, 1.0) * PI)   # el golpe de luz al encenderse
	var viva := 1.0 if _brillo < 5.0 else 0.0
	var radio := (RADIO_BOCA if sapo.ataque == "lengua" else RADIO) * smoothstep(-0.25, 1.0, _junta) * (1.0 + PULSO * late)
	_bolas[i].global_transform = Transform3D(Basis.from_scale(Vector3.ONE * radio), donde)
	_luces[i].global_position = donde + sapo.global_basis.z * 1.5
	_luces[i].light_color = color[2]
	_luces[i].light_energy = (LUZ * _junta + LUZ_BRILLO * late) * (0.35 if sapo.ataque == "lengua" else 1.0)  # la boca le queda pegada a la cara
	for m: ShaderMaterial in [_bolas[i].material_override, _gotas[i].material_override]:
		m.set_shader_parameter("agua", color[0])
		m.set_shader_parameter("clara", color[1])
		m.set_shader_parameter("prende", maxf(late, 0.10 * viva))
	for k in GOTAS:
		var fase := fposmod(_t * (1.3 + 0.9 * _junta) + _azar[k], 1.0)
		var giro := _azar[k + GOTAS] * TAU + fase * 3.4
		var sube := lerpf(-0.6, 1.0, _azar[k + GOTAS * 2])
		var lejos := lerpf(4.6, radio * 0.8, fase * fase)
		var dir := Vector3(cos(giro) * cos(sube), sin(sube), sin(giro) * cos(sube))
		var tam := (0.16 + 0.26 * _azar[k + GOTAS * 3]) * sin(fase * PI) * (0.4 + 0.6 * _junta)
		# estirada hacia donde va
		var base := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT)
		_gotas[i].multimesh.set_instance_transform(k, Transform3D(base * Basis.from_scale(Vector3(tam, tam, tam * (1.4 + 1.6 * fase)) + Vector3.ONE * 0.001), donde + dir * lejos))
