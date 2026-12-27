class_name FuegoPiso
extends Node3D
## La mancha de fuego que deja el farol donde se estrella. Quema a la araña si la pisa, y se apaga sola.

const RADIO := 1.55
const DURA := 3.6
const SE_APAGA := 0.6
const DANO := 5.0
## Entre una quemadura y otra, y desde cuándo quema: recién caído ya pegó el farol.
const CADA := 1.0
const EMPIEZA := 0.45
const MAXIMO := 4
const LUZ := 0.75

static var _todos: Array[FuegoPiso] = []
static var _quemo := 0      # hasta qué cuadro de física no vuelve a quemar: vale para todas las manchas juntas

var _t := 0.0
var _cuantas := 34
var _alumbra := true
var _brilla := LUZ
var _llamas := CPUParticles3D.new()
var _luz := OmniLight3D.new()


## El reguero de la barrida son muchas manchas con menos llamas, y alumbran solo algunas. No cuentan para el máximo.
static func prender(en: Node, punto: Vector3, reguero := false, alumbra := true) -> FuegoPiso:
	var f := FuegoPiso.new()
	f._alumbra = alumbra
	if reguero:
		f._cuantas = 18
	en.add_child(f)
	f.global_position = Vector3(punto.x, Terrario.INTERIOR.position.y, punto.z)
	if reguero:
		return f
	_todos = _todos.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	_todos.append(f)
	if _todos.size() > MAXIMO:
		_todos[0]._t = maxf(_todos[0]._t, DURA - SE_APAGA)
		_todos.remove_at(0)
	return f


func _ready() -> void:
	add_to_group("fuego_piso")
	var lengua := CylinderMesh.new()
	lengua.top_radius = 0.0
	lengua.bottom_radius = 0.5
	lengua.height = 1.7
	lengua.radial_segments = 7
	lengua.rings = 2
	var fuego := StandardMaterial3D.new()
	fuego.vertex_color_use_as_albedo = true
	fuego.emission_enabled = true
	fuego.emission = Color(1.0, 0.36, 0.06)
	fuego.emission_energy_multiplier = 1.1
	lengua.material = fuego
	_llamas.mesh = lengua
	_llamas.amount = _cuantas
	_llamas.lifetime = 0.55
	_llamas.preprocess = 0.1
	_llamas.direction = Vector3.UP
	_llamas.spread = 14.0
	_llamas.initial_velocity_min = 1.2
	_llamas.initial_velocity_max = 2.8
	_llamas.gravity = Vector3(0, 2.0, 0)
	_llamas.scale_amount_min = 0.45
	_llamas.scale_amount_max = 1.0
	var encoge := Curve.new()
	encoge.add_point(Vector2(0, 0.25))
	encoge.add_point(Vector2(0.2, 1.0))
	encoge.add_point(Vector2(1, 0.0))
	_llamas.scale_amount_curve = encoge
	var tono := Gradient.new()
	tono.set_color(0, Color("ffd166"))
	tono.set_color(1, Color("c8321a"))
	_llamas.color_ramp = tono
	_llamas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_llamas.emission_sphere_radius = 0.95
	_llamas.position.y = 0.25
	_llamas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_llamas)
	_luz.light_color = Color("ff8a3a")
	_luz.omni_range = 5.5
	_luz.omni_attenuation = 0.0
	_luz.position.y = 1.2
	_luz.visible = _alumbra
	add_child(_luz)


## Se apaga ya, sin esperar su tiempo. Si recién prendía, no llega a verse.
func apagar() -> void:
	_t = DURA if _t < 0.15 else maxf(_t, DURA - SE_APAGA * 0.5)


func _physics_process(delta: float) -> void:
	_t += delta
	_luz.light_energy = _brilla * (1.0 + 0.16 * sin(_t * 17.0)) * clampf((DURA - _t) / SE_APAGA, 0.0, 1.0)
	_llamas.emitting = _t < DURA - SE_APAGA
	if _t >= DURA:
		queue_free()
		return
	if _t < EMPIEZA or _t > DURA - SE_APAGA * 0.5:
		return
	_quemar()


## A quién quema lo cambia combate/fuego_farol.gd, el de la araña.
func _quemar() -> void:
	if Engine.get_physics_frames() < _quemo:
		return
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not arana or arana.vida.actual <= 0.0 or arana.agarrada or arana.salto.esquivando():
		return
	var d := arana.global_position - global_position
	if d.y < 0.7 and Vector2(d.x, d.z).length() < RADIO:
		_quemo = Engine.get_physics_frames() + int(CADA * Engine.physics_ticks_per_second)
		var golpe := Golpe.new(DANO, 0.6, self)
		golpe.desviable = false
		golpe.de_lejos = true
		golpe.punto = arana.global_position + Vector3.UP * 0.5
		arana.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)
