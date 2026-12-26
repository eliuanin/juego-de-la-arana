class_name Vida
extends Node
## Vida de cualquier personaje. Avisa cuando lo golpean y cuando muere.

signal golpeada(golpe: Golpe)
signal desviado(golpe: Golpe)
signal agotada
signal curada(cuanto: float)

## Qué parte del daño pasa cuando el golpe se frena con la guardia.
const DANO_EN_GUARDIA := 0.30
## El veneno entra de a poco en este tiempo. No mata: como mucho deja en 1. Curarse lo saca.
const VENENO_DURA := 6.0
const VENENO_MINIMO := 1.0
## La postura de los jefes sale de su vida máxima: por cada tanto de vida aguantan un desvío. El escorpión, 620: cuatro.
const VIDA_POR_DESVIO := 155.0

@export var maxima := 100.0
## Recibe golpes pero no pierde vida (el muñeco).
@export var inmortal := false

## De qué está hecho: el sonido que hace cuando le entra un golpe.
@export var suena := "golpe_carne"

## Quien se sabe defender pone acá su función: recibe el golpe y devuelve un Golpe.Resultado.
var defensa: Callable

@onready var actual := maxima
## Cuánto veneno le queda por entrar.
var veneno := 0.0
var _veneno_ritmo := 0.0


## Cuántos golpes hay que desviarle para que pierda la postura.
func postura() -> int:
	return maxi(roundi(maxima / VIDA_POR_DESVIO), 1)


## Recupera vida, sin pasarse del máximo. A quien ya murió no lo revive.
func curar(cuanto: float) -> void:
	if actual <= 0.0:
		return
	veneno = 0.0
	var antes := actual
	actual = minf(actual + cuanto, maxima)
	curada.emit(actual - antes)


func recibir(golpe: Golpe) -> void:
	if actual <= 0.0:
		return
	golpe.suena = suena
	if defensa.is_valid() and not golpe.clava:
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
		actual = maxf(actual - golpe.dano, minf(actual, 1.0) if golpe.clava else 0.0)
	if golpe.veneno > 0.0 and actual > 0.0:
		var entra := golpe.veneno * (DANO_EN_GUARDIA if golpe.resultado == Golpe.Resultado.GUARDIA else 1.0)
		veneno = maxf(veneno, entra)
		_veneno_ritmo = veneno / VENENO_DURA
	golpeada.emit(golpe)
	if actual <= 0.0:
		agotada.emit()


func _physics_process(delta: float) -> void:
	if veneno <= 0.0:
		return
	if actual <= 0.0:
		veneno = 0.0
		return
	var entra := minf(veneno, _veneno_ritmo * delta)
	veneno -= entra
	if inmortal:  # se le ve el veneno, pero no le baja nada
		return
	actual = maxf(actual - entra, minf(actual, VENENO_MINIMO))
