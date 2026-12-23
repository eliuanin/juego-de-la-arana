class_name CamaraTerrario
extends Camera3D
## Cámara para mirar el terrario: arrastrar gira, la rueda acerca.

@export var centro := Vector3(0, 1.9, 0)
@export var distancia := 30.0
@export var distancia_min := 9.0
@export var distancia_max := 42.0
@export_range(-180, 180) var giro := -24.0
@export_range(3, 80) var altura := 14.0

## Con qué botones del mouse se arrastra.
var arrastre := MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT

const SENSIBILIDAD := 0.25
const SUAVIDAD := 10.0

var _actual: Vector3  # giro, altura, distancia ya suavizados


func _ready() -> void:
	_actual = Vector3(giro, altura, distancia)
	_ubicar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and evento.button_mask & arrastre:
		giro -= evento.relative.x * SENSIBILIDAD
		altura = clampf(altura + evento.relative.y * SENSIBILIDAD, 3.0, 80.0)
	elif evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			distancia = maxf(distancia * 0.9, distancia_min)
		elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distancia = minf(distancia / 0.9, distancia_max)


func _process(delta: float) -> void:
	_actual = _actual.lerp(_meta(), 1.0 - exp(-SUAVIDAD * delta))
	_ubicar()


## A dónde va la cámara: giro, altura y distancia.
func _meta() -> Vector3:
	return Vector3(giro, altura, distancia)


func _ubicar() -> void:
	var g := deg_to_rad(_actual.x)
	var a := deg_to_rad(_actual.y)
	position = centro + Vector3(sin(g) * cos(a), sin(a), cos(g) * cos(a)) * _actual.z
	look_at(centro)
