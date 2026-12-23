class_name LenguaSapo
extends Node3D
## La lengua: sale derecho hacia un punto, y vuelve a la boca. Es solo el dibujo y el recorrido;
## a quién agarra lo decide sapo.gd mirando "punta" y "antes".

const SALE := 48.0
const VUELVE := 34.0
const GROSOR := 0.48

enum Paso { GUARDADA, SALIENDO, VOLVIENDO }

var paso := Paso.GUARDADA
var punta := Vector3.ZERO
var antes := Vector3.ZERO      # dónde estaba la punta el cuadro anterior
var _hasta := Vector3.ZERO
var _tallo := MeshInstance3D.new()
var _bola := MeshInstance3D.new()


func _ready() -> void:
	top_level = true
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = GROSOR
	cilindro.bottom_radius = GROSOR * 1.25
	cilindro.height = 1.0
	cilindro.radial_segments = 12
	_tallo.mesh = cilindro
	var esfera := SphereMesh.new()
	esfera.radius = 0.95
	esfera.height = 1.6
	esfera.radial_segments = 16
	esfera.rings = 8
	_bola.mesh = esfera
	for m: MeshInstance3D in [_tallo, _bola]:
		m.set_surface_override_material(0, EstiloComic.pintura(null, Color("d8616e")))
		EstiloComic.agregar_tinta(m, 0, 2.6, 22.0)
		add_child(m)
	hide()


func tirar(boca: Vector3, hasta: Vector3) -> void:
	punta = boca
	antes = boca
	_hasta = hasta
	paso = Paso.SALIENDO
	show()


func volver() -> void:
	if paso == Paso.SALIENDO:
		paso = Paso.VOLVIENDO


func guardar() -> void:
	paso = Paso.GUARDADA
	hide()


func actualizar(delta: float, boca: Vector3) -> void:
	if paso == Paso.GUARDADA:
		return
	antes = punta
	if paso == Paso.SALIENDO:
		punta = punta.move_toward(_hasta, SALE * delta)
		if punta.is_equal_approx(_hasta):
			paso = Paso.VOLVIENDO
	else:
		punta = punta.move_toward(boca, VUELVE * delta)
		if punta.distance_to(boca) < 0.3:
			guardar()
			return
	var tramo := punta - boca
	var largo := maxf(tramo.length(), 0.05)
	var eje := tramo / largo if largo > 0.06 else Vector3.FORWARD
	var costado := eje.cross(Vector3.UP).normalized() if absf(eje.y) < 0.95 else Vector3.RIGHT
	_tallo.global_transform = Transform3D(Basis(costado, eje * largo, costado.cross(eje)), (punta + boca) / 2.0)
	_bola.global_transform = Transform3D(Basis(costado, eje, costado.cross(eje)), punta)
