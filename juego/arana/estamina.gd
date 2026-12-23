class_name EstaminaArana
extends Node
## La estamina: el dash la gasta y se recarga sola al rato de no usarla.
## La barra que se ve en pantalla está en barra_estamina.gd. Los números son para ajustar jugando.

const MAXIMO := 100.0
## Lo que cuesta cada dash. Con la barra llena salen tres.
const DASH := 30.0

## Cuánto recupera por segundo, y cuánto espera después de gastar antes de empezar.
@export var recarga := 30.0
@export var pausa := 0.8

var actual := MAXIMO
var _pausa := 0.0


## Gasta si alcanza. Si no alcanza, no gasta nada y avisa que no.
func gastar(cuanto: float) -> bool:
	if actual < cuanto:
		return false
	actual -= cuanto
	_pausa = pausa
	return true


func alcanza(cuanto: float) -> bool:
	return actual >= cuanto


func llenar() -> void:
	actual = MAXIMO
	_pausa = 0.0


func actualizar(delta: float) -> void:
	_pausa -= delta
	if _pausa <= 0.0:
		actual = minf(MAXIMO, actual + recarga * delta)


## De 0 a 1.
func parte() -> float:
	return actual / MAXIMO
