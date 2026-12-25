extends Colgado
## Los dos brazos que la mantis pierde en la pelea, colgados con sogas de su percha de bambú, atrás de las garras.
## Son los mismos de su modelo; terrario/fuentes/trofeos/mantis.py los deja abiertos.

const MODELO := preload("res://trofeos/brazos_mantis.glb")
const PINTURA := preload("res://jefes/mantis/mantis_mantis_cuerpo.jpg")


func _jefe() -> String:
	return "mantis"


func _modelo() -> Node3D:
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	var brazos: MeshInstance3D = modelo.get_node("brazos")
	brazos.set_surface_override_material(0, EstiloComic.pintura(PINTURA))
	EstiloComic.agregar_tinta(brazos, 0, 2.6, 9.0)
	return modelo
