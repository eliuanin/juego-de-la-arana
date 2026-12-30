@tool
class_name FondoLuz
extends MeshInstance3D
## El fondo encendido de una salida (resplandor.gdshader). Cerrada está escondido, salvo que se vea desde afuera.
## Solo, sirve de puerta para lo que ya era un agujero, como la cueva del escorpión: se prende.

@export var medida := Vector2(8, 5)
@export var claro := Color("ffdb8c")
@export var oscuro := Color("1a0d0d")
@export var centro := Vector2(0.5, 0.62)
## Qué suena al prenderse. Vacío: nada.
@export var sonido := ""

var _pintura := ShaderMaterial.new()


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = medida
	mesh = q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pintura.shader = preload("res://terrarios/salidas/resplandor.gdshader")
	_pintura.set_shader_parameter("claro", claro)
	_pintura.set_shader_parameter("oscuro", oscuro)
	_pintura.set_shader_parameter("centro", centro)
	_pintura.set_shader_parameter("forma", Vector2(maxf(medida.x / medida.y, 1.0), maxf(medida.y / medida.x, 1.0)))
	material_override = _pintura
	if not Engine.is_editor_hint():
		hide()


func abrir() -> void:
	show()
	_pintura.set_shader_parameter("prende", 0.0)
	create_tween().tween_property(_pintura, "shader_parameter/prende", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_delay(0.3)
	if sonido:
		Sonidos.tocar(self, sonido, 4.0)
