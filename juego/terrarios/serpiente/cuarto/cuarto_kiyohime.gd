class_name CuartoKiyohime
extends Node3D
## El estudio donde está la pecera de Kiyohime, a escala: 1 unidad son 2 cm. Es solo fondo: sin choques, sin luces y sin
## sombras. La luz de la noche ya viene pintada en las texturas, como en el dormitorio del escorpión.
## Se rehace con terrario/fuentes/serpiente/cuarto.py (Blender); no editar el modelo ni las texturas a mano.

const TINTA := preload("res://estilo/tinta.gdshader")
const CAJA := preload("res://terrarios/serpiente/cuarto/caja.png")
const COSAS := preload("res://terrarios/serpiente/cuarto/cosas.png")
## Lo que se ve por la ventana: los tejados, la luna y el campanario de un templo.
const PAISAJE := preload("res://terrarios/serpiente/cuarto/paisaje.png")
const GROSOR := 2.2


func _ready() -> void:
	# las paredes se ven solo desde adentro del cuarto: con la cámara lejos no tapan
	_vestir("Caja", CAJA)
	_vestir("Paisaje", PAISAJE)
	var borde := ShaderMaterial.new()
	borde.shader = TINTA
	borde.set_shader_parameter("grosor", GROSOR)
	_vestir("Cosas", COSAS).next_pass = borde


func _vestir(nombre: String, textura: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = textura
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var malla: MeshInstance3D = $Modelo.find_child(nombre, true, false)
	malla.set_surface_override_material(0, m)
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
