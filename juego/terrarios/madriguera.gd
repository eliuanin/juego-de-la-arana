class_name Madriguera
extends Node3D
## La cuevita del terrario de la araña: entrando está el portal a la sala de los portales (cueva.tscn).
## La boca mira a +Z. Si la araña vuelve de la sala, aparece saliendo de acá.

const MODELO := preload("res://terrarios/cueva/madriguera.glb")
## Dónde aparece al volver, y desde dónde la mira la cámara: de adentro para afuera.
const SALE := Vector3(0, 0, 6.0)
const ALTURA_CAMARA := 24.0

@export var arana: Arana
@export var camara: CamaraArana
@export var terrario: Terrario

var _pieza := Arena.Pieza.new()


func _ready() -> void:
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	add_child(modelo)
	_pieza.nodo = modelo
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var caja := modelo.global_transform.affine_inverse() * malla.global_transform * malla.get_aabb()
		_pieza.caja = _pieza.caja.merge(caja) if _pieza.mallas else caja
		_pieza.mallas.append(malla)
		_pieza.sombras.append(malla.cast_shadow)
		_pieza.capas.append(malla.layers)
	if Circulo.vengo_de == "Cueva":
		arana.colocar(to_global(SALE))
		camara.giro_inicial = rad_to_deg(global_rotation.y) + 180.0
		camara.altura_inicial = ALTURA_CAMARA
		arana.rotation.y = global_rotation.y
	Circulo.vengo_de = ""


## Si queda entre la cámara y la araña (o la araña está adentro), se pone translúcida.
func _process(delta: float) -> void:
	var ojo := get_viewport().get_camera_3d()
	if not ojo:
		return
	var desde := _pieza.nodo.to_local(ojo.global_position)
	var hasta := _pieza.nodo.to_local(arana.global_position + Vector3.UP)
	_pieza.esconder(_pieza.con_camara(ojo.global_position) or _pieza.caja.intersects_segment(desde, hasta) != null)
	if _pieza.escondida or _pieza.velada:
		_pieza.velar(Terrario.VELO, 1.0 - exp(-Terrario.VELO_RAPIDEZ * delta), ojo.global_position, terrario)
