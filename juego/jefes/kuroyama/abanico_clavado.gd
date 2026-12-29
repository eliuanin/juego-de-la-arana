class_name AbanicoClavado
extends Node3D
## El abanico cuando Kuroyama lo revolea: sale de su mano dando vueltas y queda clavado en el borde del ring, de cara al medio.
## Es la misma malla que lleva en la mano, suelta de los huesos.

const DONDE := 16.7
const VUELA := 0.62
const ARCO := 4.5
const VUELTAS := 3.0
## Cuánto queda la mano arriba de la madera, y cuánto se inclina.
const ALTO := 0.35
const INCLINA := 0.16

var _t := 0.0
var _de := Transform3D.IDENTITY
var _a := Transform3D.IDENTITY
var _malla := Node3D.new()


static func tirar(jefe: Kuroyama) -> AbanicoClavado:
	var suelto := AbanicoClavado.new()
	var esqueleto := jefe.modelo.esqueleto
	var h := esqueleto.find_bone("abanico")
	var descanso := esqueleto.get_bone_global_rest(h)
	jefe.get_parent().add_child(suelto)
	suelto.add_child(suelto._malla)
	suelto._malla.transform = descanso.affine_inverse()
	precargar(suelto._malla, jefe.modelo)
	suelto._de = (esqueleto.global_transform * esqueleto.get_bone_global_pose(h)).orthonormalized()
	# a su derecha, sobre la madera del borde
	var lado := -jefe.global_basis.x
	var p := jefe.global_position * Vector3(1, 0, 1)
	var b := p.dot(lado)
	var hasta := p + lado * (-b + sqrt(maxf(b * b - p.length_squared() + DONDE * DONDE, 0.0)))
	var al_medio := -hasta.normalized()
	var arriba := (Vector3.UP - al_medio * INCLINA).normalized()
	var cara := (al_medio - arriba * al_medio.dot(arriba)).normalized()
	var y := Vector3.UP  # el hueso va a lo largo del mango
	var n := descanso.basis.orthonormalized().inverse() * Vector3(sin(-0.25), 0.0, cos(-0.25))
	n = (n - y * n.y).normalized()
	suelto._a = Transform3D(Basis(arriba.cross(cara), arriba, cara) * Basis(y.cross(n), y, n).inverse(), hasta + Vector3.UP * ALTO)
	suelto.global_transform = suelto._de
	return suelto


## Las mallas del abanico, quietas.
static func precargar(en: Node3D, modelo: ModeloKuroyama) -> void:
	for m: MeshInstance3D in modelo._mallas["gunbai"]:
		var copia := MeshInstance3D.new()
		copia.mesh = m.mesh
		copia.material_override = m.material_override
		copia.cast_shadow = m.cast_shadow
		en.add_child(copia)


func _physics_process(delta: float) -> void:
	_t += delta
	var s := minf(_t / VUELA, 1.0)
	var giro := Basis(_a.basis.x.normalized(), TAU * VUELTAS * (1.0 - s))
	global_transform = Transform3D(giro * Basis(_de.basis.get_rotation_quaternion().slerp(_a.basis.get_rotation_quaternion(), s)), _de.origin.lerp(_a.origin, s) + Vector3.UP * ARCO * 4.0 * s * (1.0 - s))
	if s < 1.0:
		return
	var tiembla := (_t - VUELA) * 26.0  # se clava y queda temblando
	global_basis = Basis(_a.basis.x.normalized(), 0.16 * exp(-tiembla * 0.14) * sin(tiembla)) * _a.basis
	if _t - delta < VUELA:
		PisoRoto.golpear(get_parent(), _a.origin, 1.4)
		Sonidos.tocar(self, "corte_fuerte", 3.0, 0.6)
		get_tree().call_group("camara_accion", "sacudir", 0.15)
	if _t > VUELA + 2.0:
		global_basis = _a.basis
		set_physics_process(false)
