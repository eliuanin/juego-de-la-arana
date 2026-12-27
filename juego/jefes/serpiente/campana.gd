class_name CampanaKiyohime
extends Node3D
## La campana de cobre que Kiyohime abraza: la pantalla caída de su lámpara. Viste campana.glb y le pone su choque.

const TINTA := 2.4
const RADIO := 2.1
const ALTO := 7.0


func _ready() -> void:
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		malla.material_override = EstiloComic.pintura((malla.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
		EstiloComic.agregar_tinta(malla, 0, TINTA, 14.0)
	var choque := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = RADIO
	forma.height = ALTO
	choque.shape = forma
	choque.position.y = ALTO / 2.0
	var cuerpo := StaticBody3D.new()
	cuerpo.add_child(choque)
	add_child(cuerpo)
