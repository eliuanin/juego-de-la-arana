class_name Postura
extends RefCounted
## La postura de un jefe, invisible. Un desvío no lo frena: le gasta un poco, y cuando se le termina queda
## descubierto. Cuántos aguanta sale de su vida máxima (Vida.postura()): los grandotes, más.

## Si pasa este tiempo sin que le desvíen nada recupera uno, y después otro.
const VUELVE := 8.0

var gastada := 0           # cuántos golpes le desviaron desde que la tenía entera
var _t := 0.0              # desde el último desvío, o desde que recuperó uno
var _vida: Vida


func _init(vida: Vida) -> void:
	_vida = vida


## Le desviaron un golpe. Devuelve si con este la perdió; en ese caso vuelve a tenerla entera.
func gastar() -> bool:
	gastada += 1
	_t = 0.0
	if gastada < _vida.postura():
		return false
	gastada = 0
	return true


func actualizar(delta: float) -> void:
	if gastada == 0:
		return
	_t += delta
	if _t >= VUELVE:
		gastada -= 1
		_t = 0.0


func reponer() -> void:
	gastada = 0
