extends MeshInstance3D
## Mesa donde apoya el terrario.


func _ready() -> void:
	material_override = EstiloComic.pintura(null, Color("7d6470"))
