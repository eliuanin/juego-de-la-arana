extends Laminas
## La historia del comienzo. Sale al apretar Jugar en el menú de inicio, si las láminas están prendidas; después entra al terrario.

const DESPUES := "res://terrarios/casa.tscn"


func _ready() -> void:
	hojas = [
		preload("res://intro/intro1.jpg"),
		preload("res://intro/intro2.jpg"),
		preload("res://intro/intro3.jpg"),
		preload("res://intro/intro4.jpg"),
	]
	terminaron.connect(func() -> void: get_tree().change_scene_to_file(DESPUES))
	if Ajustes.valor("laminas_historia") <= 0.0:  # apagadas en Opciones
		saliendo = true
		terminaron.emit.call_deferred()
		return
	super()
