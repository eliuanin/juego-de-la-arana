class_name EstaminaArana
extends Node
## La estamina: el dash y los ataques la gastan, y se recarga sola al rato de no usarla.
## La barra que se ve en pantalla está en barra_estamina.gd. Los números son para ajustar jugando.

const MAXIMO := 100.0
## Lo que cuesta cada dash. Con la barra llena salen diez.
const DASH := 10.0
## Lo que devuelve un desvío (parry) bien hecho: cuatro dashes, o casi tres cortes.
const DESVIO := 40.0
## Lo que cuesta frenar un golpe a destiempo: esto por cada punto de daño que traía, y como mínimo lo otro. Si no
## alcanza, la guardia se rompe: se queda sin nada y el golpe entra entero.
const GUARDIA_POR_DANO := 1.5
const GUARDIA_MINIMO := 14.0
## Lo que cuesta cada toque de más cuando se aprieta el desvío sin parar. Un toque solo es gratis, acierte o no.
const DESVIO_SIN_PARAR := 8.0

## Cuánto recupera por segundo, y cuánto espera después de gastar antes de empezar.
@export var recarga := 30.0
@export var pausa := 0.8

var actual := MAXIMO
var _pausa := 0.0
## Cuánto le queda al aviso de que se quiso usar y no alcanzó. La barra parpadea mientras dure.
var falta := 0.0
const AVISO := 0.25


## Gasta si alcanza. Si no alcanza, no gasta nada y avisa que no.
func gastar(cuanto: float) -> bool:
	if actual < cuanto:
		falta = AVISO
		return false
	actual -= cuanto
	esperar()
	return true


## Frenar un golpe a destiempo. Falso si no le alcanzó: le rompieron la guardia.
func aguantar(dano: float) -> bool:
	if gastar(maxf(dano * GUARDIA_POR_DANO, GUARDIA_MINIMO)):
		return true
	actual = 0.0
	esperar()
	return false


## Vuelve a contar la pausa antes de recargar.
func esperar() -> void:
	_pausa = pausa


func alcanza(cuanto: float) -> bool:
	return actual >= cuanto


## Recupera de golpe, sin pasarse del máximo.
func sumar(cuanto: float) -> void:
	actual = minf(MAXIMO, actual + cuanto)


func llenar() -> void:
	actual = MAXIMO
	_pausa = 0.0


func actualizar(delta: float) -> void:
	_pausa -= delta
	falta -= delta
	if _pausa <= 0.0:
		actual = minf(MAXIMO, actual + recarga * delta)


## De 0 a 1.
func parte() -> float:
	return actual / MAXIMO
