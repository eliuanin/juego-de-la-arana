class_name OndaCalor
extends MeshInstance3D
## El aire caliente que larga la campana cuando la golpea: una cúpula color cobre que se abre de golpe y se borra.
## Es solo lo que se ve; pega combate_kiyohime.gd.

const ABRE := 0.20
const DURA := 0.55
const COLOR := Color(1.0, 0.55, 0.22)

var _t := 0.0
var _hasta := 1.0
var _pintura := ShaderMaterial.new()


static func largar(en: Node, donde: Vector3, hasta: float) -> void:
	var o := OndaCalor.new()
	o._hasta = hasta
	en.add_child(o)
	o.global_position = donde


func _ready() -> void:
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	mesh = esfera
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pintura.shader = preload("res://jefes/serpiente/onda_calor.gdshader")
	_pintura.set_shader_parameter("color", COLOR)
	material_override = _pintura
	_process(0.0)


func _process(delta: float) -> void:
	_t += delta
	var s := clampf(_t / ABRE, 0.0, 1.0)
	scale = Vector3.ONE * lerpf(2.0, _hasta, 1.0 - (1.0 - s) * (1.0 - s))
	_pintura.set_shader_parameter("fuerza", 1.0 - smoothstep(ABRE * 0.6, DURA, _t))
	if _t >= DURA:
		queue_free()
