extends Node3D
## El cambio de fase de la mantis. Empuja a la araña sin lastimarla y se le caen los brazos; queda vencida, la
## arena se oscurece y se hace silencio. Se le encienden los ojos en rojo, el violeta sube del piso hacia su
## espalda, y de golpe estallan las hoces: crece, empuja otra vez, y cruza las dos en el aire antes de seguir.
## Acá están los tiempos; lo arranca mantis.gd. Mientras dura no se le puede bajar vida.

## Los momentos, en segundos: el primer empujón, los ojos rojos, el violeta que sube, el estallido, el cruce y el final.
const EMPUJA := 0.05
const OJOS := 1.3
const JUNTA := 1.6
const ESTALLA := 3.0
const CRUZA := 3.95
const DURA := 4.8
## Los empujones, para afuera y para arriba, y hasta qué distancia llegan. No sacan vida.
const EMPUJON := Vector2(11.0, 5.5)
const EMPUJON_ESTALLA := Vector2(13.0, 7.0)
const ALCANCE := 9.0
const ALCANCE_ESTALLA := 14.0
## Si en el medio la araña vuelve y se le pega a menos de esto, la corre de nuevo.
const NO_ACERCARSE := 4.2
const OTRA_VEZ := 0.7
## Cuánta luz queda en la arena mientras junta fuerza.
const PENUMBRA := 0.22
const ROJO := Color(1.0, 0.16, 0.10)
const VIOLETA := Color("8a3ffc")

const ONDA := preload("res://jefes/mantis/onda_fantasma.gdshader")

var jefe: Mantis
var t := 0.0
var _hecho := {}
var _ultimo_empujon := 0.0
var _brillo: BrilloOjos
var _sube: CPUParticles3D
var _estalla: CPUParticles3D
var _luz := OmniLight3D.new()
var _sol: DirectionalLight3D
var _sol_antes := 0.0
var _aire: Environment
var _aire_antes := 0.0


func empezar(de: Mantis) -> void:
	jefe = de
	top_level = true
	global_transform = Transform3D(Basis.IDENTITY, jefe.global_position)
	_brillo = BrilloOjos.new(jefe.modelo, ROJO)
	add_child(_brillo)
	_brillo.mover(0.0, 0.0)
	_sube = _chispas(70, 1.1, 3.2)
	_sube.direction = Vector3.UP
	_sube.spread = 8.0
	_sube.initial_velocity_min = 2.5
	_sube.initial_velocity_max = 5.0
	_sube.radial_accel_min = -5.0
	_sube.radial_accel_max = -2.5
	_sube.tangential_accel_min = 3.0
	_sube.tangential_accel_max = 6.0
	_estalla = _chispas(90, 0.8, 0.5)
	_estalla.one_shot = true
	_estalla.explosiveness = 1.0
	_estalla.position.y = 2.2
	_estalla.spread = 180.0
	_estalla.initial_velocity_min = 7.0
	_estalla.initial_velocity_max = 16.0
	_estalla.damping_min = 12.0
	_estalla.damping_max = 18.0
	_luz.light_color = VIOLETA
	_luz.light_energy = 0.0
	_luz.omni_range = 16.0
	_luz.position = Vector3(0, 2.6, 0)
	add_child(_luz)
	var padre := jefe.get_parent()
	for sol: DirectionalLight3D in padre.find_children("*", "DirectionalLight3D", true, false):
		_sol = sol
		_sol_antes = sol.light_energy
	for mundo: WorldEnvironment in padre.find_children("*", "WorldEnvironment", true, false):
		_aire = mundo.environment
		_aire_antes = _aire.ambient_light_energy


## Un paso. Devuelve si todavía está cambiando.
func pasar(delta: float, arana: Arana) -> bool:
	t += delta
	var modelo := jefe.modelo
	# la luz se va mientras cae el silencio, y vuelve con el estallido
	_alumbrar(lerpf(1.0, PENUMBRA, smoothstep(0.2, 1.2, t)) if t < ESTALLA else lerpf(PENUMBRA, 1.0, smoothstep(ESTALLA, DURA, t)))
	var junta := smoothstep(JUNTA, ESTALLA, t)
	# la cámara se va cerrando sobre ella, y se abre de golpe con el estallido
	get_tree().set_group("camara_accion", "encuadre", 1.3 * smoothstep(OJOS - 0.4, ESTALLA, t) if t < ESTALLA else 0.0)
	if t < ESTALLA:
		_luz.light_energy = 2.2 * junta * (0.8 + 0.2 * sin(t * 40.0))
		modelo.temblor = junta
		get_tree().call_group("camara_accion", "sacudir", 0.05 * junta)
	else:
		_luz.light_energy = 6.0 * exp(-3.0 * (t - ESTALLA))
	_sube.emitting = t > JUNTA and t < ESTALLA - 0.25
	var ojos := smoothstep(OJOS, OJOS + 0.25, t)
	modelo.enrojecer(ojos)
	_brillo.mover(ojos * (1.0 - smoothstep(ESTALLA + 0.6, DURA, t)), t)
	if _toca("empuja", EMPUJA):
		modelo.soltar_brazos()
		modelo.agazapada = 1.0
		_barrer(ALCANCE)
		_empujar(arana, EMPUJON, ALCANCE)
		get_tree().call_group("camara_accion", "sacudir", 0.12)
		Sonidos.tocar(jefe, "desvio", 3.0, 0.6)
		Sonidos.tocar(jefe, "rafaga", 10.0, 1.1)
	if _toca("se vence", 0.3):
		create_tween().tween_property(modelo, "vencido", 0.9, 0.7).set_trans(Tween.TRANS_SINE)
	if _toca("ojos", OJOS):
		Sonidos.tocar(jefe, "chispazo", 8.0, 0.45)
	if _toca("junta", JUNTA):
		Sonidos.tocar(jefe, "carga", 9.0, 0.6)
		Sonidos.tocar(jefe, "rafaga", 8.0, 0.6)
	if _toca("se agacha", ESTALLA - 0.5):
		create_tween().tween_property(modelo, "vencido", 1.15, 0.45)
	if _toca("estalla", ESTALLA):
		_estallar(arana)
	if _toca("abre", CRUZA - 0.4):
		create_tween().tween_property(modelo, "hoces_abiertas", 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _toca("cruza", CRUZA):
		var corte := create_tween()
		corte.tween_property(modelo, "hoces_abiertas", -0.75, 0.12)
		corte.tween_interval(0.22)
		corte.tween_property(modelo, "hoces_abiertas", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
		modelo.inclinada = 0.55
		get_tree().call_group("camara_accion", "sacudir", 0.10)
		Sonidos.tocar(jefe, "corte_cargado", 3.0, 0.85)
	if t > EMPUJA and t < ESTALLA and t - _ultimo_empujon > OTRA_VEZ:
		_empujar(arana, EMPUJON * 0.8, NO_ACERCARSE)
	return t < DURA


func terminar() -> void:
	get_tree().set_group("camara_accion", "encuadre", 0.0)
	_alumbrar(1.0)
	_brillo.mover(0.0, t)
	jefe.modelo.temblor = 0.0
	jefe.modelo.vencido = 0.0
	jefe.modelo.agazapada = 0.0
	jefe.modelo.inclinada = 0.0
	create_tween().tween_callback(queue_free).set_delay(1.0)


## Si la escena se cierra en el medio, la luz de la arena queda como estaba.
func _exit_tree() -> void:
	_alumbrar(1.0)


func _estallar(arana: Arana) -> void:
	var modelo := jefe.modelo
	modelo.temblor = 0.0
	modelo.agazapada = 0.0
	modelo.inclinada = -0.9
	create_tween().tween_property(modelo, "vencido", -0.35, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(modelo, "vencido", 0.0, 0.5).set_delay(CRUZA - ESTALLA)
	modelo.sacar_hoces()
	jefe.agrandar_choques()
	_estalla.emitting = true
	_barrer(ALCANCE_ESTALLA)
	_empujar(arana, EMPUJON_ESTALLA, ALCANCE_ESTALLA * 0.7)
	get_tree().call_group("camara_accion", "sacudir", 0.22)
	Sonidos.tocar(jefe, "cargada", 7.0, 0.7)
	Sonidos.tocar(jefe, "tambor_doble", 4.0, 0.7)
	Sonidos.tocar(jefe, "rafaga", 12.0, 0.9)


## La corre para atrás por el aire. No es un golpe: no saca vida ni se puede desviar.
func _empujar(arana: Arana, fuerza: Vector2, alcance: float) -> void:
	if not arana or arana.vida.actual <= 0.0 or arana.agarrada:
		return
	var d := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
	if d.length() > alcance or absf(arana.global_position.y - jefe.global_position.y) > 5.0:
		return
	_ultimo_empujon = t
	var hacia := d.normalized() if d.length() > 0.05 else jefe.global_basis.z
	arana.agarrar()
	arana.lanzar(hacia * fuerza.x + Vector3.UP * fuerza.y, jefe)


func _toca(que: String, cuando: float) -> bool:
	if t < cuando or _hecho.has(que):
		return false
	_hecho[que] = true
	return true


func _alumbrar(cuanto: float) -> void:
	if is_instance_valid(_sol):
		_sol.light_energy = _sol_antes * cuanto
	if _aire:
		_aire.ambient_light_energy = _aire_antes * lerpf(cuanto, 1.0, 0.25)


## El anillo violeta que corre por el piso.
func _barrer(hasta: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = ONDA
	var aro := MeshInstance3D.new()
	aro.mesh = PlaneMesh.new()
	aro.material_override = m
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aro.scale = Vector3(hasta, 1, hasta)
	aro.position.y = 0.12
	add_child(aro)
	var corre := aro.create_tween()
	corre.tween_method(func(a: float) -> void: m.set_shader_parameter("abierta", a), 0.05, 1.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	corre.tween_callback(aro.queue_free)


## Astillas de luz violeta, alrededor de ella.
func _chispas(cuantas: int, viven: float, radio: float) -> CPUParticles3D:
	var astilla := BoxMesh.new()
	astilla.size = Vector3(0.05, 0.42, 0.05)
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color("c79bff")
	astilla.material = luz
	var achica := Curve.new()
	achica.add_point(Vector2(0, 0.2))
	achica.add_point(Vector2(0.2, 1))
	achica.add_point(Vector2(1, 0))
	var p := CPUParticles3D.new()
	p.mesh = astilla
	p.amount = cuantas
	p.lifetime = viven
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radio
	p.emission_ring_inner_radius = radio * 0.4
	p.emission_ring_height = 0.1
	p.gravity = Vector3.ZERO
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	p.scale_amount_curve = achica
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p
