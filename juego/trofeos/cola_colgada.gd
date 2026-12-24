extends Node3D
## La cola del escorpión, colgada con dos sogas de su percha, atrás del sombrero. Es de adorno: no choca con nada.
## Aparece después de vencerlo. El origen es la viga de la percha, así se hamaca desde ahí.

const MODELO := preload("res://trofeos/cola.glb")
const PINTURA := preload("res://jefes/escorpion/escorpion_escorpion_pintura.jpg")
## Cuánto se hamaca, en radianes, y cuánto más si la araña anda cerca.
const VAIVEN := 0.012
const VAIVEN_CERCA := 0.035
const CERCA := 5.0

var _t := 0.0
var _cuanto := VAIVEN


func _ready() -> void:
	if not Progreso.vencido("escorpion"):
		queue_free()
		return
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	for malla: MeshInstance3D in modelo.find_children("cola_*", "MeshInstance3D", false, false):
		var brilla := malla.name == "cola_brillo"
		malla.set_surface_override_material(0, EstiloComic.pintura(PINTURA, Color.WHITE, 0.5 if brilla else 0.0))
		EstiloComic.agregar_tinta(malla, 0, 2.6 if brilla else 3.1, 5.6)
	add_child(modelo)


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
