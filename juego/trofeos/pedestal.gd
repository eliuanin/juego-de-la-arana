extends SoporteTrofeo
## La piedra con musgo del terrario donde queda el tambor del sapo después de vencerlo, en su caballete.

const MODELO := preload("res://trofeos/pedestal.glb")
## El tambor va acostado en el caballete, con el parche mirando al frente y un poco para arriba.
const APOYO := Vector3(0, 1.18, -0.30)
const TAMANO := 1.15
const ACOSTADO := 1.25


func _jefe() -> String:
	return "sapo"


func _nombre() -> String:
	return "el tambor"


func _modelo() -> Node3D:
	return MODELO.instantiate()


func _suelto() -> Node3D:
	return TamborArana.suelto()


func _apoyado() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, ACOSTADO) * Basis.from_scale(Vector3.ONE * TAMANO), APOYO)


func _puesto(arana: Arana) -> bool:
	return arana.tambor != null


func _lugar_puesto(arana: Arana) -> Transform3D:
	return arana.lugar_tambor()


func _llevar(arana: Arana, si: bool) -> void:
	arana.llevar_tambor(si)


func _guardar(si: bool) -> void:
	Progreso.poner_tambor(si)
