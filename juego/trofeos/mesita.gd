extends SoporteTrofeo
## La mesita del terrario donde queda el sombrero del escorpión después de vencerlo.

const MODELO := preload("res://trofeos/mesita.glb")
## Dónde calza el sombrero en el soporte.
const SOPORTE := Vector3(0, 1.44, 0)
const TAMANO := 0.80


func _jefe() -> String:
	return "escorpion"


func _nombre() -> String:
	return "el sombrero"


func _modelo() -> Node3D:
	return MODELO.instantiate()


func _suelto() -> Node3D:
	return SombreroArana.suelto()


func _apoyado() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.10) * Basis.from_scale(Vector3.ONE * TAMANO), SOPORTE)


func _puesto(arana: Arana) -> bool:
	return arana.sombrero != null


func _lugar_puesto(arana: Arana) -> Transform3D:
	return arana.lugar_sombrero()


func _llevar(arana: Arana, si: bool) -> void:
	arana.llevar_sombrero(si)


func _guardar(si: bool) -> void:
	Progreso.poner_sombrero(si)
