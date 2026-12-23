extends Node3D
## Terrario base: le pone el estilo cómic al modelo y esconde el vidrio que queda entre la cámara y la araña.

## vidrio -> hacia dónde mira. Si la cámara está de ese lado, se esconde.
const LADOS := {
	"vidrio_fondo": Vector3(0, 0, -5), "vidrio_izquierda": Vector3(-8, 0, 0), "vidrio_derecha": Vector3(8, 0, 0),
	"vidrio_frente_bajo": Vector3(0, 0, 5), "puerta_izquierda": Vector3(0, 0, 5), "puerta_derecha": Vector3(0, 0, 5),
	"tapa": Vector3(0, 6.6, 0),
}

## La cámara nunca pierde de vista a este nodo: la madera que lo tape se abre.
@export var protagonista: Node3D

var _marco: Array[ShaderMaterial] = []

@onready var modelo: Node3D = $Modelo


func _ready() -> void:
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		_pintar(malla)


func _pintar(malla: MeshInstance3D) -> void:
	for i in malla.mesh.get_surface_count():
		var original := malla.mesh.surface_get_material(i) as BaseMaterial3D
		var nombre := original.resource_name
		if nombre == "vidrio" or nombre == "malla":
			var m := original.duplicate() as BaseMaterial3D
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			malla.set_surface_override_material(i, m)
			continue
		var pintado := Estilo.comic(nombre, original.albedo_texture)
		malla.set_surface_override_material(i, pintado)
		if malla.name == &"marco":
			pintado.shader = preload("res://shaders/comic_hueco.gdshader")
			_marco.append(pintado)
		if Estilo.RECETAS.has(nombre):
			var borde := MeshInstance3D.new()
			borde.mesh = Estilo.malla_para_tinta(malla.mesh, i)
			borde.material_override = Estilo.tinta(Estilo.RECETAS[nombre][2], 14.0)
			borde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			malla.add_child(borde)
			if malla.name == &"marco":
				borde.material_override.shader = preload("res://shaders/tinta_hueco.gdshader")
				_marco.append(borde.material_override)
	# solo el suelo da sombra: la del marco cruzaba el piso y molestaba
	if malla.name != &"suelo":
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	for nombre: String in LADOS:
		var pieza := modelo.find_child(nombre, true, false) as Node3D
		var lado: Vector3 = LADOS[nombre]
		pieza.visible = camara.global_position.dot(lado.normalized()) < lado.length() - 0.2
	if protagonista:
		var p := protagonista.global_position + Vector3.UP * 0.9
		for m in _marco:
			m.set_shader_parameter("hueco", Vector4(p.x, p.y, p.z, 2.0))
