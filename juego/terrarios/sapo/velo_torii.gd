@tool
extends MeshInstance3D
## La puerta del templo del sapo: entre los postes del torii sube un velo de agua, y se pasa a través.

@export var medida := Vector2(15.0, 9.3)

const TARDA := 1.5

var _agua := ShaderMaterial.new()
var _quien: Node3D
var _hace := -1.0


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = medida
	mesh = q
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_agua.shader = preload("res://terrarios/sapo/velo_torii.gdshader")
	_agua.set_shader_parameter("medida", medida)
	material_override = _agua
	set_process(false)
	if not Engine.is_editor_hint():
		hide()


func abrir() -> void:
	show()
	_agua.set_shader_parameter("sube", 0.0)
	create_tween().tween_property(_agua, "shader_parameter/sube", 1.0, TARDA).set_trans(Tween.TRANS_SINE)
	Sonidos.tocar(self, "sapo_tambor", 2.0)
	for i in 3:
		create_tween().tween_callback(Sonidos.tocar.bind(self, "gota", 12.0, 0.7 + 0.15 * i)).set_delay(0.3 + 0.4 * i)


## La araña lo va a pasar: los anillos salen de donde lo toca.
func cruza(quien: Node3D) -> void:
	_quien = quien
	set_process(true)


func _process(delta: float) -> void:
	if _hace < 0.0:
		var p := to_local(_quien.global_position)
		if p.z > 1.5:  # con la cara ya llega
			return
		_agua.set_shader_parameter("cruce", Vector2(p.x, 1.4))
		Sonidos.tocar(self, "gota", 14.0, 0.6)
		_hace = 0.0
	_hace += delta
	_agua.set_shader_parameter("hace", _hace)
