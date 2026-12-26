class_name Gecko
extends CharacterBody3D
## Yamori, el Último Centinela: un gecko que sigue de guardia porque nadie le avisó que la guerra terminó. Camina igual por
## el piso, las paredes y el techo, siempre mirando a la que entró, con el farol colgando de la cola.
##
## Por ahora no ataca: la mide, trepa, le pasa por arriba y vuelve a bajar. Si le dan tres cortes seguidos salta a la pared.
## El origen está en la superficie que pisa; basis.y sale de ella y mira a +Z.

signal se_presento

const CAPA := 8
## A qué distancia da la vuelta, a qué velocidad, y cuánto tiempo.
const RONDA := 8.5
const VELOCIDAD := 4.6
const RONDA_DURA := Vector2(3.0, 5.0)
const GIRO := 3.4
## Quieto, gira recién cuando se le va más que DESDE, y frena en HASTA (radianes).
const DESDE := 0.5
const HASTA := 0.08
## Trepado camina más rápido. Cuánto se queda en la pared y en el techo.
const TREPADO := 6.5
const PARED_DURA := Vector2(2.0, 3.2)
const TECHO_DURA := Vector2(2.2, 3.4)
## De un salto a otra superficie: qué tan rápido, cuánto dura como poco, y cuánto se despega.
const SALTO := 20.0
const SALTO_MINIMO := 0.5
const SALTO_ALTO := 0.18
## Lo más cerca de las otras superficies que llega.
const BORDE := 4.6
## Estos cortes seguidos lo espantan a la pared.
const AGUANTA := 3
const CADENA_RATO := 1.4
## La presentación: chasquea tres veces desde la pared, y baja.
const CHASQUIDOS := [0.7, 1.15, 1.6]
const SALUDO := 2.5

## Si es falso, se queda en su lugar.
@export var se_mueve := true
@export var ataca := true

var fase := 1
var estado := "ronda"
var azar := RandomNumberGenerator.new()
## La superficie donde está: hacia dónde mira la pared, el piso o el techo.
var cara := Vector3.UP
var _t := 0.0
var _dura := 3.0
var _lado := 1.0
var _girando := false
var _cadena := 0
var _ultimo_corte := -INF
var _reloj := 0.0
var _sale: Transform3D      # el salto: de dónde, a dónde, y qué hace al llegar
var _llega: Transform3D
var _cara_nueva := Vector3.UP
var _luego := ""
var _chasquidos := 0

@onready var vida: Vida = $Vida
@onready var modelo: ModeloGecko = $Modelo


func _ready() -> void:
	vida.defensa = _defender
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(_caer)
	vida.suena = "golpe_carne"


## Está de guardia en la pared del fondo. La ve entrar, chasquea tres veces y baja.
func entrar(_otra_vez: bool) -> void:
	var zona := Terrario.INTERIOR
	_poner(_sobre(Vector3(0, zona.end.y * 0.5, zona.position.z), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
	_chasquidos = 0
	_pasar("entrada", SALUDO)


func _physics_process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	velocity = Vector3.ZERO
	_reloj += delta
	if vida.actual > 0.0 and arana:
		_t += delta
		modelo.mirar_a = arana.global_position + Vector3.UP * 0.9
		_comportarse(delta, arana.global_position)
	modelo.velocidad = velocity if estado != "salto" else Vector3.ZERO
	modelo.pasar(delta)


func _comportarse(delta: float, ella: Vector3) -> void:
	match estado:
		"entrada":
			if _chasquidos < CHASQUIDOS.size() and _t >= CHASQUIDOS[_chasquidos]:
				_chasquidos += 1
				Sonidos.tocar(self, "escorpion_chasquido", 9.0, 1.25)
			if _t >= _dura:
				se_presento.emit()
				_bajar(ella)
		"salto":
			_volar()
		"ronda":  # da la vuelta de costado, corrigiendo la distancia de a poco
			if not se_mueve:
				_mirarla(delta, ella)
				return
			var afuera := (global_position - ella) * Vector3(1, 0, 1)
			var lejos := afuera.length()
			afuera = afuera / lejos if lejos > 0.01 else Vector3.BACK
			var antes := global_position
			var rumbo := (afuera.cross(Vector3.UP) * _lado + afuera * clampf((RONDA - lejos) * 0.5, -1.0, 1.0)).normalized()
			_mirar_a(global_position + rumbo * 4.0 - afuera * 2.0, delta)
			_andar(global_basis.z * VELOCIDAD, delta)
			if antes.distance_to(global_position) < VELOCIDAD * delta * 0.5:
				_lado = -_lado
			if _t >= _dura:
				_trepar(ella)
		"pared":  # camina hacia su altura buena sin dejar de mirarla
			var va := _sobre(Vector3(ella.x, Terrario.INTERIOR.end.y * 0.62, ella.z), cara)
			_ir_a(va, TREPADO, delta, ella)
			if _t >= _dura:
				_al_techo(ella)
		"techo":  # la sigue desde arriba
			_ir_a(_sobre(ella, cara), TREPADO, delta, ella)
			if _t >= _dura:
				_bajar(ella)


# ---- moverse por cualquier superficie

## El punto más cercano donde entra parado en esa superficie.
func _sobre(p: Vector3, normal: Vector3) -> Vector3:
	var zona := Terrario.INTERIOR
	var q := p.clamp(zona.position + Vector3.ONE * BORDE, zona.end - Vector3.ONE * BORDE)
	for i in 3:
		if absf(normal[i]) > 0.5:
			q[i] = zona.position[i] if normal[i] > 0.0 else zona.end[i]
	return q


func _poner(p: Vector3, normal: Vector3, frente: Vector3) -> void:
	cara = normal
	global_transform = _parado(p, normal, frente)
	modelo.farol.plantar()


func _parado(p: Vector3, normal: Vector3, frente: Vector3) -> Transform3D:
	var z := frente.slide(normal)
	if z.length() < 0.05:
		z = (Vector3.UP if absf(normal.y) < 0.5 else Vector3.BACK).slide(normal)
	z = z.normalized()
	return Transform3D(Basis(normal.cross(z), normal, z), p)


func _andar(rumbo: Vector3, delta: float) -> void:
	var antes := global_position
	global_position = _sobre(antes + rumbo.slide(cara) * delta, cara)
	velocity = (global_position - antes) / delta


## Camina derecho hasta ahí, mirando para donde va; cerca de llegar la mira a ella. Devuelve si llegó.
func _ir_a(meta: Vector3, rapidez: float, delta: float, ella: Vector3) -> bool:
	var falta := (meta - global_position).slide(cara)
	var lejos := falta.length()
	if lejos < 1.2:
		_mirarla(delta, ella)
		return true
	_mirar_a(meta, delta)
	_andar(global_basis.z * rapidez * clampf(falta.normalized().dot(global_basis.z), 0.15, 1.0) * minf(lejos / 1.5, 1.0), delta)
	return false


func _mirar_a(punto: Vector3, delta: float, rapidez := GIRO) -> void:
	var d := to_local(punto)
	if Vector2(d.x, d.z).length() > 0.05:
		rotate(cara, clampf(atan2(d.x, d.z), -rapidez * delta, rapidez * delta))
		orthonormalize()


func _mirarla(delta: float, ella: Vector3) -> void:
	var d := to_local(ella)
	var falta := atan2(d.x, d.z)
	if Vector2(d.x, d.z).length() < 1.0:
		return
	if absf(falta) > DESDE:
		_girando = true
	elif absf(falta) < HASTA:
		_girando = false
	if _girando:
		_mirar_a(ella, delta)


## Salta hasta ese punto de otra superficie, y cae mirando para ese lado.
func _saltar_a(p: Vector3, normal: Vector3, frente: Vector3, luego: String) -> void:
	_sale = global_transform
	_cara_nueva = normal
	_llega = _parado(p, normal, frente)
	_luego = luego
	_pasar("salto", maxf(p.distance_to(global_position) / SALTO, SALTO_MINIMO))
	modelo.hacer("aire", 0.12)
	Sonidos.tocar(self, "salto", 4.0, 0.7)


func _volar() -> void:
	var s := clampf(_t / _dura, 0.0, 1.0)
	var largo := _sale.origin.distance_to(_llega.origin)
	var afuera := (_sale.basis.y + _llega.basis.y).normalized() if _sale.basis.y.dot(_llega.basis.y) > -0.9 else _sale.basis.z
	var va := _sale.origin.lerp(_llega.origin, s) + afuera * largo * SALTO_ALTO * 4.0 * s * (1.0 - s)
	global_position = va.clamp(Terrario.INTERIOR.position, Terrario.INTERIOR.end)
	global_basis = Basis(_sale.basis.get_rotation_quaternion().slerp(_llega.basis.get_rotation_quaternion(), smoothstep(0.1, 0.85, s)))
	if s >= 1.0:
		cara = _cara_nueva
		global_transform = _llega
		modelo.descansar(0.12)
		Sonidos.tocar(self, "sapo_seco" if cara == Vector3.UP else "tela_pega", -6.0, 1.3)
		_pasar(_luego, _cuanto(_luego))


func _cuanto(cual: String) -> float:
	var entre: Vector2 = {"ronda": RONDA_DURA, "pared": PARED_DURA, "techo": TECHO_DURA}[cual]
	return azar.randf_range(entre.x, entre.y)


## A la pared que tenga más cerca.
func _trepar(ella: Vector3) -> void:
	var mejor := Vector3.RIGHT
	var menos := INF
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var lejos := _sobre(global_position, n).distance_to(global_position)
		if lejos < menos:
			menos = lejos
			mejor = n
	_saltar_a(_sobre(global_position + Vector3.UP * 7.0, mejor), mejor, ella - global_position, "pared")


func _al_techo(ella: Vector3) -> void:
	_saltar_a(_sobre(global_position + cara * 7.0, Vector3.DOWN), Vector3.DOWN, ella - global_position, "techo")


## Cae parado cerca de ella, del lado del medio de la arena.
func _bajar(ella: Vector3) -> void:
	var afuera := (global_position - ella) * Vector3(1, 0, 1)
	if afuera.length() < 1.0:
		afuera = -ella * Vector3(1, 0, 1) if (ella * Vector3(1, 0, 1)).length() > 1.0 else Vector3.BACK
	var lugar := _sobre(ella + afuera.normalized() * RONDA, Vector3.UP)
	if Vector2(lugar.x - ella.x, lugar.z - ella.z).length() < RONDA * 0.7:
		lugar = _sobre(ella - afuera.normalized() * RONDA, Vector3.UP)
	_lado = 1.0 if azar.randf() < 0.5 else -1.0
	_saltar_a(lugar, Vector3.UP, ella - lugar, "ronda")


# ---- que le peguen

func _defender(_golpe: Golpe) -> Golpe.Resultado:
	return Golpe.Resultado.IGNORADO if estado == "entrada" else Golpe.Resultado.RECIBIDO


func _al_golpear(golpe: Golpe) -> void:
	Impacto.mostrar(get_parent(), golpe)
	if vida.actual <= 0.0:
		return
	_cadena = _cadena + 1 if _reloj - _ultimo_corte < CADENA_RATO else 1
	_ultimo_corte = _reloj
	if estado == "salto":
		return
	modelo.hacer("encaja", 0.04)
	create_tween().tween_callback(func() -> void:
		if modelo.haciendo() == "encaja":
			modelo.descansar(0.15)).set_delay(0.4)
	if _cadena >= AGUANTA and se_mueve and golpe.autor is Node3D:
		_cadena = 0
		var ella := (golpe.autor as Node3D).global_position
		if cara == Vector3.UP:
			_trepar.call_deferred(ella)
		else:
			_bajar.call_deferred(ella)


func _caer() -> void:
	modelo.mirar_a = Vector3.INF
	modelo.rapidez = 1.0
	modelo.farol.prendido = false
	if cara != Vector3.UP or estado == "salto":  # se despega y cae
		var p := _sobre(global_position, Vector3.UP)
		var va := create_tween().set_parallel()
		va.tween_property(self, "global_position", p, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		va.tween_property(self, "quaternion", _parado(p, Vector3.UP, global_basis.z + global_basis.y).basis.get_rotation_quaternion(), 0.5)
		cara = Vector3.UP
	modelo.hacer("cae", 0.15)
	Sonidos.tocar(self, "sapo_cae", 0.0, 1.2)


func _pasar(cual: String, dura: float) -> void:
	estado = cual
	_t = 0.0
	_dura = dura
