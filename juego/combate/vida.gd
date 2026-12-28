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
## La vida y el daño de los enemigos se MUESTRAN por este tanto, para que los números se sientan. Por dentro no cambia
## nada: ni la pelea ni los desvíos, las fases o el remate. La araña se muestra como es.
const ESCALA_VISTA := 10.0
## Cada golpe de la araña sale un poco distinto: el común, de 12, se ve entre 100 y 125.
const VARIA_DE := 100.0 / 120.0
const VARIA_HASTA := 125.0 / 120.0

## Las pruebas que cuentan el daño exacto la apagan.
static var variar := true

@export var maxima := 100.0
## Cuántos desvíos aguanta, si no van de acuerdo a la vida. 0: salen de ella.
@export var desvios := 0
## Recibe golpes pero no pierde vida (el muñeco).
@export var inmortal := false

## Todo lo que se le pega acá es punto débil (la llaga del sapo).
@export var punto_debil := false

## De qué está hecho: el sonido que hace cuando le entra un golpe.
@export var suena := "golpe_carne"

## Quien se sabe defender pone acá su función: recibe el golpe y devuelve un Golpe.Resultado.
var defensa: Callable

@onready var actual := maxima
## Cuánto veneno le queda por entrar.
var veneno := 0.0
var _veneno_ritmo := 0.0
## Lo que el veneno ya sacó y todavía no se mostró, cada cuánto se muestra y dónde.
const VENENO_AVISA := 1.0
var _veneno_suma := 0.0
var _veneno_t := 0.0
var _veneno_punto := Vector3.ZERO


## Cuántos golpes hay que desviarle para que pierda la postura.
func postura() -> int:
	return desvios if desvios > 0 else maxi(roundi(maxima / VIDA_POR_DESVIO), 1)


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
	golpe.duro = false
	golpe.debil = punto_debil
	if variar and golpe.azar == 0.0 and golpe.autor is Arana and not golpe.clava and not _es_la_arana():
		golpe.azar = randf_range(VARIA_DE, VARIA_HASTA)
		golpe.dano *= golpe.azar
	if golpe.marca:
		MarcasObi.sumar(self, golpe)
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
	var antes := actual
	if not inmortal:
		actual = maxf(actual - golpe.dano, minf(actual, 1.0) if golpe.clava else 0.0)
	_mostrar_dano(golpe, golpe.dano if inmortal else antes - actual)
	if golpe.veneno > 0.0 and actual > 0.0:
		var entra := golpe.veneno * (DANO_EN_GUARDIA if golpe.resultado == Golpe.Resultado.GUARDIA else 1.0)
		veneno = maxf(veneno, entra)
		_veneno_ritmo = veneno / VENENO_DURA
		_veneno_punto = golpe.punto - _duenio_en()
		_veneno_t = 0.0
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
	var antes := actual
	if not inmortal:  # se le ve el veneno, pero no le baja nada
		actual = maxf(actual - entra, minf(actual, VENENO_MINIMO))
	if _es_la_arana():
		return
	_veneno_suma += entra if inmortal else antes - actual
	_veneno_t += delta
	if _veneno_t >= VENENO_AVISA or veneno <= 0.0:
		NumeroDano.mostrar(self, _duenio_en() + _veneno_punto, _veneno_suma, NumeroDano.VERDE, 0.8)
		_veneno_suma = 0.0
		_veneno_t = 0.0


## Los números son para lo que se le pega a un enemigo: la araña no los lleva.
func _es_la_arana() -> bool:
	return get_parent() != null and get_parent().is_in_group("aranas")


func _duenio_en() -> Vector3:
	var duenio := get_parent() as Node3D
	return duenio.global_position if duenio and duenio.is_inside_tree() else Vector3.ZERO


## Sin lugar donde pegó (los que mata el guion de una escena) no hay número.
func _mostrar_dano(golpe: Golpe, cuanto: float) -> void:
	if _es_la_arana() or golpe.punto == Vector3.ZERO:
		return
	if golpe.clava:
		NumeroDano.mostrar(self, golpe.punto, cuanto, NumeroDano.DORADO, 1.45, true)
	elif golpe.aprieta:
		NumeroDano.mostrar(self, golpe.punto, cuanto, NumeroDano.JADE, 1.8, true)
	elif golpe.duro or golpe.resultado == Golpe.Resultado.GUARDIA:
		NumeroDano.mostrar(self, golpe.punto, cuanto, NumeroDano.APAGADO, 0.7)
	elif golpe.debil:
		NumeroDano.mostrar(self, golpe.punto, cuanto, NumeroDano.DEBIL, 1.25, true)
	else:
		NumeroDano.mostrar(self, golpe.punto, cuanto)
