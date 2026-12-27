extends Colgado
## La armadura y el casco que se le caen al gekko a media pelea, colgados del portón de guardia, atrás de su farol. Son los
## mismos de su modelo; terrario/fuentes/trofeos/gekko.py los para.

const MODELO := preload("res://trofeos/armadura_gekko.glb")
const PINTURA := preload("res://jefes/gekko/gekko_gekko_puesto.jpg")


func _jefe() -> String:
	return "gekko"


func _modelo() -> Node3D:
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	var armadura: MeshInstance3D = modelo.get_node("armadura_gekko")
	armadura.set_surface_override_material(0, EstiloComic.pintura(PINTURA))
	EstiloComic.agregar_tinta(armadura, 0, 2.4, 9.0)
	return modelo
