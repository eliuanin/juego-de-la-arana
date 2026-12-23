class_name Katana
extends RefCounted
## Movimientos de la katana. Cada corte es una lista de posturas: [segundos, mango, hacia dónde apunta la hoja, filo].
## Ejes: +Z es adelante de la araña, +X su izquierda.

const GUARDIA := [Vector3(0.14, 0.66, 1.06), Vector3(0.499, 0.858, 0.12), Vector3(0.858, -0.499, 0.0)]
const CORTES := [
	[ # diagonal, de arriba a la derecha hacia abajo a la izquierda
		[0.13, Vector3(-0.22, 1.42, 0.85), Vector3(-0.75, 0.62, -0.25), Vector3(0.5, 0.4, 0.8)],
		[0.07, Vector3(0.10, 1.38, 1.15), Vector3(0.05, 0.72, 0.70), Vector3(0.85, -0.3, 0.3)],
		[0.08, Vector3(0.45, 0.95, 1.0), Vector3(0.97, 0.10, 0.22), Vector3(0.0, -0.8, -0.6)],
		[0.12, Vector3(0.45, 0.90, 0.95), Vector3(0.96, 0.02, 0.05), Vector3(0.0, -0.6, -0.8)],
	],
	[ # horizontal de vuelta
		[0.10, Vector3(0.45, 1.10, 0.92), Vector3(0.96, 0.25, -0.12), Vector3(0.0, 0.2, 0.9)],
		[0.07, Vector3(0.10, 1.36, 1.15), Vector3(0.0, 0.55, 0.83), Vector3(-1.0, 0.0, 0.0)],
		[0.08, Vector3(-0.25, 1.15, 0.95), Vector3(-0.96, 0.24, 0.12), Vector3(0.0, 0.0, -1.0)],
		[0.12, Vector3(-0.25, 1.15, 0.92), Vector3(-0.96, 0.22, -0.10), Vector3(0.0, 0.0, -1.0)],
	],
	[ # de arriba hacia abajo
		[0.20, Vector3(0.0, 1.60, 0.80), Vector3(0.0, 0.88, -0.47), Vector3(0.0, 0.5, 0.85)],
		[0.07, Vector3(0.05, 1.40, 1.15), Vector3(0.0, 0.75, 0.66), Vector3(0.0, -0.66, 0.75)],
		[0.07, Vector3(0.08, 0.62, 1.15), Vector3(0.0, -0.15, 0.98), Vector3(0.0, -0.98, -0.15)],
		[0.20, Vector3(0.08, 0.60, 1.12), Vector3(0.0, -0.14, 0.98), Vector3(0.0, -0.98, -0.14)],
	],
]
const VOLVER := 0.28

var corte := -1 ## -1: en guardia
var pedido := false ## se apretó atacar mientras cortaba
var postura := Transform3D(base(GUARDIA[1], GUARDIA[2]), GUARDIA[0])
var _paso := 0
var _t := 0.0
var _desde := postura


static func base(hoja: Vector3, filo: Vector3) -> Basis:
	var y := hoja.normalized()
	var x := (filo - y * filo.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


## Transform que lleva la katana de como está en el modelo a la postura actual.
func movimiento() -> Transform3D:
	return postura * Transform3D(base(GUARDIA[1], GUARDIA[2]), GUARDIA[0]).affine_inverse()


func atacar() -> bool:
	if corte < 0 or _paso >= CORTES[corte].size():
		_empezar((corte + 1) % CORTES.size())
		return true
	pedido = true
	return false


## Está en la parte del corte que lastima.
func cortando() -> bool:
	return corte >= 0 and (_paso == 1 or _paso == 2)


func ocupada() -> bool:
	return corte >= 0 and _paso < CORTES[corte].size()


func cancelar() -> void:
	if corte >= 0:
		_paso = CORTES[corte].size()
		_t = 0.0
		_desde = postura
		pedido = false


## Devuelve true en el momento en que arranca un corte encadenado.
func avanzar(delta: float, ritmo: float) -> bool:
	if corte < 0:
		return false
	_t += delta * ritmo
	var pasos: Array = CORTES[corte]
	while _paso < pasos.size() and _t >= pasos[_paso][0]:
		_t -= pasos[_paso][0]
		_desde = Transform3D(base(pasos[_paso][2], pasos[_paso][3]), pasos[_paso][1])
		_paso += 1
		if _paso == pasos.size() and pedido:
			postura = _desde
			var sobra := _t
			_empezar((corte + 1) % CORTES.size())
			_t = sobra
			return true
	var hasta := Transform3D(base(GUARDIA[1], GUARDIA[2]), GUARDIA[0])
	var u := 0.0
	if _paso < pasos.size():
		var k: Array = pasos[_paso]
		hasta = Transform3D(base(k[2], k[3]), k[1])
		u = _t / k[0]
		if _paso == 0:
			u = smoothstep(0.0, 1.0, u)
	else:
		u = smoothstep(0.0, 1.0, _t / VOLVER)
		if _t >= VOLVER:
			corte = -1
	postura = _desde.interpolate_with(hasta, clampf(u, 0.0, 1.0))
	return false


func _empezar(cual: int) -> void:
	corte = cual
	_paso = 0
	_t = 0.0
	_desde = postura
	pedido = false
