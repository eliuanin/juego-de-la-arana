class_name SedaArana
extends EstaminaArana
## La seda: como una barra de maná, aparte de la estamina. Cada telaraña gasta y se recarga sola.

## Lo que cuesta cada telaraña. Con la barra llena salen tres.
const TELARANA := 30.0


func _init() -> void:
	recarga = 35.0
	pausa = 0.4
