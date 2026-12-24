class_name Vida
extends Node
## Vida de cualquier personaje. Avisa cuando lo golpean y cuando muere.

signal golpeada(golpe: Golpe)
signal desviado(golpe: Golpe)
signal agotada
signal curada(cuanto: float)

## Qué parte del daño pasa cuando el golpe se frena con la guardia.
const DANO_EN_GUARDIA := 0.30
## La postura de los jefes sale de su vida máxima: por cada tanto de vida aguantan un desvío. El escorpión, 540: cuatro.
const VIDA_POR_DESVIO := 135.0

@export var maxima := 100.0
## Recibe golpes pero no pierde vida (el muñeco).
@export var inmortal := false

## De qué está hecho: el sonido que hace cuando le entra un golpe.
@export var suena := "golpe_carne"

## Quien se sabe defender pone acá su función: recibe el golpe y devuelve un Golpe.Resultado.
var defensa: Callable

@onready var actual := maxima


## Cuántos golpes hay que desviarle para que pierda la postura.
func postura() -> int:
	return maxi(roundi(maxima / VIDA_POR_DESVIO), 1)


## Recupera vida, sin pasarse del máximo. A quien ya murió no lo revive.
func curar(cuanto: float) -> void:
	if actual <= 0.0:
		return
	var antes := actual
	actual = minf(actual + cuanto, maxima)
	curada.emit(actual - antes)


func recibir(golpe: Golpe) -> void:
	if actual <= 0.0:
		return
	golpe.suena = suena
	if defensa.is_valid():
		golpe.resultado = defensa.call(golpe)
	match golpe.resultado:
		Golpe.Resultado.IGNORADO:
			return
		Golpe.Resultado.DESVIADO:
			desviado.emit(golpe)
			if golpe.autor and golpe.autor.has_method("al_ser_desviado"):
				golpe.autor.al_ser_desviado(golpe)
			return
		Golpe.Resultado.GUARDIA:
			golpe.dano *= DANO_EN_GUARDIA
	if not inmortal:
		actual = maxf(actual - golpe.dano, 0.0)
	golpeada.emit(golpe)
	if actual <= 0.0:
		agotada.emit()
