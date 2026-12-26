class_name SaltoArana
extends Node
## El salto para arriba y el esquive (el dash): un salto rápido para cualquier lado, casi al ras del piso.
## Acá están los tiempos; quien mueve el cuerpo es arana.gd. Los números son para ajustar jugando.

signal salto
signal esquive

## Velocidad con la que despega y gravedad mientras dura el salto. Sube 2,4.
## Subiendo las dos cosas, el salto llega igual de alto pero es más rápido.
const IMPULSO := 13.2
const GRAVEDAD := 36.0
## Cuánto más rápido avanza en el aire que caminando.
const AVANCE := 1.25
## Un dash solo alcanza para salir de lo que brota del piso (la cola enterrada, las hoces de la mantis).
const DISTANCIA := 3.0
const DURACION := 0.22
const ALTURA := 0.24
## Al arrancar el esquive los golpes no la tocan, salvo los que no se pueden desviar.
const A_SALVO := 0.12
## Se pueden encadenar dos, casi pegados. Después hay que esperar.
const SEGUIDOS := 2
const ENTRE := 0.04
const ESPERA := 0.45
## Un toque hecho un poco antes de tiempo igual cuenta.
const MEMORIA := 0.15

## Si está, cada esquive gasta estamina y sin estamina no sale.
var estamina: EstaminaArana

var _t := INF
var _t_salto := INF       # desde el último salto para arriba
var _lado := Vector3.ZERO
var _espera := 0.0
var _cuantos := 0
var _pedido := 0.0
var _pedido_lado := Vector3.ZERO


## Con un lado, esquiva hacia ahí. Sin lado, salta para arriba.
func pedir(hacia := Vector3.ZERO) -> void:
	_pedido = MEMORIA
	_pedido_lado = Vector3(hacia.x, 0, hacia.z).normalized()


func esquivando() -> bool:
	return _t < DURACION


func a_salvo() -> bool:
	return _t < A_SALVO


## Hace cuánto que arrancó el último esquive, y el último salto. INF: no hubo, o lo cortaron.
func desde_dash() -> float:
	return _t


func desde_salto() -> float:
	return _t_salto


## Hay un salto para arriba pedido, no un esquive.
func quiere_saltar() -> bool:
	return _pedido > 0.0 and _pedido_lado == Vector3.ZERO


## Hay un esquive pedido.
func quiere_esquivar() -> bool:
	return _pedido > 0.0 and _pedido_lado != Vector3.ZERO


## Para qué lado va (o fue) el último esquive.
func lado() -> Vector3:
	return _lado


func olvidar() -> void:
	_pedido = 0.0


func cortar() -> void:
	_t = INF
	_t_salto = INF
	olvidar()


func actualizar(delta: float, puede: bool) -> void:
	var antes := esquivando()
	_t += delta
	_t_salto += delta
	if antes and not esquivando():
		_espera = ESPERA if _cuantos >= SEGUIDOS else ENTRE
	_espera -= delta
	if _t > DURACION + ESPERA:
		_cuantos = 0
	_pedido -= delta
	if _pedido <= 0.0 or not puede or esquivando():
		return
	if _pedido_lado == Vector3.ZERO:
		_pedido = 0.0
		_t_salto = 0.0
		salto.emit()
	elif _espera <= 0.0 and _cuantos < SEGUIDOS and (not estamina or estamina.gastar(EstaminaArana.DASH)):
		_pedido = 0.0
		_lado = _pedido_lado
		_t = 0.0
		_cuantos += 1
		esquive.emit()


## Sale rápido y frena al final. En total recorre DISTANCIA.
func velocidad() -> Vector3:
	var s := clampf(_t / DURACION, 0.0, 1.0)
	return _lado * 1.5 * (1.0 - s * s) * DISTANCIA / DURACION


func altura() -> float:
	var s := clampf(_t / DURACION, 0.0, 1.0)
	return ALTURA * 4.0 * s * (1.0 - s)
