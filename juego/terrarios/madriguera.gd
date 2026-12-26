class_name Madriguera
extends Node3D
## La cuevita del terrario de la araña: entrando está el portal a la sala de los portales (cueva.tscn).
## La boca mira a +Z. Si la araña vuelve de la sala, aparece saliendo de acá.

const MODELO := preload("res://terrarios/cueva/madriguera.glb")
## Dónde aparece al volver, y desde dónde la mira la cámara: de adentro para afuera.
const SALE := Vector3(0, 0, 6.0)
const ALTURA_CAMARA := 24.0
## Adentro y pegado a la boca no se trepa: caminando se entra derecho. Si no, la araña se subía a la pared del fondo
## antes de que el portal se llenara. Lo de afuera se trepa como cualquier piedra.
const BOCA := AABB(Vector3(-3.4, -1, -3), Vector3(6.8, 3.4, 8.3))
const TUNEL := AABB(Vector3(-2.5, -1, -2.6), Vector3(5.0, 4.7, 5.4))
## Lo macizo, sin los hilos ni las piedras sueltas: si no, se pondría translúcida con la araña trepada a un costado.
const PIEDRA := AABB(Vector3(-4.7, 0, -3.1), Vector3(9.4, 4.6, 6.0))

@export var arana: Arana
@export var camara: CamaraArana
@export var terrario: Terrario

var _pieza := Arena.Pieza.new()
var _en_la_boca := false


func _ready() -> void:
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	add_child(modelo)
	_pieza.nodo = modelo
	_pieza.caja = PIEDRA
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		_pieza.mallas.append(malla)
		_pieza.sombras.append(malla.cast_shadow)
		_pieza.capas.append(malla.layers)
	if Circulo.vengo_de == "Cueva":
		arana.colocar(to_global(SALE))
		camara.giro_inicial = rad_to_deg(global_rotation.y) + 180.0
		camara.altura_inicial = ALTURA_CAMARA
		arana.rotation.y = global_rotation.y
	Circulo.vengo_de = ""


func _physics_process(_delta: float) -> void:
	var ahi := BOCA.has_point(to_local(arana.global_position))
	if ahi != _en_la_boca:
		_en_la_boca = ahi
		arana.trepa_caminando = not ahi
	if arana.pegada and TUNEL.has_point(to_local(arana.lugar_trepada())):
		arana.soltarse()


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
