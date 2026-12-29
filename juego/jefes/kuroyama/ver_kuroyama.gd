extends Node3D
## Para mirar a Kuroyama en su ring: con F6 (el portal de la cueva lleva a la pelea). 1: el pisotón de sumo. 2: le pone o le saca el delantal de la entrada.
## No pelea y la araña lo atraviesa: es solo el modelo. La pelea es terrarios/pelea_kuroyama.tscn.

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
