extends Colgado
## La cola que el gekko suelta en la pelea, colgada con sogas del portón de guardia, atrás de su farol. Es la misma de su
## modelo; terrario/fuentes/trofeos/gekko.py la deja doblada.

const MODELO := preload("res://trofeos/cola_gekko.glb")
const PINTURA := preload("res://jefes/gekko/gekko_gekko_piel.jpg")


func _jefe() -> String:
	return "gekko"


func _modelo() -> Node3D:
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	var cola: MeshInstance3D = modelo.get_node("cola_gekko")
	cola.set_surface_override_material(0, EstiloComic.pintura(PINTURA))
	EstiloComic.agregar_tinta(cola, 0, 2.6, 9.0)
	return modelo
