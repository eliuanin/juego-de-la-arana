class_name SalidaJefe
extends Boca
## Por dónde se va la araña cuando ya venció: algo del mapa de cada jefe (su cueva, su puerta...) que está cerrado hasta
## que él muere. Cuando termina su escena, la cámara lo muestra abrirse, y de ahí en más se entra caminando, como en la
## madriguera. Sale por la madriguera de su terrario.
##
## "puerta" es lo que se abre: un nodo con abrir(). La luz que sale de adentro es la que la guía, sin carteles.

signal abierta

@export var pelea: Node3D
@export var puerta: Node3D
## La luz de adentro: arranca apagada.
@export var luz: Light3D
## Desde dónde se la muestra abrirse, y a qué punto.
@export var mira_abrir: Array[Vector3] = [Vector3(4, 3.6, 15), Vector3(0, 2.6, 2)]

## Cuánto espera después de la escena de la muerte (o de la muerte sola, si no tiene), y cuánto dura la toma. En segundos.
const ESPERA := 1.3
const ESPERA_SIN_ESCENA := 3.5
const DURA := 2.6
const CORTE := 0.05

var esta_abierta := false
var _falta := -1.0
var _toma_queda := 0.0
var _la_manejaba := false
var _energia := 0.0
var _tapan: Array[Node] = []       # los carteles y las barras que se escondieron para mostrarla


func _ready() -> void:
	super()
	if luz:
		_energia = luz.light_energy
		luz.hide()
	pelea.jefe.vida.agotada.connect(func() -> void: _falta = ESPERA_SIN_ESCENA)


func _physics_process(delta: float) -> void:
	if _toma_queda > 0.0:
		_toma_queda -= delta
		if _toma_queda <= 0.0:
			camara.dejar_de_filmar(CORTE)
			arana.controlada = _la_manejaba
			for capa in _tapan:
				capa.show()
	elif _falta > 0.0 and arana.vida.actual > 0.0:
		if is_instance_valid(pelea.despedida):
			_falta = ESPERA
		else:
			_falta -= delta
			if _falta <= 0.0:
				_mostrar()
	super(delta)


func _entra(p: Vector3) -> bool:
	return esta_abierta and _toma_queda <= 0.0 and super(p)


func _mostrar() -> void:
	_la_manejaba = arana.controlada
	arana.controlada = false
	arana.direccion = Vector2.ZERO
	arana.corriendo = false
	_toma_queda = DURA
	_despejar()
	camara.filmar(Transform3D(Basis.IDENTITY, to_global(mira_abrir[0])).looking_at(to_global(mira_abrir[1])), 0.0, CORTE)
	camara.cortar_a_la_toma()
	abrir()


## Sin letras ni barras adelante.
func _despejar() -> void:
	_tapan.clear()
	for capa: Node in [pelea.get_node_or_null("Textos"), arana.get_node_or_null("Pantalla")]:
		if capa and capa.visible:
			capa.hide()
			_tapan.append(capa)


## La abre sin mostrarla.
func abrir() -> void:
	if esta_abierta:
		return
	esta_abierta = true
	puerta.abrir()
	if luz:
		luz.light_energy = 0.0
		luz.show()
		luz.create_tween().tween_property(luz, "light_energy", _energia, 1.4).set_delay(0.3)
	abierta.emit()


func _empezar_a_entrar() -> void:
	_despejar()
	arana.patas.capas_obstaculos = 0  # que las patas no se traben con la pared en la que está el hueco
	super()
	if puerta.has_method("cruza"):
		puerta.cruza(arana)
