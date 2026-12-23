class_name ZonaGolpeable
extends Area3D
## Parte del cuerpo que recibe golpes. Va en la capa 3.

@export var vida: Vida


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	add_to_group("objetivos")
