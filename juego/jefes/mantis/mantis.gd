class_name Mantis
extends CharacterBody3D
## La mantis ninja. TODAVÍA NO ATACA: por ahora tiene su carácter, de asesina callada con honor. Se presenta desde
## la neblina (entrada_mantis.gd) y la espera en guardia; después la mide caminando en círculo, se queda quieta y de golpe aparece al lado; después vuelve a su distancia.
## No ruge ni se inmuta. A media vida pasa a la fase 2: se le caen los brazos, silencio, y le salen las hoces.
## Los ataques que falta programar están en jefes/mantis/JEFE_MANTIS.md. El origen está en el piso y mira a +Z.

const EntradaMantis := preload("res://jefes/mantis/entrada_mantis.gd")

## Terminó de presentarse: ver terrarios/pelea.gd.
signal se_presento

## Cuánto gira por segundo, en radianes; quieta, arranca si la araña se le corre más que DESDE y frena en HASTA.
const GIRO := 5.0
const DESDE := 0.4
const HASTA := 0.06
## Después de presentarse la espera quieta, en guardia: este tiempo, o hasta que se le acerque a esa distancia.
const ESPERA := 4.0
const ESPERA_CERCA := 8.0
## Al empezar de nuevo ya se la vio: solo inclina la cabeza.
const SALUDO := 0.9
## Medirla: a qué distancia da la vuelta, a qué velocidad y cuánto tiempo, entre dos valores.
const RONDA := 6.8
const RONDA_VELOCIDAD := 2.0
const RONDA_DURA := Vector2(2.6, 4.2)
## Quieta y agazapada antes de lanzarse: es el aviso.
const ACECHO := 0.7
## Lanzarse: a qué distancia de ella frena, cuánto se corre al costado (en radianes) y con qué rapidez va.
const AL_LADO := 3.3
const COSTADO := 0.75
const LANZADA := 30.0
## Cuánto se queda ahí mirándola, y con qué rapidez vuelve atrás.
const ENCIMA := 0.9
const VUELVE := 15.0
## En la fase 2 espera menos y camina más rápido.
const FASE2_APURO := 1.35
## Lo más cerca de las paredes que llega.
const BORDE := 4.0
## La fase 2: desde qué parte de la vida, el silencio entre que caen los brazos y salen las hoces, y cuánto dura todo.
const FASE2_DESDE := 0.5
const SILENCIO := 1.1
const CAMBIO := 2.0

## Si es falso, se queda en su lugar.
@export var se_mueve := true

var fase := 1
var estado := "ronda"
var azar := RandomNumberGenerator.new()
var _t := 0.0
var _dura := 1.5
var _lado := 1.0           # para qué lado da la vuelta
var _meta := Vector3.ZERO
var _cambiando := 0.0
var _girando := false
var _entrada: EntradaMantis

@onready var vida: Vida = $Vida
@onready var modelo: ModeloMantis = $Modelo


func _ready() -> void:
	vida.defensa = _defender
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(modelo.caer)


## La pelea arranca con la presentación.
func entrar(otra_vez: bool) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	if otra_vez or not arana:
		_pasar("saludo", SALUDO)
		modelo.reverencia(0.45, SALUDO * 0.85)
		return
	_pasar("entrada", 0.0)
	_entrada = EntradaMantis.new()
	add_child(_entrada)
	_entrada.empezar(self, arana)


func _physics_process(delta: float) -> void:
	_cambiando = maxf(_cambiando - delta, 0.0)
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	velocity = Vector3.ZERO
	if vida.actual <= 0.0 or not arana:
		return
	modelo.mirar_a = arana.global_position
	if _cambiando <= 0.0:
		_t += delta
		_comportarse(delta, arana.global_position)
	modelo.velocidad = velocity


func _comportarse(delta: float, ella: Vector3) -> void:
	var de_ella := (global_position - ella) * Vector3(1, 0, 1)
	var lejos := de_ella.length()
	var afuera := de_ella / lejos if lejos > 0.01 else Vector3.BACK
	if estado != "saludo":
		_mirarla(delta, ella)
	if not se_mueve and estado not in ["saludo", "entrada"]:
		return
	match estado:
		"entrada":
			if not _entrada.pasar(delta, ella):
				_entrada.terminar()
				_entrada = null
				se_presento.emit()
				_pasar("espera", ESPERA)
		"espera":
			if _t >= _dura or lejos < ESPERA_CERCA:
				_rondar()
		"saludo":
			if _t >= _dura:
				se_presento.emit()
				_rondar()
		"ronda":  # da la vuelta de costado, y corrige la distancia de a poco
			var paso := RONDA_VELOCIDAD * (FASE2_APURO if fase == 2 else 1.0)
			var antes := global_position
			_andar((afuera.cross(Vector3.UP) * _lado + afuera * clampf(RONDA - lejos, -1.0, 1.0)).limit_length() * paso, delta)
			if antes.distance_to(global_position) < paso * delta * 0.4:
				_lado = -_lado  # llegó a una pared
			if _t >= _dura and lejos < RONDA * 1.6:
				_pasar("acecho", ACECHO)
				modelo.agazapada = 1.0
		"acecho":
			if _t >= _dura:
				_meta = _al_lado(ella, afuera)
				_pasar("lanzada", 0.6)
				modelo.agazapada = 0.4
				modelo.inclinada = 1.0
				Sonidos.tocar(self, "dash", 2.0, 0.75)
		"lanzada":
			if _ir_a(_meta, LANZADA, delta) or _t >= _dura:
				_pasar("encima", ENCIMA)
				modelo.agazapada = 0.0
				modelo.inclinada = 0.0
		"encima":
			if _t >= _dura:
				_meta = _adentro(ella + afuera * RONDA)
				_pasar("vuelve", 0.8)
				modelo.inclinada = -0.6
				Sonidos.tocar(self, "dash", -4.0, 0.9)
		"vuelve":
			if _ir_a(_meta, VUELVE, delta) or _t >= _dura:
				modelo.inclinada = 0.0
				_rondar()


func _pasar(cual: String, dura: float) -> void:
	estado = cual
	_t = 0.0
	_dura = dura / (FASE2_APURO if fase == 2 and cual in ["ronda", "encima"] else 1.0)


func _rondar() -> void:
	_lado = 1.0 if azar.randf() < 0.5 else -1.0
	_pasar("ronda", azar.randf_range(RONDA_DURA.x, RONDA_DURA.y))


func _mirarla(delta: float, ella: Vector3) -> void:
	var d := to_local(ella)
	var falta := atan2(d.x, d.z)
	if absf(falta) > DESDE or velocity != Vector3.ZERO or estado == "ronda" and se_mueve:
		_girando = true
	elif absf(falta) < HASTA:
		_girando = false
	if _girando:
		rotate_y(clampf(falta, -GIRO * delta, GIRO * delta))


func _andar(rumbo: Vector3, delta: float) -> void:
	var antes := global_position
	global_position = _adentro(antes + rumbo * delta)
	velocity = (global_position - antes) / delta


## Devuelve si ya llegó. Frena al final para no clavarse de golpe.
func _ir_a(meta: Vector3, rapidez: float, delta: float) -> bool:
	var falta := (meta - global_position) * Vector3(1, 0, 1)
	var lejos := falta.length()
	if lejos < 0.05:
		return true
	_andar(falta / lejos * minf(minf(rapidez, 3.0 + lejos * 14.0), lejos / delta), delta)
	return false


## Dónde aparece: al costado de ella, del lado que sea. Contra una pared quedaría encima, y ahí va derecho.
func _al_lado(ella: Vector3, afuera: Vector3) -> Vector3:
	for giro: float in [COSTADO * _lado, -COSTADO * _lado]:
		var lugar := _adentro(ella + afuera.rotated(Vector3.UP, giro) * AL_LADO)
		if Vector2(lugar.x - ella.x, lugar.z - ella.z).length() > AL_LADO * 0.95:
			return lugar
	return _adentro(ella + afuera * AL_LADO)


func _adentro(lugar: Vector3) -> Vector3:
	var zona := Terrario.INTERIOR.grow(-BORDE)
	return Vector3(clampf(lugar.x, zona.position.x, zona.end.x), global_position.y, clampf(lugar.z, zona.position.z, zona.end.z))


## Mientras se presenta o se transforma no le entra nada.
func _defender(_golpe: Golpe) -> Golpe.Resultado:
	return Golpe.Resultado.IGNORADO if _cambiando > 0.0 or estado == "entrada" else Golpe.Resultado.RECIBIDO


func _al_golpear(golpe: Golpe) -> void:
	modelo.encajar(golpe.fuerza)
	if fase == 1 and vida.actual > 0.0 and vida.actual <= vida.maxima * FASE2_DESDE:
		_transformarse()


func _transformarse() -> void:
	fase = 2
	_cambiando = CAMBIO
	modelo.agazapada = 0.0
	modelo.inclinada = 0.0
	if estado == "saludo":
		se_presento.emit()
	_rondar()
	modelo.soltar_brazos()
	var t := create_tween()
	t.tween_interval(SILENCIO)
	t.tween_callback(_sacar_hoces)


func _sacar_hoces() -> void:
	if vida.actual <= 0.0:
		return
	Sonidos.tocar(self, "corte_cargado", 0.0, 0.7)
	modelo.sacar_hoces()
	_agrandar_choques()


## El cuerpo crece: los choques y las zonas, igual.
func _agrandar_choques() -> void:
	var formas := {}
	for nodo: CollisionShape3D in find_children("*", "CollisionShape3D", true, false):
		formas[nodo.shape] = true
		nodo.position *= ModeloMantis.TAMANO_FASE2
	for forma: CapsuleShape3D in formas:  # propias de esta escena: ver resource_local_to_scene
		forma.height *= ModeloMantis.TAMANO_FASE2
		forma.radius *= ModeloMantis.TAMANO_FASE2
	$Pecho.position *= ModeloMantis.TAMANO_FASE2
