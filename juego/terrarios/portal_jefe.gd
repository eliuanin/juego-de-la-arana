class_name PortalJefe
extends Node3D
## Un lugar de la cueva de los portales: el círculo que lleva a la pelea y, atrás, la estatua de su jefe.
## Mira a +Z. Dónde va cada uno lo reparte cueva.gd.

@export_file("*.tscn") var destino: String
@export var texto := ""
@export var color := Color("ff4fd8")
## Sale de terrario/fuentes/cueva/estatuas.py. Puede faltar, mientras el jefe no la tenga.
@export var estatua: PackedScene
## Cuando ya se le ganó: con qué nombre está en Progreso ("sapo") y su estatua rota, que sale del mismo lugar.
@export var jefe := ""
@export var rota: PackedScene

## Cuánto más atrás que el círculo está el centro del pedestal.
const ATRAS := 5.6
## La luz del color del jefe, que sale del portal y alumbra la estatua de abajo.
const LUZ := 2.6
const LUZ_ALCANCE := 11.0
## La estatua de un jefe vencido queda sin brillo en los ojos y con menos luz. El portal sigue andando.
const LUZ_VENCIDO := 1.3

var circulo := Circulo.new()
var figura: Node3D


func _ready() -> void:
	circulo.name = "Circulo"
	circulo.destino = destino
	circulo.texto = texto
	circulo.color = color
	add_child(circulo)
	var vencido := jefe != "" and Progreso.vencido(jefe)
	var cual := rota if vencido and rota else estatua
	figura = cual.instantiate() if cual else Node3D.new()
	figura.name = "Estatua"
	figura.position.z = -ATRAS
	EstiloMundo.vestir(figura)
	_pintar_ojos(vencido)
	add_child(figura)
	var luz := OmniLight3D.new()
	luz.light_color = color.lerp(Color.WHITE, 0.25)
	luz.light_energy = LUZ_VENCIDO if vencido else LUZ
	luz.omni_range = LUZ_ALCANCE
	luz.position = Vector3(0, 1.6, 0.4)
	add_child(luz)


## Los ojos de la estatua brillan del color de su portal, y se apagan al vencer al jefe.
func _pintar_ojos(vencido: bool) -> void:
	var brillo := StandardMaterial3D.new()
	brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brillo.albedo_color = color.lerp(Color.WHITE, 0.35)
	var ojos: Material = EstiloMundo.material("grieta") if vencido else brillo
	for malla: MeshInstance3D in figura.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			var original := malla.mesh.surface_get_material(i)
			if original and original.resource_name == "ojos":
				malla.set_surface_override_material(i, ojos)
