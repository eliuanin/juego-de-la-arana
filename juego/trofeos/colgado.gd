class_name Colgado
extends Node3D
## Lo que cuelga de una percha: una parte del jefe vencido. Es de adorno: no choca con nada.
## Aparece después de vencerlo. El origen es la viga de la percha, así se hamaca desde ahí.

## Cuánto se hamaca, en radianes, y cuánto más si la araña anda cerca.
const VAIVEN := 0.012
const VAIVEN_CERCA := 0.035
const CERCA := 5.0

var _t := 0.0
var _cuanto := VAIVEN


# ---- lo que dice cada cosa

func _jefe() -> String:
	return ""


func _modelo() -> Node3D:
	return null


# ----

func _ready() -> void:
	if not Progreso.vencido(_jefe()):
		queue_free()
		return
	add_child(_modelo())


func _process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	var mueve := false
	if arana:
		var d := arana.global_position - global_position
		mueve = Vector2(d.x, d.z).length() < CERCA and arana.velocity.length() > 1.0
	_cuanto = lerpf(_cuanto, VAIVEN_CERCA if mueve else VAIVEN, 1.0 - exp(-1.5 * delta))
	_t += delta
	rotation.x = sin(_t * 1.5) * _cuanto
	rotation.z = sin(_t * 1.1 + 1.0) * _cuanto * 0.4
