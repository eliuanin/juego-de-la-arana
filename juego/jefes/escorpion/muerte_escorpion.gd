class_name MuerteEscorpion
extends Node3D
## Cómo muere el escorpión: terco. No se cae donde lo vencen: da la vuelta y se va arrastrando a su cueva, a los tirones
## y con la cola a la rastra, y no llega. El final depende de las crías:
##   si queda alguna viva, dejan de pelear, lo alcanzan, se le suben al lomo y él las tapa con lo que le queda de cola;
##   si no queda ninguna, estira la pinza tierna hacia donde cayó la última (o hacia la cueva) y ahí se le va la fuerza.

## Los momentos: se afloja, se arrastra (hasta tantos segundos y tantos metros), y desde que se frena, lo demás.
const AFLOJA := 1.1
const GIRA := 1.5
const ARRASTRA_MAX := 7.0
const METROS := 6.5
## Nunca llega: se queda a esto de la boca de la cueva.
const NO_LLEGA := 4.5
const CUEVA := Vector3(0, 0, -13.5)
## Cada tirón: cuánto dura y qué tan rápido va en lo mejor.
const TIRON := 0.95
const RAPIDEZ := 3.0
## Cuánto se le hunde el cuerpo mientras se arrastra, y al final con las crías encima.
const HUNDE := 0.55
const ECHADO := 0.95
const PINZAS := Vector2(0.10, 0.34)
## Sin crías: estira la pinza, le tiembla, y se le cae.
const ESTIRA := Vector2(0.3, 1.5)
const SUELTA := 2.9
const LISTA_SOLO := 5.2
## Con crías: cada cuánto sube una, cuánto tarda el salto, y cuándo las tapa.
const SUBE_DESDE := 0.5
const SUBE_CADA := 0.55
const SALTO := 0.5
const TAPA := 1.6
const LISTA_CRIAS := 3.9
## Corren detrás de él a esta velocidad, y se le ponen a los costados.
const CORREN := 6.5
## Dónde se le sube cada una: a lo largo del lomo, en unidades del modelo.
const LUGARES: Array[Vector3] = [Vector3(-0.32, 1.02, -0.15), Vector3(0.34, 1.02, -0.55), Vector3(0.0, 1.12, 0.35), Vector3(-0.30, 0.95, -1.0), Vector3(0.30, 0.95, -1.35)]
const SOBRA := 0.62

const LEJOS := 14.0
const ALTO := 3.2

var jefe: CharacterBody3D
var arana: Node3D
var lista := false
var t := 0.0
var _freno := -1.0            # cuándo se quedó sin fuerza
var _anduvo := 0.0
var _tiron := 0.0
var _crias: Array[Node3D] = []
var _subieron: Array[float] = []   # cuándo empezó a subir cada una; < 0, todavía no
var _salen: Array[Vector3] = []
var _hacia := Vector3.ZERO     # a dónde estira la pinza
var _hecho := {}
var _pinzas := PINZAS.x       # cuánto las levanta, para que apoyen en el piso y no se hundan con el cuerpo
var _polvo: CPUParticles3D


## ultima: dónde cayó la última cría que mataron, o INF.
func empezar(de: CharacterBody3D, crias: Array[Node3D], ultima: Vector3) -> void:
	jefe = de
	top_level = true
	arana = jefe.objetivo
	_hacia = ultima if ultima.is_finite() else _cueva()
	for c in crias:
		if is_instance_valid(c) and not c.muerta():
			c.rendirse()
			_crias.append(c)
			_subieron.append(-1.0)
			_salen.append(Vector3.ZERO)
	jefe.modelo.reproducir("reposo", 0.4)
	_polvo = _armar_polvo()


func mira() -> Vector3:
	return jefe.global_position + Vector3.UP * 1.5 + jefe.global_basis.z * 0.6


## De adelante y al costado: se lo ve venir hacia la cámara, con lo que deja atrás.
func frente() -> Vector3:
	var d := (_cueva() - jefe.global_position) * Vector3(1, 0, 1)
	return d.normalized().rotated(Vector3.UP, 0.5) if d.length() > 0.5 else jefe.global_basis.z


func _cueva() -> Vector3:
	var arena := get_tree().get_first_node_in_group("terrario") as Node3D
	return CUEVA + (arena.global_position if arena else Vector3.ZERO)


## Un paso. La llama el escorpión, en vez de pelear.
func pasar(delta: float) -> void:
	t += delta
	var m: Node3D = jefe.modelo
	var ritmo := 0.35
	var hunde := HUNDE * smoothstep(0.0, AFLOJA, t)
	m.cola_corta = move_toward(m.cola_corta, 0.0, delta * 3.0)
	if _freno < 0.0:
		m.cola_tendida = move_toward(m.cola_tendida, 1.0, delta / 1.2)
		if t > AFLOJA:
			ritmo = _arrastrarse(delta)
		m.gestos = _derrotado(smoothstep(0.0, AFLOJA, t))
	else:
		var s := t - _freno
		var se_echa := TAPA if _crias else SUELTA
		var echado := smoothstep(se_echa, se_echa + 1.4, s)
		hunde = lerpf(HUNDE, ECHADO, echado)
		_pinzas = lerpf(PINZAS.x, PINZAS.y, echado)
		if _crias:
			_abrazar(m, s, delta)
		else:
			_quedarse_solo(m, s)
		ritmo = 0.25 * (1.0 - smoothstep(1.5, 3.5, s))
	_llevar_crias(delta)
	jefe.position.y = lerpf(jefe.position.y, jefe._altura_del_suelo(), 1.0 - exp(-10.0 * delta))
	m.position.y = lerpf(m.position.y, -hunde * jefe.TAMANO, 1.0 - exp(-5.0 * delta))
	if jefe.colas:
		jefe.colas.caidas = move_toward(jefe.colas.caidas, 1.0, delta / 1.4)
	m.actualizar(delta, ritmo)
	jefe._mover_cola_solida()
	jefe._mover_colas(delta)
	lista = _freno >= 0.0 and t - _freno > (LISTA_CRIAS + SUBE_CADA * _crias.size() if _crias else LISTA_SOLO)


## Da la vuelta hacia la cueva y avanza a los tirones, cada vez más cortos.
func _arrastrarse(delta: float) -> float:
	var d := (_cueva() - jefe.global_position) * Vector3(1, 0, 1)
	var falta := angle_difference(jefe.rotation.y, atan2(d.x, d.z))
	jefe.rotation.y += clampf(falta, -GIRA * delta, GIRA * delta)
	var va := t - AFLOJA
	_tiron += delta / TIRON
	var fuerza := pow(maxf(sin(TAU * _tiron), 0.0), 0.7)
	var cansa := 1.0 - 0.6 * smoothstep(0.0, METROS, _anduvo)
	var paso := RAPIDEZ * fuerza * cansa * delta * (1.0 - smoothstep(0.5, 1.4, absf(falta)))
	var antes := jefe.global_position
	jefe.global_position = jefe._adentro(antes + jefe.global_basis.z * paso, jefe.rotation.y)
	_anduvo += antes.distance_to(jefe.global_position)
	_polvo.emitting = fuerza > 0.4 and paso > 0.0
	_polvo.global_position = jefe.global_position + Vector3.UP * 0.2 - jefe.global_basis.z * 1.5
	if fuerza > 0.5 and _una("tiron%d" % int(_tiron)):
		Sonidos.tocar(jefe, "escorpion_escarba", -4.0, 0.7)
	if va > ARRASTRA_MAX or _anduvo > METROS or d.length() < NO_LLEGA:
		_freno = t
		_polvo.emitting = false
		Sonidos.tocar(jefe, "escorpion_chasquido", 0.0, 0.6)
	return 0.35 + 0.9 * fuerza


## Las pinzas abiertas y flojas, la cabeza baja, y un tirón alternado de cada brazo.
func _derrotado(cuanto: float) -> Dictionary:
	var remo := sin(TAU * _tiron) * 0.22 if _freno < 0.0 else 0.0
	return {
		"brazo_L": Basis(Vector3.RIGHT, (_pinzas + remo) * cuanto),
		"brazo_R": Basis(Vector3.RIGHT, (_pinzas - remo) * cuanto),
		"cuerpo": Basis(Vector3.RIGHT, -0.10 * cuanto + 0.05 * remo),
	}


# ---- con las crías

func _abrazar(m: Node3D, s: float, delta: float) -> void:
	var tapa := smoothstep(TAPA + SUBE_CADA * (_crias.size() - 1), TAPA + 1.3 + SUBE_CADA * (_crias.size() - 1), s)
	if jefe.colas:
		jefe.colas.abriga = tapa
	if tapa > 0.0:
		m.cola_tendida = move_toward(m.cola_tendida, 0.0, delta / 1.3)
		m.cola_baja = tapa
		if _una("tapa"):
			Sonidos.tocar(jefe, "escorpion_cola", -8.0, 0.6)
	var g := _derrotado(1.0)
	g["cuerpo"] = Basis(Vector3.RIGHT, -0.10 - 0.06 * tapa)
	m.gestos = g


## Lo siguen por los costados; cuando se frena se le suben de a una y se quedan acomodándose en el lomo.
func _llevar_crias(delta: float) -> void:
	for i in _crias.size():
		var c := _crias[i]
		if not is_instance_valid(c):
			continue
		if _freno >= 0.0 and _subieron[i] < 0.0 and t - _freno > SUBE_DESDE + SUBE_CADA * i:
			_subieron[i] = t
			_salen[i] = c.global_position
			Sonidos.tocar(c, "cria", -2.0, 1.2)
		if _subieron[i] >= 0.0:
			var lomo: Transform3D = jefe.modelo.global_transform * Transform3D(Basis.IDENTITY, LUGARES[i % LUGARES.size()] * jefe.TAMANO)
			var s := clampf((t - _subieron[i]) / SALTO, 0.0, 1.0)
			c.global_position = _salen[i].lerp(lomo.origin, s) + Vector3.UP * sin(PI * s) * 1.8
			c.rotation.y = lerp_angle(c.rotation.y, jefe.rotation.y + (0.5 if i % 2 else -0.4), 1.0 - exp(-6.0 * delta))
			c.scale = c.scale.lerp(Vector3.ONE * SOBRA, 1.0 - exp(-5.0 * delta))
			c.andar(0.0 if s >= 1.0 else 1.0)
			continue
		var lado := 1.0 if i % 2 else -1.0
		var meta := jefe.global_transform * Vector3(lado * (3.2 + 0.5 * (i / 2)), 0, -0.5 - 1.3 * (i / 2))
		var d := (meta - c.global_position) * Vector3(1, 0, 1)
		c.andar(1.0 if d.length() > 0.2 else 0.0)
		if d.length() > 0.05:
			c.global_position += d.normalized() * minf(CORREN * delta, d.length())
			c.rotation.y = lerp_angle(c.rotation.y, atan2(d.x, d.z) if d.length() > 0.4 else jefe.rotation.y, 1.0 - exp(-9.0 * delta))
		c.global_position.y = lerpf(c.global_position.y, c._suelo(), 1.0 - exp(-12.0 * delta))


# ---- sin ninguna

func _quedarse_solo(m: Node3D, s: float) -> void:
	# la derecha es la tierna: la que le volvió a crecer. Se estira, tiembla, y se le cae de golpe con un rebote
	var cae := clampf((s - SUELTA) / 0.7, 0.0, 1.0)
	var estira := smoothstep(ESTIRA.x, ESTIRA.y, s) * exp(-5.0 * cae) * absf(cos(cae * 7.0)) * (1.0 - cae)
	if s < SUELTA:
		estira = smoothstep(ESTIRA.x, ESTIRA.y, s)
	var g := _derrotado(1.0)
	var tiembla := 0.035 * sin(s * 38.0) * estira
	var al_costado := clampf(jefe.to_local(_hacia).x * 0.12, -0.5, 0.5)
	g["brazo_R"] = Basis(Vector3.BACK, (0.25 - al_costado) * estira) * Basis(Vector3.RIGHT, _pinzas + 0.72 * estira + tiembla)
	g["antebrazo_R"] = Basis(Vector3.BACK, -0.75 * estira) * Basis(Vector3.RIGHT, 2.0 * tiembla)
	g["dedo_R"] = Basis(Vector3.BACK, -0.5 * estira)
	m.gestos = g
	if estira > 0.1 and _una("estira"):
		Sonidos.tocar(jefe, "escorpion_chasquido", -2.0, 0.75)
	if s > SUELTA and _una("suelta"):
		Sonidos.tocar(jefe, "escorpion_muerte", -3.0, 0.85)


func _una(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true


## La arena que levanta la panza.
func _armar_polvo() -> CPUParticles3D:
	var grano := SphereMesh.new()
	grano.radius = 0.16
	grano.height = 0.32
	grano.radial_segments = 6
	grano.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("d9a566")
	grano.material = m
	var achica := Curve.new()
	achica.add_point(Vector2(0, 1))
	achica.add_point(Vector2(1, 0))
	var p := CPUParticles3D.new()
	p.mesh = grano
	p.amount = 40
	p.lifetime = 0.7
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.8, 0.1, 1.4)
	p.direction = Vector3.UP
	p.spread = 50.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -6, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_curve = achica
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p
