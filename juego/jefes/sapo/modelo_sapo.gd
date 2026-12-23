extends Node3D
## El cuerpo que se ve: viste el .glb al estilo del juego y lo deja respirando. No sabe nada de pelear.
## Para cambiar el aspecto se reemplaza sapo.glb, mientras conserve los nombres de los materiales.

const REPOSO := "reposo"
const TINTA := {"piel": 3.2, "tambor": 2.6, "adornos": 2.0, "ojos": 2.0}

var animacion: AnimationPlayer


func _ready() -> void:
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	animacion = find_children("*", "AnimationPlayer", true, false)[0]
	animacion.get_animation(REPOSO).loop_mode = Animation.LOOP_LINEAR
	animacion.play(REPOSO)


func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	malla.material_override = EstiloComic.pintura(original.albedo_texture)
	EstiloComic.agregar_tinta_animada(malla, TINTA.get(original.resource_name, 2.5), 8.0)
