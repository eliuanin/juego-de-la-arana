class_name LluviaSapo
extends Node3D
## La lluvia de la segunda fase del sapo: croa, toca el tambor y se larga a llover. Mientras llueve la araña
## está mojada (Arana.mojada): anda más lenta y no puede tirar telarañas. Para cuando el sapo cae.
## Se ve liviano, para la web: unas gotas alrededor de la araña y el aire apenas gris.

const GOTAS := 700
const ANCHO := 15.0
const ALTO := 14.0
const CAE := 28.0
## El aire de la lluvia, encima de todo.
const VELO := Color(0.40, 0.50, 0.62, 0.18)
const ENTRA := 1.2

## La del final cubre el jardín entero, cae más despacio y apenas agrisa.
const MANSA_ANCHO := Vector2(38.0, 26.0)
const MANSA_CAE := 0.7
const MANSA_VELO := 0.35

var activa := false
## La del final: no la llama el sapo ni moja a la araña. Cae sobre este.
var _sobre: Node3D
var _gotas := CPUParticles3D.new()
var _velo := ColorRect.new()
var _capa := CanvasLayer.new()
var _fuerza := 0.0


func _ready() -> void:
	top_level = true
	var raya := QuadMesh.new()
	raya.size = Vector2(0.07, 1.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.86, 0.94, 1.0, 0.75)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	raya.material = m
	_gotas.mesh = raya
	_gotas.amount = GOTAS
	_gotas.lifetime = ALTO / CAE + 0.15
	_gotas.local_coords = false
	_gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_gotas.emission_box_extents = Vector3(ANCHO, 0.5, ANCHO)
	_gotas.direction = Vector3.DOWN
	_gotas.spread = 3.0
	_gotas.gravity = Vector3.ZERO
	_gotas.initial_velocity_min = CAE * 0.9
	_gotas.initial_velocity_max = CAE * 1.1
	_gotas.emitting = false
	_gotas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_gotas)
	_velo.color = Color(VELO, 0.0)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa.layer = 1
	_capa.add_child(_velo)
	add_child(_capa)


func empezar() -> void:
	activa = true
	_gotas.emitting = true
	_mojar(true)


## Llueve sola, mansa, sobre todo el jardín: el sapo ya es de piedra.
func empezar_mansa(sobre: Node3D) -> void:
	_sobre = sobre
	_gotas.emission_box_extents = Vector3(MANSA_ANCHO.x, 0.5, MANSA_ANCHO.y)
	_gotas.speed_scale = MANSA_CAE
	_gotas.emitting = true


func parar() -> void:
	activa = false
	_gotas.emitting = false
	_mojar(false)


func _mojar(si: bool) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if arana:
		arana.mojada = si


func _process(delta: float) -> void:
	_fuerza = move_toward(_fuerza, MANSA_VELO if _sobre else (1.0 if activa else 0.0), delta / ENTRA)
	_velo.color = Color(VELO, VELO.a * _fuerza)
	if _sobre:  # en el medio del terrario
		global_position = Vector3(0, _sobre.global_position.y + ALTO, 0)
		return
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	if arana:
		global_position = arana.global_position + Vector3.UP * ALTO
	if activa:
		_mojar(true)  # por si la araña volvió de la panza o la pusieron de nuevo


func _exit_tree() -> void:
	if activa:
		_mojar(false)
