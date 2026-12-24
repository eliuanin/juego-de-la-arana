extends Colgado
## La cola del escorpión, colgada con dos sogas de su percha, atrás del sombrero.

const MODELO := preload("res://trofeos/cola.glb")
const PINTURA := preload("res://jefes/escorpion/escorpion_escorpion_pintura.jpg")


func _jefe() -> String:
	return "escorpion"


func _modelo() -> Node3D:
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	for malla: MeshInstance3D in modelo.find_children("cola_*", "MeshInstance3D", false, false):
		var brilla := malla.name == "cola_brillo"
		malla.set_surface_override_material(0, EstiloComic.pintura(PINTURA, Color.WHITE, 0.5 if brilla else 0.0))
		EstiloComic.agregar_tinta(malla, 0, 2.6 if brilla else 3.1, 5.6)
	return modelo
