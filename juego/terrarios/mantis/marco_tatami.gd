@tool
class_name MarcoTatami
extends Habitacion
## El marco de madera de abajo de la pecera de la mantis. No cuelga de ninguna pared, así que sigue estando cuando
## una se esconde: con la cámara afuera, el musgo termina en el marco y más allá no hay nada (la habitación va lejos,
## como en las otras arenas).

## Medio ancho y medio fondo de adentro de los vidrios.
@export var medio := Vector2(24.0, 19.0)

const GRUESO := 1.25
## Apenas más bajo que el zócalo de las paredes, que lo tapa mientras están.
const ARRIBA := 0.4


func _init() -> void:
	colores = {"madera": ["4a2e22", 2.0], "madera_clara": ["6b4431", 1.6]}


func _armar() -> void:
	_vuelta(0.05, GRUESO, -1.5, ARRIBA, "madera")
	_vuelta(-0.4, GRUESO + 0.35, -2.3, -1.5, "madera_clara")


## Cuatro listones alrededor, desde "adentro" hasta "afuera" del vidrio.
func _vuelta(adentro: float, afuera: float, abajo: float, arriba: float, material: String) -> void:
	for lado: float in [-1.0, 1.0]:
		caja(Vector3(-medio.x - afuera, abajo, lado * (medio.y + adentro)), Vector3(medio.x + afuera, arriba, lado * (medio.y + afuera)), material)
		caja(Vector3(lado * (medio.x + adentro), abajo, -medio.y - adentro), Vector3(lado * (medio.x + afuera), arriba, medio.y + adentro), material)
