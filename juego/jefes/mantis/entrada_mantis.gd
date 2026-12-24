extends Node3D
## La presentación de la mantis: cerca de la araña se junta una neblina, adentro se le abren los ojos y la acecha.
## Después salta para atrás, deja la neblina girando, y cae agazapada en su lugar, lista para pelear.
## Acá están los tiempos y la neblina; la arranca Pelea con mantis.entrar(). Mientras tanto los cortes no le entran.

## Dónde aparece: a esta distancia de la araña, un poco al costado para que no la tape. Si se le acerca más
## que HUYE, salta en ese momento.
const CERCA := 4.7
const AL_COSTADO := 1.7
const HUYE := 3.3
## Los momentos, en segundos: ya la tapa la neblina, se abren los ojos, da el paso de acecho, entrecierra los ojos y salta.
const SE_VE := 0.45
const OJOS := 0.7
const ACECHA := 1.5
const ENTRECIERRA := 2.7
const SALTA := 3.1
## El salto: cuánto dura, qué tan alto llega, y cuánto se queda agazapada al caer.
const VUELO := 0.62
const ALTO := 3.0
const CAE := 0.55
## Cuánto avanza hacia la araña mientras acecha.
const PASO := 0.7
const BOLLOS := 40
const FUERZA := 0.72
const BRILLO := Color("fff1c4")

const NEBLINA := preload("res://jefes/mantis/neblina.gdshader")

var jefe: Mantis
var t := 0.0
var _casa := Vector3.ZERO
var _desde := Vector3.ZERO
var _salto := -1.0          # cuándo saltó
var _cayo := false
var _bollos: Array[MeshInstance3D] = []
var _lugares: Array[Vector3] = []
var _pintura := ShaderMaterial.new()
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
	var abre := smoothstep(OJOS, OJOS + 0.5, t) * lerpf(1.0, 0.45, smoothstep(ENTRECIERRA, ENTRECIERRA + 0.15, t))
	var sigue := 1.0 if _salto < 0.0 else 1.0 - smoothstep(_salto, _salto + 0.25, t)
	jefe.modelo.abrir_ojos(abre)
	jefe.modelo.visible = t > SE_VE
	if _salto < 0.0:
		get_tree().set_group("camara_accion", "encuadre", lerpf(1.0, 1.4, smoothstep(OJOS, SALTA, t)))  # se cierra sobre los ojos
	_mover_neblina()
	_mover_brillos(abre * sigue)
	_una_vez("neblina", 0.05, "rafaga", 9.0, 0.7)
	_una_vez("ojos", OJOS, "chispazo", 6.0, 0.5)
	if _salto < 0.0:
		var antes := jefe.global_position
		jefe.global_position = _desde + ((arana - _desde) * Vector3(1, 0, 1)).normalized() * PASO * smoothstep(ACECHA, ACECHA + 0.9, t)
		jefe.velocity = (jefe.global_position - antes) / delta
		if t >= SALTA or t > OJOS and jefe.global_position.distance_to(arana) < HUYE:
			_salto = t
			_desde = jefe.global_position
			jefe.modelo.en_aire = true
			jefe.modelo.ojos_en_neblina(false)
			jefe.modelo.agazapada = 0.0
			jefe.modelo.inclinada = -0.8
			get_tree().call_group("camara_accion", "sacudir", 0.05)
			Sonidos.tocar(jefe, "salto", 6.0, 0.75)
			Sonidos.tocar(jefe, "dash", 3.0, 0.7)
		return true
	var va := clampf((t - _salto) / VUELO, 0.0, 1.0)
	jefe.velocity = Vector3.ZERO
	jefe.global_position = _desde.lerp(_casa, va) + Vector3.UP * ALTO * 4.0 * va * (1.0 - va)
	if va >= 1.0 and not _cayo:
		_cayo = true
		jefe.global_position = _casa
		jefe.modelo.en_aire = false
		jefe.modelo.plantar()
		jefe.modelo.inclinada = 0.25
		jefe.modelo.agazapada = 1.0
		get_tree().set_group("camara_accion", "encuadre", 0.0)
		get_tree().call_group("camara_accion", "sacudir", 0.07)
		Sonidos.tocar(jefe, "aterriza", 6.0, 0.8)
	return t < _salto + VUELO + CAE


## La deja en guardia. La neblina se termina de ir sola.
func terminar() -> void:
	get_tree().set_group("camara_accion", "encuadre", 0.0)
	jefe.global_position = _casa
	jefe.modelo.show()
	jefe.modelo.en_aire = false
	jefe.modelo.agazapada = 0.0
	jefe.modelo.inclinada = 0.0
	for b in _brillos:
		b.hide()
	var se_va := create_tween()
	se_va.tween_method(func(f: float) -> void: _pintura.set_shader_parameter("fuerza", f), _pintura.get_shader_parameter("fuerza"), 0.0, 0.8)
	se_va.tween_callback(queue_free)


func _una_vez(que: String, cuando: float, sonido: String, db: float, tono: float) -> void:
	if t >= cuando and not _hecho.has(que):
		_hecho[que] = true
		Sonidos.tocar(jefe, sonido, db, tono)


## Bollos alrededor de ella: más bajos y tupidos en el piso, ralos arriba.
func _crear_neblina() -> void:
	_pintura.shader = NEBLINA
	_pintura.set_shader_parameter("fuerza", 0.0)
	var azar := RandomNumberGenerator.new()
	azar.seed = 11
	for i in BOLLOS:
		var b := MeshInstance3D.new()
		b.mesh = QuadMesh.new()
		b.material_override = _pintura
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
		b.set_instance_shader_parameter("semilla", azar.randf())
		add_child(b)
		var arriba := azar.randf()
		var a := TAU * i / 13.0 + azar.randf()
		var lejos := azar.randf_range(0.8, 6.2 - 3.2 * arriba)
		_lugares.append(Vector3(cos(a) * lejos, 0.7 + 2.6 * arriba, sin(a) * lejos))
		b.scale = Vector3.ONE * azar.randf_range(2.6, 4.4)
		_bollos.append(b)


## Se junta girando; cuando ella salta, el tirón la abre y se la lleva.
func _mover_neblina() -> void:
	var junta := smoothstep(0.0, 0.8, t)
	var ido := 0.0 if _salto < 0.0 else t - _salto
	_pintura.set_shader_parameter("fuerza", FUERZA * junta * (1.0 - smoothstep(0.1, 1.3, ido)))
	var tiro := (_casa - _desde).normalized() * 3.5 * (1.0 - exp(-2.5 * ido))
	var abierta := lerpf(1.7, 1.0, junta) + 0.9 * (1.0 - exp(-3.0 * ido))
	for i in _bollos.size():
		var l := _lugares[i].rotated(Vector3.UP, 0.13 * t + 0.5 * (1.0 - junta))
		_bollos[i].position = Vector3(l.x * abierta, l.y, l.z * abierta) + tiro * (0.4 + 0.6 * _lugares[i].y / 3.3)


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
