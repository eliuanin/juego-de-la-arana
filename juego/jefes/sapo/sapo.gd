class_name Sapo
extends CharacterBody3D
## El sapo del tambor. Por ahora está sentado: recibe golpes y se puede fijar con la cámara, pero no ataca.
## El origen está en el piso, en el centro del sapo, y mira a +Z.
## Las zonas que reciben golpes son las de la escena, con las mismas formas que el choque.

@onready var vida: Vida = $Vida
@onready var modelo: Node3D = $Modelo


func _ready() -> void:
	vida.agotada.connect(_vencido)


## Vencido ya no recibe golpes ni atrae los cortes.
func _vencido() -> void:
	for zona: ZonaGolpeable in $Zonas.get_children():
		zona.collision_layer = 0
		zona.remove_from_group("objetivos")
