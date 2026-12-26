class_name LenguaSapo
extends Node3D
## La lengua: sale derecho hacia un punto, y vuelve a la boca. Es solo el dibujo y el recorrido;
## a quién agarra lo decide sapo.gd mirando "punta" y "antes".
## El modelo sale de jefes/sapo/fuentes/lengua.py: un tallo que lengua.gdshader estira y curva, y una punta
## que vuela enroscada para arriba y al tocar se da vuelta y envuelve. Sale tensa, con un latigazo que la recorre; vuelve floja.

const SALE := 48.0
const VUELVE := 34.0
const MODELO := preload("res://jefes/sapo/lengua.glb")
const CARNE := preload("res://jefes/sapo/lengua.gdshader")
const BORDE := preload("res://jefes/sapo/lengua_tinta.gdshader")
## Lo que sobresale la punta enroscada desde donde termina el tallo: el lugar que agarra ("punta") le queda en el medio.
const MEDIA_PUNTA := 0.9

enum Paso { GUARDADA, SALIENDO, VOLVIENDO, PEGADA, COLGANDO }

var paso := Paso.GUARDADA
var punta := Vector3.ZERO
var antes := Vector3.ZERO      # dónde estaba la punta el cuadro anterior
var _hasta := Vector3.ZERO
var _tallo: MeshInstance3D
var _pala: MeshInstance3D
var _baba := CPUParticles3D.new()
var _piezas: Array[ShaderMaterial] = []   # las que se estiran: la carne y el borde del tallo
var _t := 0.0                  # cuánto hace que salió
var _suelta := 0.0             # 0 tensa, 1 floja
var _agarra := 0.0


func _ready() -> void:
	top_level = true
	var modelo := MODELO.instantiate()
	_tallo = _pieza(modelo.get_node("tallo"))
	_pala = _pieza(modelo.get_node("punta"))
	modelo.free()
	_piezas = [_tallo.material_override, _tallo.material_override.next_pass]
	_tallo.custom_aabb = AABB(Vector3(-4, -4, -2), Vector3(8, 8, 32))  # el largo real lo pone el shader
	_armar_baba()
	hide()


func _pieza(original: MeshInstance3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = original.mesh
	var carne := ShaderMaterial.new()
	carne.shader = CARNE
	carne.next_pass = ShaderMaterial.new()
	(carne.next_pass as ShaderMaterial).shader = BORDE
	m.material_override = carne
	add_child(m)
	return m


## Gotitas que se le caen de la punta.
func _armar_baba() -> void:
	var gota := SphereMesh.new()
	gota.radius = 0.5
	gota.height = 1.5
	gota.radial_segments = 8
	gota.rings = 4
	var m := ShaderMaterial.new()
	m.shader = preload("res://jefes/sapo/bola_agua.gdshader")
	m.set_shader_parameter("maciza", true)
	m.set_shader_parameter("agua", Color(0.93, 0.62, 0.58))
	m.set_shader_parameter("clara", Color(1.0, 0.90, 0.84))
	gota.material = m
	_baba.mesh = gota
	_baba.amount = 16
	_baba.lifetime = 0.45
	_baba.local_coords = false
	_baba.emitting = false
	_baba.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_baba.emission_sphere_radius = 0.7
	_baba.direction = Vector3.UP
	_baba.spread = 70.0
	_baba.initial_velocity_min = 1.0
	_baba.initial_velocity_max = 3.5
	_baba.gravity = Vector3(0, -14, 0)
	_baba.scale_amount_min = 0.09
	_baba.scale_amount_max = 0.22
	_baba.particle_flag_align_y = true
	_baba.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_baba)


func tirar(boca: Vector3, hasta: Vector3) -> void:
	punta = boca
	antes = boca
	_hasta = hasta
	paso = Paso.SALIENDO
	_t = 0.0
	_suelta = 0.0
	_agarra = 0.0
	_baba.emitting = true
	show()


func volver() -> void:
	if paso == Paso.SALIENDO:
		paso = Paso.VOLVIENDO


## Se quedó pegada al piso mojado, estirada desde la boca.
func pegar(donde: Vector3) -> void:
	paso = Paso.PEGADA
	punta = donde
	show()


## Floja, le cuelga de la boca: la punta está en "desde" y va cayendo hasta "hasta".
func colgar(desde: Vector3, hasta := Vector3.INF) -> void:
	paso = Paso.COLGANDO
	punta = desde
	_hasta = hasta if hasta.is_finite() else desde
	_baba.emitting = true
	show()


func despegar() -> void:
	if paso in [Paso.PEGADA, Paso.COLGANDO]:
		paso = Paso.VOLVIENDO


func guardar() -> void:
	paso = Paso.GUARDADA
	_baba.emitting = false
	hide()


func actualizar(delta: float, boca: Vector3) -> void:
	if paso == Paso.GUARDADA:
		return
	antes = punta
	if paso == Paso.SALIENDO:
		punta = punta.move_toward(_hasta, SALE * delta)
		if punta.is_equal_approx(_hasta):
			paso = Paso.VOLVIENDO
	elif paso == Paso.COLGANDO:
		punta = punta.lerp(_hasta, 1.0 - exp(-7.0 * delta))
	elif paso == Paso.VOLVIENDO:
		punta = punta.move_toward(boca, VUELVE * delta)
		if punta.distance_to(boca) < 0.3:
			guardar()
			return
	_dibujar(delta, boca)


func _dibujar(delta: float, boca: Vector3) -> void:
	_t += delta
	var cuelga := paso == Paso.COLGANDO
	var vuelve := paso == Paso.VOLVIENDO or cuelga
	_suelta = move_toward(_suelta, 1.0 if vuelve else (0.5 + 0.5 * sin(_t * 9.0)) * 0.5 if paso == Paso.PEGADA else 0.0, 5.0 * delta)  # pegada, tironea
	_agarra = move_toward(_agarra, 1.0 if vuelve and not cuelga else 0.0, 11.0 * delta)
	var tramo := punta - boca
	var eje := tramo.normalized() if tramo.length() > 0.06 else Vector3.FORWARD
	var largo := maxf(tramo.length() - MEDIA_PUNTA, 0.05)
	var costado := Vector3.UP.cross(eje).normalized() if absf(eje.y) < 0.95 else Vector3.RIGHT
	var base := Basis(costado, eje.cross(costado), eje)
	# tensa, apenas arqueada para arriba; floja, cuelga y se ondula
	var estirada := clampf(largo / 14.0, 0.0, 1.0)
	var curva := Vector2(0.35 * sin(_t * 9.0) * _suelta, 0.45 if cuelga else lerpf(0.55, -0.75, _suelta)) * estirada
	var onda := lerpf(0.45 * exp(-_t * 3.0), 0.32, _suelta) * estirada
	var fase := _t * (7.0 if cuelga else 26.0)
	for m in _piezas:
		m.set_shader_parameter("largo", largo)
		m.set_shader_parameter("fino", lerpf(1.0, 0.80, estirada))
		m.set_shader_parameter("curva", curva)
		m.set_shader_parameter("onda", onda)
		m.set_shader_parameter("fase", fase)
	_tallo.global_transform = Transform3D(base, boca)
	# la punta sigue la dirección con que termina el tallo: la pendiente de la curva de lengua.gdshaderinc en u = 1
	var cae := -PI * Vector2(curva.x, curva.y + onda * sin(11.0 - fase)) / (largo + 1.0)
	var mira := (base * Vector3(cae.x, cae.y, 1.0)).normalized()
	var ancho := base.y.cross(mira).normalized()
	_pala.global_transform = Transform3D(Basis(ancho, mira.cross(ancho), mira), boca + eje * largo)
	var chica := smoothstep(0.0, 2.0, tramo.length())  # al salir de la boca todavía está doblada
	_pala.scale = Vector3.ONE * lerpf(0.45, 1.0, chica)
	_pala.set_blend_shape_value(_pala.find_blend_shape_by_name("lanza"), 1.0 - _agarra)
	_pala.set_blend_shape_value(_pala.find_blend_shape_by_name("agarra"), _agarra)
	_baba.global_position = punta
