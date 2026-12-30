class_name AuraJefe
extends Node3D
## El aura de la estatua del jefe que toca pelear ahora (Progreso.toca()): llamas de su color que le suben por atrás, el borde
## encendido y chispas. Lo pone portal_jefe.gd; desafio.gd la aviva cuando la estatua despierta.

const LLAMAS := preload("res://terrarios/aura.gdshader")
const BORDE := preload("res://terrarios/aura_borde.gdshader")
## Cuánto más ancho y más alto que la estatua es el plano de las llamas.
const ANCHO := 2.1
const ALTO := 1.55
## Que no atraviesen el techo de la sala.
const TECHO := 10.6
## Lo que queda de las llamas mientras la estatua se pone translúcida porque tapa a la araña.
const TAPANDO := 0.15

static var _ruido: NoiseTexture2D

var color := Color.WHITE
var figura: Node3D
## Cuánto arde: 1 es lo normal.
var fuerza := 1.0

var _llamas := ShaderMaterial.new()
var _malla: MeshInstance3D      # la más grande de la estatua: dice si está escondida
var _se_ve := 1.0


func _ready() -> void:
	var borde := ShaderMaterial.new()
	borde.shader = BORDE
	borde.set_shader_parameter("color", color)
	var caja := AABB()
	for m: MeshInstance3D in figura.find_children("*", "MeshInstance3D", true, false):
		var suya := global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		if not _malla or suya.get_volume() > (global_transform.affine_inverse() * _malla.global_transform * _malla.get_aabb()).get_volume():
			_malla = m
		caja = caja.merge(suya) if caja.has_volume() else suya
		m.material_overlay = borde
	if not _malla:  # un jefe que todavía no tiene estatua
		caja = AABB(figura.position + Vector3(-2, 0, -2), Vector3(4, 5, 4))
	_poner_llamas(caja)
	_poner_chispas(caja)


## Al cambiar de escena el borde se borra antes que la estatua, y Godot se queja.
func _exit_tree() -> void:
	for m: MeshInstance3D in figura.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = null


func _process(delta: float) -> void:
	var tapa := _malla and _malla.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_se_ve = lerpf(_se_ve, TAPANDO if tapa else 1.0, 1.0 - exp(-10.0 * delta))
	_llamas.set_shader_parameter("fuerza", fuerza * _se_ve)


func _poner_llamas(caja: AABB) -> void:
	if not _ruido:
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.022
		n.fractal_octaves = 2
		_ruido = NoiseTexture2D.new()
		_ruido.seamless = true
		_ruido.width = 256
		_ruido.height = 256
		_ruido.noise = n
	var tamano := Vector2(maxf(caja.size.x, caja.size.z) * ANCHO, minf(caja.end.y * ALTO, TECHO))
	_llamas.shader = LLAMAS
	_llamas.set_shader_parameter("color", color)
	_llamas.set_shader_parameter("ruido", _ruido)
	_llamas.set_shader_parameter("tamano", tamano)
	_llamas.set_shader_parameter("atras", minf(maxf(caja.size.x, caja.size.z) * 0.4, 2.4))
	var plano := QuadMesh.new()
	plano.center_offset = Vector3(0, 0.5, 0)
	plano.subdivide_width = 11  # se curva: ver el shader
	plano.material = _llamas
	var llamas := MeshInstance3D.new()
	llamas.mesh = plano
	llamas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	llamas.position = Vector3(caja.get_center().x, 0.02, caja.get_center().z)
	# el plano se arma en el dibujo: sin esto desaparecería con la estatua en el borde de la pantalla
	llamas.custom_aabb = AABB(Vector3(-tamano.x, 0, -tamano.x), Vector3(tamano.x * 2.0, tamano.y, tamano.x * 2.0))
	add_child(llamas)


func _poner_chispas(caja: AABB) -> void:
	var p := CPUParticles3D.new()
	var chispa := QuadMesh.new()
	chispa.size = Vector2(0.09, 0.24)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_color = color.lerp(Color.WHITE, 0.45)
	chispa.material = m
	p.mesh = chispa
	p.local_coords = true  # la cueva la ubica después de armarla: si no, quedan en el centro de la sala
	p.amount = 34
	p.lifetime = 2.2
	p.preprocess = 2.2
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 1.2, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.2
	var achica := Curve.new()
	achica.add_point(Vector2(0, 0))
	achica.add_point(Vector2(0.15, 1))
	achica.add_point(Vector2(1, 0))
	p.scale_amount_curve = achica
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(caja.size.x * 0.55, caja.end.y * 0.25, caja.size.z * 0.5)
	p.position = Vector3(caja.get_center().x, caja.end.y * 0.35, caja.get_center().z)
	add_child(p)
