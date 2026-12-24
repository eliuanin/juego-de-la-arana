extends Node3D
## La presentación de la mantis: una neblina cubre casi toda la arena, y cerca de la araña, adentro, se le abren los ojos y la acecha.
## Después se va caminando hacia atrás, sin dejar de mirarla, y la espera en su lugar, lista para pelear.
## Acá están los tiempos y la neblina; la arranca Pelea con mantis.entrar(). Mientras tanto los cortes no le entran.

## Dónde aparece: a esta distancia de la araña, un poco al costado para que no la tape. Si se le acerca más
## que RETROCEDE, empieza a irse en ese momento.
const CERCA := 4.7
const AL_COSTADO := 1.7
const RETROCEDE := 3.3
## Los momentos, en segundos: ya la tapa la neblina, se abren los ojos, da el paso de acecho, entrecierra los ojos y se va.
const SE_VE := 0.45
const OJOS := 0.7
const ACECHA := 1.5
const ENTRECIERRA := 2.7
const SE_VA := 3.1
## Hacia atrás: a qué velocidad camina, y a qué parte del camino se empieza a abrir la neblina y termina de irse.
const CAMINA := 2.5
const ABRE := Vector2(0.45, 1.0)
## Cuánto avanza hacia la araña mientras acecha.
const PASO := 0.7
## Los bollos apretados alrededor de ella; los grandes que cubren el resto de la arena, a cuánto uno del otro; y
## la bruma pareja que se traga el fondo.
const BOLLOS := 56
const CADA := 6.0
const BRUMA := 0.055
const TONO := Color(0.19, 0.29, 0.33)
const FUERZA := 0.94
const BRILLO := Color("fff1c4")

const NEBLINA := preload("res://jefes/mantis/neblina.gdshader")

var jefe: Mantis
var t := 0.0
var _casa := Vector3.ZERO
var _desde := Vector3.ZERO
var _se_fue := -1.0         # cuándo empezó a irse
var _camino := 0.0          # qué parte lleva hecha, de 0 a 1
var _bollos: Array[MeshInstance3D] = []
var _lugares: Array[Vector3] = []
var _pintura := ShaderMaterial.new()
var _aire: WorldEnvironment
var _aire_antes: Environment
var _brillos: Array[MeshInstance3D] = []
var _hecho := {}


func empezar(de: Mantis, arana: Node3D) -> void:
	jefe = de
	top_level = true
	_casa = jefe.global_position
	var hacia := ((_casa - arana.global_position) * Vector3(1, 0, 1)).normalized()
	_desde = arana.global_position + hacia * CERCA + hacia.cross(Vector3.UP) * AL_COSTADO
	_desde.y = _casa.y
	global_transform = Transform3D(Basis.IDENTITY, _desde)
	jefe.global_position = _desde
	jefe.look_at(jefe.global_position * 2.0 - Vector3(arana.global_position.x, _desde.y, arana.global_position.z))
	jefe.modelo.agazapada = 1.0
	jefe.modelo.plantar()
	jefe.modelo.ojos_en_neblina(true)
	_crear_neblina()
	_crear_brillos()
	get_tree().set_group("camara_accion", "encuadre", 1.0)


## Un paso. Devuelve si todavía sigue la presentación.
func pasar(delta: float, arana: Vector3) -> bool:
	t += delta
	var abre := smoothstep(OJOS, OJOS + 0.5, t) * lerpf(1.0, 0.6, smoothstep(ENTRECIERRA, ENTRECIERRA + 0.15, t))
	jefe.modelo.abrir_ojos(abre)
	jefe.modelo.visible = t > SE_VE
	_una_vez("neblina", 0.05, "rafaga", 9.0, 0.7)
	_una_vez("ojos", OJOS, "chispazo", 6.0, 0.5)
	var antes := jefe.global_position
	if _se_fue < 0.0:
		get_tree().set_group("camara_accion", "encuadre", lerpf(1.0, 1.4, smoothstep(OJOS, SE_VA, t)))  # se cierra sobre los ojos
		jefe.global_position = _desde + ((arana - _desde) * Vector3(1, 0, 1)).normalized() * PASO * smoothstep(ACECHA, ACECHA + 0.9, t)
		if t >= SE_VA or t > OJOS and jefe.global_position.distance_to(arana) < RETROCEDE:
			_se_fue = t
			_desde = jefe.global_position
			jefe.modelo.agazapada = 0.35
			jefe.modelo.inclinada = -0.1
			get_tree().set_group("camara_accion", "encuadre", 0.6)
	else:
		var largo := maxf(_desde.distance_to(_casa), 0.1)
		var arranca := smoothstep(0.0, 0.5, t - _se_fue)
		_camino = minf(_camino + CAMINA * arranca * delta / largo, 1.0)
		jefe.global_position = _desde.lerp(_casa, _camino)
	jefe.velocity = (jefe.global_position - antes) / delta
	_mover_neblina()
	_mover_brillos(abre * (1.0 - smoothstep(ABRE.x, ABRE.y, _camino)))
	return _camino < 1.0


## La deja en guardia. La neblina se termina de ir sola.
func terminar() -> void:
	get_tree().set_group("camara_accion", "encuadre", 0.0)
	jefe.global_position = _casa
	jefe.modelo.show()
	jefe.modelo.agazapada = 0.0
	jefe.modelo.inclinada = 0.0
	jefe.modelo.ojos_en_neblina(false)
	for b in _brillos:
		b.hide()
	if _aire:
		_aire.environment = _aire_antes
	var se_va := create_tween()
	se_va.tween_method(func(f: float) -> void: _pintura.set_shader_parameter("fuerza", f), _pintura.get_shader_parameter("fuerza"), 0.0, 0.8)
	se_va.tween_callback(queue_free)


func _una_vez(que: String, cuando: float, sonido: String, db: float, tono: float) -> void:
	if t >= cuando and not _hecho.has(que):
		_hecho[que] = true
		Sonidos.tocar(jefe, sonido, db, tono)


## Bollos apretados alrededor de ella, y grandes por toda la arena.
func _crear_neblina() -> void:
	_pintura.shader = NEBLINA
	_pintura.set_shader_parameter("fuerza", 0.0)
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	for i in BOLLOS:
		var arriba := azar.randf()
		var a := TAU * i / 13.0 + azar.randf()
		var lejos := azar.randf_range(0.8, 6.4 - 2.8 * arriba)
		_poner_bollo(Vector3(cos(a) * lejos, 0.7 + 3.0 * arriba, sin(a) * lejos), azar.randf_range(3.2, 5.2), azar.randf())
	var zona := Terrario.INTERIOR
	var x := zona.position.x + CADA * 0.5
	while x < zona.end.x:
		var z := zona.position.z + CADA * 0.5
		while z < zona.end.z:
			var lugar := Vector3(x + azar.randf_range(-2, 2), azar.randf_range(1.5, 4.5), z + azar.randf_range(-2, 2))
			_poner_bollo(lugar - _desde, azar.randf_range(8.0, 11.0), azar.randf())
			z += CADA
		x += CADA
	var aires := jefe.get_parent().find_children("*", "WorldEnvironment", true, false)
	if aires.is_empty():
		return
	_aire = aires[0]
	_aire_antes = _aire.environment
	_aire.environment = _aire_antes.duplicate()
	_aire.environment.fog_enabled = true
	_aire.environment.fog_light_color = TONO
	_aire.environment.fog_sky_affect = 1.0
	_aire.environment.fog_density = 0.0


func _poner_bollo(lugar: Vector3, tamano: float, semilla: float) -> void:
	var b := MeshInstance3D.new()
	b.mesh = QuadMesh.new()
	b.material_override = _pintura
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	b.set_instance_shader_parameter("semilla", semilla)
	add_child(b)
	_lugares.append(lugar)
	b.scale = Vector3.ONE * tamano
	_bollos.append(b)


## Se junta girando; cuando ella se aleja, se abre despacio y se deshace.
func _mover_neblina() -> void:
	var junta := smoothstep(0.0, 0.8, t)
	var ida := smoothstep(ABRE.x, ABRE.y, _camino)
	_pintura.set_shader_parameter("fuerza", FUERZA * junta * (1.0 - ida))
	if _aire:
		_aire.environment.fog_density = BRUMA * junta * (1.0 - ida)
	var abierta := lerpf(1.3, 1.0, junta) + 0.2 * ida
	for i in _bollos.size():
		var l := _lugares[i].rotated(Vector3.UP, 0.06 * t + 0.3 * (1.0 - junta))
		_bollos[i].position = Vector3(l.x * abierta, l.y, l.z * abierta)


## El resplandor de cada ojo, que atraviesa la neblina.
func _crear_brillos() -> void:
	var degrade := GradientTexture2D.new()
	degrade.fill = GradientTexture2D.FILL_RADIAL
	degrade.fill_from = Vector2(0.5, 0.5)
	degrade.fill_to = Vector2(1.0, 0.5)
	degrade.gradient = Gradient.new()
	degrade.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	degrade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0)])
	for lado in 2:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = degrade
		m.albedo_color = BRILLO
		m.render_priority = 4
		m.disable_fog = true
		var b := MeshInstance3D.new()
		b.mesh = QuadMesh.new()
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		_brillos.append(b)


func _mover_brillos(cuanto: float) -> void:
	var late := 1.0 + 0.10 * sin(t * 5.0)
	for i in 2:
		_brillos[i].visible = cuanto > 0.02
		_brillos[i].global_position = jefe.modelo.lugar_ojo(i) + jefe.global_basis.z * 0.12
		_brillos[i].scale = Vector3(1.5 * late, 1.0 * late, 1.0) * maxf(cuanto, 0.02)
