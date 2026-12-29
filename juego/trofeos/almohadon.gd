extends SoporteTrofeo
## El almohadón de luchador donde quedan el abanico y el cinto de Kuroyama después de vencerlo: el cordón enrollado, y el abanico
## parado en el medio. Los modelos salen de terrario/fuentes/trofeos/kuroyama.gd.

const MODELO := preload("res://trofeos/almohadon.glb")
## Donde apoya el cordón.
const ARRIBA := Vector3(0, 0.98, 0)


func _jefe() -> String:
	return "kuroyama"


func _nombre() -> String:
	return "el cinto y el abanico"


func _modelo() -> Node3D:
	return MODELO.instantiate()


func _suelto() -> Node3D:
	return AbanicoArana.suelto()


func _apoyado() -> Transform3D:
	return Transform3D(Basis.IDENTITY, ARRIBA)


func _puesto(arana: Arana) -> bool:
	return arana.abanico != null


func _lugar_puesto(arana: Arana) -> Transform3D:
	return arana.lugar_abanico()


func _llevar(arana: Arana, si: bool) -> void:
	arana.llevar_abanico(si)


func _guardar(si: bool) -> void:
	Progreso.poner_abanico(si)
