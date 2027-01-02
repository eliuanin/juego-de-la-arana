class_name PortalJefe
extends Node3D
## Un lugar de la cueva de los portales: la estatua de un jefe y, adelante, dónde se para la araña para desafiarlo (desafio.gd).
## Mira a +Z. Dónde va cada uno lo reparte cueva.gd.

@export_file("*.tscn") var destino: String
## A quién se desafía, como se lee después de "desafiar": "al sapo", "a Kiyohime".
@export var texto := ""
@export var color := Color("ff4fd8")
## Sale de terrario/fuentes/cueva/estatuas.py. Puede faltar, mientras el jefe no la tenga.
@export var estatua: PackedScene
## Cuando ya se le ganó: con qué nombre está en Progreso ("sapo") y su estatua rota, que sale del mismo lugar.
@export var jefe := ""
@export var rota: PackedScene
## Dónde va su luz. Se cambia si la figura llega tan adelante que la luz le queda encima y la tiñe entera.
@export var luz_en := Vector3(1.2, 4.0, -1.7)

## Cuánto más atrás que el lugar de la araña está el centro del pedestal.
const ATRAS := 5.6
## La luz del color del jefe, adelante y arriba de la estatua: más cerca del piso deja un disco pintado que parece un portal.
const LUZ := 2.6
const LUZ_ALCANCE := 11.0
## La estatua de un jefe vencido queda sin brillo en los ojos y con menos luz. Se lo puede desafiar igual.
const LUZ_VENCIDO := 1.3
## La del jefe que toca pelear ahora, que además tiene su aura (aura_jefe.gd).
const LUZ_TOCA := 4.2

var desafio := Desafio.new()
var figura: Node3D
var aura: AuraJefe             # solo la del jefe que toca


func _ready() -> void:
	var vencido := jefe != "" and Progreso.vencido(jefe)
	var cual := rota if vencido and rota else estatua
	figura = cual.instantiate() if cual else Node3D.new()
	figura.name = "Estatua"
	figura.position.z = -ATRAS
	EstiloMundo.vestir(figura)
	pintar_ojos(figura, EstiloMundo.material("grieta") if vencido else brillo(color))
	add_child(figura)
	var luz := OmniLight3D.new()
	luz.light_color = color.lerp(Color.WHITE, 0.25)
	var toca := jefe != "" and Progreso.toca() == jefe
	luz.light_energy = LUZ_VENCIDO if vencido else (LUZ_TOCA if toca else LUZ)
	luz.omni_range = LUZ_ALCANCE
	luz.position = luz_en
	add_child(luz)
	desafio.name = "Desafio"
	desafio.destino = destino
	desafio.a_quien = texto
	desafio.color = color
	desafio.figura = figura
	desafio.luz = luz
	if toca:
		aura = AuraJefe.new()
		aura.name = "Aura"
		aura.color = color
		aura.figura = figura
		add_child(aura)
		desafio.aura = aura
	add_child(desafio)


## Los ojos de la estatua brillan del color de su jefe, y se apagan al vencerlo.
static func brillo(tono: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = tono.lerp(Color.WHITE, 0.35)
	return m


static func pintar_ojos(en: Node3D, ojos: Material) -> void:
	for malla: MeshInstance3D in en.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			var original := malla.mesh.surface_get_material(i)
			if original and original.resource_name == "ojos":
				malla.set_surface_override_material(i, ojos)
