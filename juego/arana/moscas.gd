class_name MoscasArana
extends Node3D
## Las moscas envueltas en seda: lo que la cura. Trae tres por pelea. Comer una lleva su tiempo y mientras
## tanto no puede hacer nada más: ni pegar, ni defenderse, ni saltar, ni el dash, ni la telaraña; camina
## lento y torpe (eso está en arana.gd). Los números son para ajustar jugando.

const CUANTAS := 3
## Cuánta vida devuelve cada una (la araña tiene 100).
const CURA := 40.0
## Cuánto dura todo, y en qué momento cura. Si la golpean de lleno antes de ese momento no se cura, pero
## la mosca no se pierde; después de ese momento ya se curó.
const DURACION := 1.7
const TRAGA := 1.15
## Hasta cuándo busca la mosca en el lomo, cuándo la tiene en la boca y los mordiscos.
const SACA := 0.35
const BOCA := 0.62
const MORDISCOS := [0.68, 0.88, 1.08]
## Desde cuándo la mano vuelve a la katana.
const VUELVE := 1.25
## Un toque hecho un poco antes de tiempo igual cuenta.
const MEMORIA := 0.25
const AVISO := 0.3

## La mano izquierda, con los ejes del modelo: en el lomo y en la boca.
const MANO_LOMO := Vector3(0.72, 0.95, -0.30)
const MANO_AFUERA := Vector3(0.72, 1.05, 0.75)
const MANO_BOCA := Vector3(0.16, 0.74, 0.98)
## La katana baja a un costado, en la mano derecha.
const KATANA_MANO := Vector3(-0.42, 0.62, 0.72)
const KATANA_HOJA := Vector3(-0.75, -0.12, 0.60)
const KATANA_FILO := Vector3(-0.4, -0.8, -0.3)
const TAMANO := 0.21

const SONIDO_COMER := preload("res://arana/sonidos/comer.wav")
const SONIDO_CURAR := preload("res://arana/sonidos/curar.wav")

var quedan := CUANTAS
## Cuánto le queda al aviso de que se quiso comer y no se podía. Lo muestra moscas_pantalla.gd.
var falta := 0.0

var _t := INF
var _pedido := 0.0
var _mosca := Node3D.new()
var _comer := AudioStreamPlayer.new()
var _curar := AudioStreamPlayer.new()

@onready var arana: Arana = get_parent()


func _ready() -> void:
	_comer.stream = SONIDO_COMER
	_comer.volume_db = -7.0
	add_child(_comer)
	_curar.stream = SONIDO_CURAR
	_curar.volume_db = -9.0
	add_child(_curar)
	_armar_mosca()


func pedir() -> void:
	_pedido = MEMORIA


func comiendo() -> bool:
	return _t < DURACION


## La golpearon, o se quedó sin piso.
func cortar() -> void:
	_t = INF
	_pedido = 0.0
	_mosca.hide()
	arana.patas.suelta = 0.0


func actualizar(delta: float, puede: bool) -> void:
	_pedido -= delta
	falta -= delta
	if comiendo():
		if not puede:
			cortar()
			return
		_avanzar(delta)
	elif _pedido > 0.0 and puede:
		_pedido = 0.0
		if arana.vida.actual <= 0.0:
			return
		# en la casa se practica: se puede comer con la vida llena y no se gastan
		if not arana.practica and (quedan <= 0 or arana.vida.actual >= arana.vida.maxima):
			falta = AVISO
			return
		_t = 0.0
		arana.katana.cancelar()
		arana.desvio.bajar()
		_avanzar(0.0)


func _avanzar(delta: float) -> void:
	var antes := _t
	_t += delta
	for m: float in MORDISCOS:
		if antes < m and _t >= m:
			_comer.pitch_scale = randf_range(0.9, 1.15)
			_comer.play()
			arana.patas.cabecear(-0.10)
	if antes < TRAGA and _t >= TRAGA:
		_tragar()
	if not comiendo():
		cortar()
		return
	arana.katana.sostener(KATANA_MANO, KATANA_HOJA, KATANA_FILO, 12.0)
	# se agacha al buscarla, y al comerla levanta el frente: así también se ve de atrás
	var come := smoothstep(SACA, BOCA, _t) * (1.0 - smoothstep(VUELVE, DURACION, _t))
	arana.patas.perfilar(0.0, 0.08 + 0.32 * come, 0.08 - 0.06 * come)
	var patas := arana.patas
	patas.suelta = smoothstep(0.0, 0.16, _t) * (1.0 - smoothstep(VUELVE, DURACION - 0.1, _t))
	if _t < SACA:
		patas.mano_libre = MANO_AFUERA.lerp(MANO_LOMO, smoothstep(0.0, SACA * 0.8, _t))
	else:  # del lomo a la boca, pasando por afuera del cuerpo
		var s := smoothstep(SACA, BOCA, _t)
		patas.mano_libre = MANO_LOMO.lerp(MANO_AFUERA, s).lerp(MANO_AFUERA.lerp(MANO_BOCA, s), s)
	_mosca.visible = _t >= SACA * 0.8 and _t < TRAGA


## La mosca va en la punta de la mano, y se achica con cada mordisco.
func despues_de_mover(mano: Transform3D) -> void:
	if not _mosca.visible:
		return
	var mordidas := MORDISCOS.filter(func(m: float) -> bool: return _t >= m).size()
	var hacia_boca := smoothstep(SACA, BOCA, _t)
	_mosca.global_transform = mano * Transform3D(Basis(Vector3.UP, -0.5 * hacia_boca).scaled(Vector3.ONE * (1.0 - 0.2 * mordidas)),
			Vector3(-0.10, 0.0, -0.06) * hacia_boca)


func _tragar() -> void:
	if not arana.practica:
		quedan -= 1
	arana.vida.curar(CURA)
	_curar.play()
	_brillos()


## Chispitas verdes que suben alrededor del cuerpo.
func _brillos() -> void:
	var p := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.075
	m.height = 0.15
	m.radial_segments = 8
	m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("8df07a")
	m.material = mat
	p.mesh = m
	p.amount = 36
	p.one_shot = true
	p.explosiveness = 0.75
	p.lifetime = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.9
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.2
	var achicar := Curve.new()
	achicar.add_point(Vector2(0, 1))
	achicar.add_point(Vector2(1, 0))
	p.scale_amount_curve = achicar
	p.position = Vector3(0, 0.7, 0)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true


# ---- el modelo: un capullo de seda con las vueltas del hilo, y la cabeza y las alas de la mosca afuera

func _armar_mosca() -> void:
	var seda := Color("f4efe2")
	_bola(Vector3.ZERO, Vector3(0.78, 0.78, 1.25), seda, 2.2)
	for v: Array in [[-0.62, 0.35], [-0.22, -0.30], [0.20, 0.28], [0.60, -0.35]]:  # vueltas de hilo
		var radio: float = 0.78 * sqrt(1.0 - pow(v[0] / 1.25, 2.0))
		var aro := TorusMesh.new()
		aro.inner_radius = TAMANO * (radio - 0.03)
		aro.outer_radius = TAMANO * (radio + 0.09)
		aro.rings = 20
		aro.ring_segments = 6
		var m := _pieza(aro, Color("b9b2c4"), 0.0)
		m.rotation = Vector3(PI / 2 + v[1], 0, 0)
		m.position = Vector3(0, 0, TAMANO * v[0])
	_bola(Vector3(0, 0.05, 1.25), Vector3(0.50, 0.46, 0.42), Color("3a3346"), 2.0)
	for lado: float in [-1.0, 1.0]:
		_bola(Vector3(0.34 * lado, 0.20, 1.38), Vector3(0.27, 0.30, 0.27), Color("c8322c"), 1.4)
		var ala := _bola(Vector3(0.75 * lado, 0.55, -0.35), Vector3(0.34, 0.05, 0.85), Color("cfe3ee"), 1.4)
		ala.rotation = Vector3(0.35, -0.45 * lado, 0.5 * lado)
	_mosca.hide()
	add_child(_mosca)


func _bola(lugar: Vector3, medidas: Vector3, color: Color, tinta: float) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radius = TAMANO
	b.height = TAMANO * 2.0
	b.radial_segments = 20
	b.rings = 10
	var m := _pieza(b, color, tinta)
	m.position = lugar * TAMANO
	m.scale = medidas
	return m


func _pieza(malla: Mesh, color: Color, tinta: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = EstiloComic.pintura(null, color)
	if tinta > 0.0:
		EstiloComic.agregar_tinta(m, 0, tinta, 5.6)
	_mosca.add_child(m)
	return m
