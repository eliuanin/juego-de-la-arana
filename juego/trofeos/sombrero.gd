class_name SombreroArana
extends BoneAttachment3D
## El sombrero de paja del escorpión, puesto en la cabeza de la araña. Va con el hueso del cuerpo.
## El modelo sale de terrario/fuentes/trofeos/trofeos.py.

const MODELO := preload("res://trofeos/sombrero.glb")
## Dónde va, con los ejes de la araña. Los cordones están hechos para este lugar: si cambia, cambiar
## también LUGAR, ESCALA, ATRAS y LADO en trofeos.py.
const ESCALA := 0.74
const LUGAR := Vector3(0.02, 1.54, 0.08)
const ATRAS := 0.38
const LADO := 0.10


static func lugar() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -ATRAS) * Basis(Vector3.BACK, -LADO) * Basis.from_scale(Vector3.ONE * ESCALA), LUGAR)


## Uno suelto, con sus colores. Los cordones se ven solo cuando está puesto.
static func suelto(con_cordones := false) -> Node3D:
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	if not con_cordones:
		modelo.get_node("cordones").free()
	return modelo


## Se lo pone a la araña de este esqueleto.
static func poner(esqueleto: Skeleton3D) -> SombreroArana:
	var s := SombreroArana.new()
	s.name = "Sombrero"
	s.bone_name = "cuerpo"
	esqueleto.add_child(s)
	var modelo := suelto(true)
	modelo.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone("cuerpo")).affine_inverse() * lugar()
	s.add_child(modelo)
	return s
