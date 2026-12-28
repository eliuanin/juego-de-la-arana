extends SoporteTrofeo
## La percha de kimonos donde queda el obi de Kiyohime después de vencerla. El modelo sale de
## terrario/fuentes/trofeos/serpiente.py.

const MODELO := preload("res://trofeos/percha_obi.glb")
## Dónde queda el nudo, adelante de la vara de arriba. Está también en serpiente.py.
const VARA := Vector3(0, 2.05, 0.16)
const TAMANO := 1.35


func _jefe() -> String:
	return "serpiente"


func _nombre() -> String:
	return "el obi"


func _modelo() -> Node3D:
	return MODELO.instantiate()


func _suelto() -> Node3D:
	return ObiArana.suelto()


func _apoyado() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * TAMANO), VARA)


func _puesto(arana: Arana) -> bool:
	return arana.obi != null


func _lugar_puesto(arana: Arana) -> Transform3D:
	return arana.lugar_obi()


func _llevar(arana: Arana, si: bool) -> void:
	arana.llevar_obi(si)


func _guardar(si: bool) -> void:
	Progreso.poner_obi(si)
