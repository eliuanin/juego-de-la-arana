class_name ModeloKuroyama
extends Node3D
## El cuerpo que se ve de Kuroyama, el escarabajo luchador de sumo: viste kuroyama.glb al estilo del juego y pasa sus
## animaciones. No sabe nada de pelear. El modelo y los movimientos se hacen en jefes/kuroyama/fuentes.

const TINTA := 2.4
const TINTA_LEJOS := 14.0
## La laca brilla con una mancha dura; la tela y el pelo, nada.
const BRILLO := {"cuerpo": 0.5, "elitros": 0.4, "gunbai": 0.35, "vientre": 0.12}
const BRILLO_CORTE := 0.93
const MEZCLA := 0.25
## Con el delantal puesto, los papeles del cordón se achican para no tapar el bordado.
const PAPELES := 5
const PAPEL_CHICO := 0.55

## El delantal bordado es solo para la entrada. Para pelear van los flecos.
var de_gala := false:
	set(valor):
		de_gala = valor
		_mudar()

var _mallas := {}

@onready var animador: AnimationPlayer = find_children("*", "AnimationPlayer", true, false)[0]
@onready var esqueleto: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]


func _ready() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture, Color.WHITE, BRILLO.get(String(m.name), 0.0), BRILLO_CORTE)
		_mallas[String(m.name)] = [m]
		if m.name != "ojos":
			EstiloComic.agregar_tinta_animada(m, TINTA, TINTA_LEJOS)
			_mallas[String(m.name)].append(m.get_parent().get_node(m.name + "_tinta"))
	animador.get_animation("reposo").loop_mode = Animation.LOOP_LINEAR
	animador.animation_finished.connect(func(_cual: StringName) -> void: animador.play("reposo", MEZCLA))
	animador.play("reposo")
	_mudar()


func gesto(nombre: String) -> void:
	animador.play(nombre, MEZCLA)


func malla(nombre: String) -> MeshInstance3D:
	return _mallas[nombre][0]


func _mudar() -> void:
	if _mallas.is_empty():
		return
	for m: MeshInstance3D in _mallas["delantal"]:
		m.visible = de_gala
	for m: MeshInstance3D in _mallas["flecos"]:
		m.visible = not de_gala
	for i in PAPELES:
		esqueleto.set_bone_pose_scale(esqueleto.find_bone("papel%da" % (i + 1)), Vector3.ONE * (PAPEL_CHICO if de_gala else 1.0))
