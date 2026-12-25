class_name PortalJefe
extends Node3D
## Un lugar de la cueva de los portales: el círculo que lleva a la pelea y, atrás, la estatua de su jefe.
## Mira a +Z. Dónde va cada uno lo reparte cueva.gd.

@export_file("*.tscn") var destino: String
@export var texto := ""
@export var color := Color("ff4fd8")
## Sale de terrario/fuentes/cueva/estatuas.py.
@export var estatua: PackedScene

## Cuánto más atrás que el círculo está el centro del pedestal.
const ATRAS := 5.6
## La luz del color del jefe, que sale del portal y alumbra la estatua de abajo.
const LUZ := 2.6
const LUZ_ALCANCE := 11.0

var circulo := Circulo.new()
var figura: Node3D


func _ready() -> void:
	circulo.name = "Circulo"
	circulo.destino = destino
	circulo.texto = texto
	circulo.color = color
	add_child(circulo)
	figura = estatua.instantiate()
	figura.name = "Estatua"
	figura.position.z = -ATRAS
	EstiloMundo.vestir(figura)
	_encender_ojos()
	add_child(figura)
	var luz := OmniLight3D.new()
	luz.light_color = color.lerp(Color.WHITE, 0.25)
	luz.light_energy = LUZ
	luz.omni_range = LUZ_ALCANCE
	luz.position = Vector3(0, 1.6, 0.4)
	add_child(luz)


## Los ojos de la estatua brillan del color de su portal.
func _encender_ojos() -> void:
	var brillo := StandardMaterial3D.new()
	brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brillo.albedo_color = color.lerp(Color.WHITE, 0.35)
	for malla: MeshInstance3D in figura.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			var original := malla.mesh.surface_get_material(i)
			if original and original.resource_name == "ojos":
				malla.set_surface_override_material(i, brillo)
