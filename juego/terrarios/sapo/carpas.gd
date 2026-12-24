class_name Carpas
extends Node3D
## Las carpas del estanque: dan vueltas al ras del agua, coleando. Son pintura: no chocan con nada.

const FORMA := preload("res://terrarios/sapo/carpa.gdshader")
## x y z del centro de la vuelta, medio ancho y medio fondo.
const VUELTAS: Array[Vector4] = [Vector4(24.0, 2.4, 3.6, 2.4), Vector4(23.4, 2.0, 2.2, 3.2), Vector4(24.6, 1.8, 4.2, 3.0), Vector4(25.0, 3.0, 2.0, 1.6)]
const COLORES: Array[Color] = [Color("e2572f"), Color("ece2cc"), Color("e79a34"), Color("d9432f")]
const LARGO := 1.5

var _carpas: Array[MeshInstance3D] = []
var _tiempo := 0.0


func _ready() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2(0.75, LARGO)
	plano.subdivide_depth = 6
	for i in VUELTAS.size():
		var m := ShaderMaterial.new()
		m.shader = FORMA
		m.set_shader_parameter("color", COLORES[i])
		m.set_shader_parameter("mancha", COLORES[(i + 1) % 2])
		m.set_shader_parameter("fase", i * 1.7)
		var c := MeshInstance3D.new()
		c.mesh = plano
		c.material_override = m
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.scale = Vector3.ONE * (1.0 + 0.14 * (i % 3))
		add_child(c)
		_carpas.append(c)
	_process(0.0)


func _process(delta: float) -> void:
	_tiempo += delta
	for i in _carpas.size():
		var v := VUELTAS[i]
		var a := _tiempo * (0.30 + 0.05 * i) * (1.0 if i % 2 else -1.0) + i * 1.9
		var aca := Vector3(v.x + cos(a) * v.z, 0.02 + 0.004 * i, v.y + sin(a) * v.w)
		var ira := Vector3(-sin(a) * v.z, 0.0, cos(a) * v.w) * (1.0 if i % 2 else -1.0)
		_carpas[i].position = aca
		_carpas[i].rotation.y = atan2(ira.x, ira.z)
