class_name Dormitorio
extends Node3D
## El cuarto donde está la pecera del escorpión, a escala: 1 unidad son 2 cm. Es solo fondo: sin choques, sin
## luces y sin sombras. La luz de la noche ya viene pintada en las texturas, así casi no pesa en el navegador.
## Se rehace con terrario/fuentes/dormitorio (Blender); no editar el modelo ni las texturas a mano.

const TINTA := preload("res://estilo/tinta.gdshader")
const CAJA := preload("res://terrarios/dormitorio/caja.png")
const COSAS := preload("res://terrarios/dormitorio/cosas.png")
## Lo que se ve por la ventana: el desierto con la luna.
const PAISAJE := preload("res://terrarios/escorpion/fondo.png")
## Borde de tinta de los muebles. El de los personajes es más grueso, para que se despeguen del fondo.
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
