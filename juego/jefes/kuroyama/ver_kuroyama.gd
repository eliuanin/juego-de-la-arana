extends Node3D
## Para mirar a Kuroyama en la pecera vacía: se entra por su portal de la cueva, o con F6. 1: el pisotón de sumo. 2: le pone o le saca el delantal de la entrada.
## Todavía no pelea y la araña lo atraviesa: es solo el modelo.

@onready var kuroyama: ModeloKuroyama = $Kuroyama


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if not tecla.pressed or tecla.echo:
		return
	match tecla.physical_keycode:
		KEY_1:
			kuroyama.gesto("pisoton")
		KEY_2:
			kuroyama.de_gala = not kuroyama.de_gala
