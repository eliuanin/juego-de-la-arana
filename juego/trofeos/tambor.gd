class_name TamborArana
extends BoneAttachment3D
## El tambor del sapo, atado a la cola de la araña. Va con el hueso del abdomen.
## El modelo sale de terrario/fuentes/trofeos/tambor.py.

const MODELO := preload("res://trofeos/tambor.glb")
## Dónde va, con los ejes de la araña: el parche mira para atrás y arriba. Las sogas están hechas para este
## lugar: si cambia, cambiar también LUGAR, ESCALA y ATRAS en tambor.py.
const ESCALA := 0.92
const LUGAR := Vector3(0.0, 1.09, -1.30)
const ATRAS := 0.80


static func lugar() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -ATRAS) * Basis.from_scale(Vector3.ONE * ESCALA), LUGAR)


## Uno suelto, con sus colores. Las sogas que rodean la cola se ven solo cuando está puesto.
static func suelto(con_correas := false) -> Node3D:
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	if not con_correas:
		modelo.get_node("correas").free()
	return modelo


## Se lo ata a la araña de este esqueleto.
static func poner(esqueleto: Skeleton3D) -> TamborArana:
	var t := TamborArana.new()
	t.name = "Tambor"
	t.bone_name = "abdomen"
	esqueleto.add_child(t)
	var modelo := suelto(true)
	modelo.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone("abdomen")).affine_inverse() * lugar()
	t.add_child(modelo)
	return t
