extends SoporteTrofeo
## El poste de guardia donde queda colgado el farol del gekko después de vencerlo. El modelo sale de
## terrario/fuentes/trofeos/gekko.py.

const MODELO := preload("res://trofeos/poste_farol.glb")
## El gancho del poste. Está también en gekko.py.
const GANCHO := Vector3(0, 2.30, 0.55)
const TAMANO := 0.60


func _jefe() -> String:
	return "gekko"


func _nombre() -> String:
	return "el farol"


func _modelo() -> Node3D:
	return MODELO.instantiate()


func _suelto() -> Node3D:
	return FarolArana.suelto()


func _apoyado() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * TAMANO), GANCHO)


func _puesto(arana: Arana) -> bool:
	return arana.farol != null


func _lugar_puesto(arana: Arana) -> Transform3D:
	return arana.lugar_farol()


func _llevar(arana: Arana, si: bool) -> void:
	arana.llevar_farol(si)


func _guardar(si: bool) -> void:
	Progreso.poner_farol(si)
