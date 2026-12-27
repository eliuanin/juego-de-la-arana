class_name ColaFarol
extends Node3D
## La cola del gekko, atada al lomo de la araña: de la argolla de la punta sale la cadena de su farol. Es la misma de su modelo,
## más chica. Quieta se arquea para arriba y para atrás, y no se queda quieta del todo; en el farolazo gira ella primero y el
## farol la sigue, como en la barrida de él.

const GEKKO := preload("res://jefes/gekko/gekko.glb")
const ARNES := preload("res://trofeos/arnes_cola.glb")
const PINTURA := preload("res://jefes/gekko/gekko_gekko_puesto.jpg")
const TAMANO := 0.55
const TINTA := 2.2
## Dónde nace, con los ejes de la araña. Está también en terrario/fuentes/trofeos/gekko.py (ATADA).
const ATADA := Vector3(0, 1.02, -1.20)
const TRAMOS := 7
## Cuánto sube cada tramo, de la base a la punta, en radianes: en descanso, echada para atrás, barriendo y floja.
const DESCANSA := [1.35, 1.30, 1.15, 0.85, 0.35, -0.25, -0.75]
const ESPERA := [1.35, 1.10, 0.80, 0.50, 0.25, 0.05, -0.10]
const BARRE := [1.20, 0.90, 0.60, 0.35, 0.15, 0.0, -0.10]
const FLOJA := [0.70, 0.20, -0.30, -0.55, -0.45, -0.20, 0.0]
## Qué tan rápido va cada tramo a donde tiene que ir (la base, la punta): pegando, y suelta. La punta llega tarde.
const PEGA := Vector2(34.0, 15.0)
const SUELTA := Vector2(11.0, 5.5)
## Cuánto se le adelanta al farol al barrer, en radianes.
const ADELANTA := 0.75
## Cuánto se queda atrás cuando la araña gira, y cuánto serpentea.
const ARRASTRA := 0.55
const SERPENTEA := 0.16

var huesos: Skeleton3D
var _tramos: Array[int] = []
var _base: int               # el hueso de antes, que lleva la soga de la base
var _hacia := PI             # para dónde apunta en este paso, y cuánto sube la punta de más
var _alza := 0.0
var _pose: Array = DESCANSA
var _rapidez := SUELTA
var _giro: Array[float] = []
var _sube: Array[float] = []
var _frente := Vector3.ZERO
var _t := 0.0


func _init() -> void:
	var modelo: Node3D = GEKKO.instantiate()
	huesos = modelo.find_children("*", "Skeleton3D", true, false)[0]
	for n: Node in modelo.find_children("*", "", true, false):
		if n is AnimationPlayer or n is MeshInstance3D and n.name not in ["cola", "soga_cola"]:
			n.free()
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		malla.material_override = EstiloComic.pintura((malla.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
		malla.extra_cull_margin = 4.0
		EstiloComic.agregar_tinta_animada(malla, TINTA, 9.0)
	_base = huesos.find_bone("cola0")
	for i in TRAMOS:
		_tramos.append(huesos.find_bone("cola%d" % (i + 1)))
		_giro.append(PI)
		_sube.append(DESCANSA[i])
	modelo.scale = Vector3.ONE * TAMANO
	modelo.position = ATADA - huesos.get_bone_global_rest(_tramos[0]).origin * TAMANO
	add_child(modelo)
	var arnes: Node3D = ARNES.instantiate()
	EstiloMundo.vestir(arnes)
	var argolla: MeshInstance3D = arnes.get_node("argolla")
	arnes.remove_child(argolla)
	add_child(arnes)
	argolla.set_surface_override_material(0, EstiloComic.pintura(PINTURA))
	var en_la_punta := BoneAttachment3D.new()
	en_la_punta.bone_name = "cola7"
	huesos.add_child(en_la_punta)
	en_la_punta.add_child(argolla)
	argolla.transform = huesos.get_bone_global_rest(_tramos[-1]).affine_inverse()
	_doblar()


## El farol va a estar ahí en este paso. barriendo: la cola se le adelanta.
func apuntar(lugar: Vector3, barriendo: bool) -> void:
	var d := to_local(lugar) - ATADA
	_hacia = atan2(d.x, d.z) + (ADELANTA if barriendo else 0.0)
	_alza = clampf(atan2(d.y - 0.5, Vector2(d.x, d.z).length()), 0.0, 1.0)
	_pose = BARRE if barriendo else ESPERA
	_rapidez = PEGA


func aflojar() -> void:
	_pose = FLOJA


func pasar(delta: float, arana: Node3D) -> void:
	_t += delta
	var frente := arana.global_basis.z
	var doblo := 0.0
	if _frente != Vector3.ZERO:
		var antes := arana.global_basis.inverse() * _frente
		doblo = -atan2(antes.x, antes.z)
	_frente = frente
	for i in TRAMOS:
		var punta := float(i) / (TRAMOS - 1)
		var viva := punta if _pose == DESCANSA else 0.0
		var s := 1.0 - exp(-lerpf(_rapidez.x, _rapidez.y, punta) * delta)
		_giro[i] -= clampf(doblo, -0.2, 0.2) * ARRASTRA * punta
		_giro[i] = lerp_angle(_giro[i], _hacia + SERPENTEA * sin(_t * 1.9 - i * 0.8) * viva, s)
		_sube[i] = lerpf(_sube[i], _pose[i] + _alza * punta + 0.09 * sin(_t * 1.3 - i * 0.7) * viva, s)
	_doblar()
	_hacia = PI
	_alza = 0.0
	_pose = DESCANSA
	_rapidez = SUELTA


## La argolla, en el mundo.
func punta() -> Vector3:
	var h := _tramos[-1]
	return huesos.global_transform * huesos.get_bone_global_pose(h) * huesos.get_bone_global_rest(h).affine_inverse() * huesos.get_bone_global_rest(huesos.find_bone("soga")).origin


## Cada tramo gira lo justo desde el anterior, así la cola no se retuerce.
func _doblar() -> void:
	var va := huesos.get_bone_global_rest(_tramos[0]).basis.y.normalized()
	var gira := Quaternion.IDENTITY
	var nace := huesos.get_bone_global_rest(_tramos[0]).origin
	for i in TRAMOS:
		var hasta := Vector3(sin(_giro[i]) * cos(_sube[i]), sin(_sube[i]), cos(_giro[i]) * cos(_sube[i]))
		gira = Quaternion(va, hasta) * gira
		va = hasta
		var quieto := huesos.get_bone_global_rest(_tramos[i])
		var mueve := Transform3D(Basis(gira), nace) * Transform3D(Basis.IDENTITY, -quieto.origin)
		if i == 0:
			huesos.set_bone_global_pose(_base, mueve * huesos.get_bone_global_rest(_base))
		huesos.set_bone_global_pose(_tramos[i], mueve * quieto)
		if i < TRAMOS - 1:
			nace = mueve * huesos.get_bone_global_rest(_tramos[i + 1]).origin
