class_name Postura
extends RefCounted
## La postura de un jefe, invisible. Un desvío no lo frena: le gasta un poco, y cuando se le termina queda
## descubierto. Cuántos aguanta sale de su vida máxima (Vida.postura()): los grandotes, más.

## Si pasa este tiempo sin que le desvíen nada recupera uno, y después otro.
const VUELVE := 8.0

var gastada := 0.0         # cuántos golpes le desviaron desde que la tenía entera
var _t := 0.0              # desde el último desvío, o desde que recuperó uno
var _vida: Vida


func _init(vida: Vida) -> void:
	_vida = vida


## Le desviaron un golpe; uno chico de un combo largo puede contar menos que uno. Devuelve si con este la perdió; en ese caso vuelve a tenerla entera.
func gastar(cuanto := 1.0) -> bool:
	gastada += cuanto
	_t = 0.0
	if gastada < _vida.postura():
		return false
	gastada = 0.0
	return true


## Le gasta la postura hasta dejarlo al borde, y ahí se queda. Devuelve si recién ahora llegó.
func apurar(cuanto: float) -> bool:
	var tope := _vida.postura() - 1.0
	var antes := gastada
	gastada = maxf(minf(gastada + cuanto, tope), gastada)
	_t = 0.0
	return antes < tope and gastada >= tope


func actualizar(delta: float) -> void:
	if gastada == 0.0:
		return
	_t += delta
	if _t >= VUELVE:
		gastada = maxf(gastada - 1.0, 0.0)
		_t = 0.0


func reponer() -> void:
	gastada = 0.0
