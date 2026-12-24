class_name BarraVida
extends Control
## Lo que comparten las barras de vida: lo recién perdido queda un momento en color papel y después se va
## achicando, y la barra tiembla con cada golpe. Cada barra se dibuja en su propio archivo.

const ESPERA := 0.45
const TEMBLOR := 0.28

var vida: Vida
var _atras := 1.0
var _espera := 0.0
var _tiembla := 0.0
var _antes := 1.0
var _reloj := 0.0
var _visto := []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## De 0 a 1.
func parte() -> float:
	return clampf(vida.actual / vida.maxima, 0.0, 1.0)


func _process(delta: float) -> void:
	_reloj += delta
	var ahora := parte()
	if ahora < _antes - 0.0005:
		_espera = ESPERA
		if _antes - ahora > 0.005:  # el ácido baja de a poquito: no tiembla
			_tiembla = TEMBLOR
	_antes = ahora
	_espera -= delta
	_tiembla = maxf(_tiembla - delta, 0.0)
	if ahora >= _atras:
		_atras = ahora
	elif _espera <= 0.0:
		_atras = move_toward(_atras, ahora, 0.7 * delta)
	# se vuelve a dibujar solo si algo cambió: así casi no cuesta
	var ve := [ahora, _atras, vida.maxima, get_viewport_rect().size, _tiembla, _reloj if late() else 0.0]
	if ve != _visto:
		_visto = ve
		queue_redraw()


## Si se está moviendo sola, aunque la vida no cambie.
func late() -> bool:
	return false


func sacudida() -> Vector2:
	var f := _tiembla / TEMBLOR * 4.0
	return Vector2(sin(_reloj * 95.0), cos(_reloj * 71.0)) * f


func numeros() -> String:
	return "%d  ·  %d" % [ceili(vida.actual), roundi(vida.maxima)]
