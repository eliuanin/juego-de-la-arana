extends SoporteTrofeo
## El tatami sobre patas de bambú donde quedan las garras fantasma de la mantis después de vencerla, flotando sobre un
## brasero de laca. El modelo sale de terrario/fuentes/trofeos/mantis.py.

const MODELO := preload("res://trofeos/tatami.glb")
## De dónde salen las garras: la boca del brasero.
const BRASERO := Vector3(0, 1.38, 0)
const TAMANO := 0.55


func _jefe() -> String:
	return "mantis"


func _nombre() -> String:
	return "las garras"


func _modelo() -> Node3D:
	return MODELO.instantiate()


func _suelto() -> Node3D:
	return GarrasArana.suelta()


func _apoyado() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * TAMANO), BRASERO)


func _puesto(arana: Arana) -> bool:
	return arana.garras != null


func _lugar_puesto(arana: Arana) -> Transform3D:
	return arana.lugar_garras()


func _llevar(arana: Arana, si: bool) -> void:
	arana.llevar_garras(si)


func _guardar(si: bool) -> void:
	Progreso.poner_garras(si)
