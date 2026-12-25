class_name ArenaTatami
extends Arena
## La pecera de la mantis: además de lo de toda arena, le avisa al río quién lo está pisando, para los anillos.

## A esta altura del piso ya no toca el agua.
const TOCA := 0.35
## A esta rapidez los anillos se ven enteros; quieta, apenas.
const RAPIDA := 6.0
## Medio lado del tatami con su marco, y hasta dónde llega el río.
const TATAMI := Vector2(17.85, 12.15)
const ORILLA := Vector2(21.4, 15.7)

@onready var _piso := ($Modelo/Piso as CSGBox3D).material as ShaderMaterial
var _antes: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _mueve: Array[float] = [0.0, 0.0]


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var quienes: Array[Node] = [get_tree().get_first_node_in_group("aranas"), get_node_or_null("../Mantis")]
	var mojados := PackedVector3Array()
	for i in 2:
		var p := to_local((quienes[i] as Node3D).global_position) if quienes[i] else Vector3.UP * 99.0
		var meta := clampf(p.distance_to(_antes[i]) / delta / RAPIDA, 0.25, 1.0) if p.y < TOCA else 0.0
		_mueve[i] = lerpf(_mueve[i], meta, 1.0 - exp(-5.0 * delta))
		_antes[i] = p
		mojados.append(Vector3(p.x, p.z, _mueve[i]))
	_piso.set_shader_parameter("mojados", mojados)


## Las mismas medidas con que se pinta el piso (piso_tatami.gdshader): tatami, río alrededor y musgo afuera.
func suelo_en(punto: Vector3) -> StringName:
	var p := to_local(punto).abs()
	if p.x < TATAMI.x and p.z < TATAMI.y:
		return &"tatami"
	return &"agua" if p.x < ORILLA.x and p.z < ORILLA.y else &"musgo"


## El marco va en cada pared y se esconde con ella: no hay postes aparte.
func _marcos() -> Array[Node]:
	return []
