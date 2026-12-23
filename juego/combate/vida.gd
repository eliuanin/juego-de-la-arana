class_name Vida
extends Node
## Vida de cualquier personaje. Avisa cuando lo golpean y cuando muere.

signal golpeada(golpe: Golpe)
signal desviado(golpe: Golpe)
signal agotada

## Qué parte del daño pasa cuando el golpe se frena con la guardia.
const DANO_EN_GUARDIA := 0.30

@export var maxima := 100.0
## Recibe golpes pero no pierde vida (el muñeco).
@export var inmortal := false

## Quien se sabe defender pone acá su función: recibe el golpe y devuelve un Golpe.Resultado.
var defensa: Callable

@onready var actual := maxima


func recibir(golpe: Golpe) -> void:
	if actual <= 0.0:
		return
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
