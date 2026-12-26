class_name Pierna
extends RefCounted
## Una pierna de dos huesos que se dobla hasta donde tiene que pisar. La usan las patas y los brazos de la araña
## (arana/patas.gd) y las patas del escorpión. Lo que no cambia se mide una sola vez, con el modelo en descanso.

## Los dos huesos, y dónde están las articulaciones con el modelo en descanso.
var femur: int
var tibia: int
var cadera: Vector3
var rodilla: Vector3
var punta: Vector3
## Lo que da estirada del todo.
var largo: float

## Lo que deja doblar(): cada hueso y la punta, en los ejes del esqueleto.
var femur_doblado := Transform3D.IDENTITY
var tibia_doblada := Transform3D.IDENTITY
var punta_doblada := Vector3.ZERO

var _femur_mide: float
var _tibia_mide: float
var _codo: Vector3          # hacia dónde se dobla la rodilla
var _femur_suelto: Basis    # el giro de cada hueso en descanso, visto desde su propia dirección
var _tibia_suelta: Basis


func medir(esqueleto: Skeleton3D, hueso_femur: int, hueso_tibia: int, hueso_punta: int) -> void:
	femur = hueso_femur
	tibia = hueso_tibia
	var femur_quieto := esqueleto.get_bone_global_rest(femur)
	var tibia_quieta := esqueleto.get_bone_global_rest(tibia)
	cadera = femur_quieto.origin
	rodilla = tibia_quieta.origin
	punta = esqueleto.get_bone_global_rest(hueso_punta).origin
	_femur_mide = cadera.distance_to(rodilla)
	_tibia_mide = rodilla.distance_to(punta)
	largo = _femur_mide + _tibia_mide
	var recta := (punta - cadera).normalized()
	var sale := rodilla - cadera
	_codo = (sale - recta * sale.dot(recta)).normalized()
	var normal := sale.cross(punta - rodilla).normalized()
	_femur_suelto = _ejes(sale, normal).transposed() * femur_quieto.basis
	_tibia_suelta = _ejes(punta - rodilla, normal).transposed() * tibia_quieta.basis


## Dobla la pierna hasta "meta" (en los ejes del esqueleto), o hasta donde dé. "mover" es cuánto se movió el cuerpo
## desde el descanso. La rodilla sale para el mismo lado que en el modelo original, o para el de "codo".
func doblar(mover: Transform3D, meta: Vector3, codo := _codo) -> void:
	var desde := mover * cadera
	var linea := meta - desde
	var lejos := clampf(linea.length(), absf(_femur_mide - _tibia_mide) + 0.01, largo * 0.998)
	var dir := linea.normalized()
	punta_doblada = desde + dir * lejos
	var arriba := mover.basis * codo
	arriba = (arriba - dir * arriba.dot(dir)).normalized()
	var x := (_femur_mide * _femur_mide - _tibia_mide * _tibia_mide + lejos * lejos) / (2.0 * lejos)
	var dobla := desde + dir * x + arriba * sqrt(maxf(_femur_mide * _femur_mide - x * x, 0.0))
	var normal := (dobla - desde).cross(punta_doblada - dobla).normalized()
	femur_doblado = Transform3D(_ejes(dobla - desde, normal) * _femur_suelto, desde)
	tibia_doblada = Transform3D(_ejes(punta_doblada - dobla, normal) * _tibia_suelta, dobla)


## Para qué lado sale la rodilla en el modelo original.
func codo_natural() -> Vector3:
	return _codo


static func _ejes(hacia: Vector3, normal: Vector3) -> Basis:
	var dir := hacia.normalized()
	return Basis(dir, normal, dir.cross(normal))
