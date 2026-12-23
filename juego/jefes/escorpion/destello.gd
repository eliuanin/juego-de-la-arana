extends MeshInstance3D
## La estrella que brilla en el arma justo antes del golpe. El color dice si se puede desviar.

var _material := StandardMaterial3D.new()


func _init() -> void:
	var v := PackedVector3Array()
	var borde := PackedVector3Array()
	for i in 8:
		borde.append(Vector3(cos(TAU * i / 8), sin(TAU * i / 8), 0) * (0.95 if i % 2 == 0 else 0.17))
	for i in 8:
		v.append_array([Vector3.ZERO, borde[(i + 1) % 8], borde[i]])
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = v
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	mesh = malla
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_material.billboard_keep_scale = true
	_material.no_depth_test = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.render_priority = 9
	material_override = _material
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


## avance: de 0 a 1. Fuera de eso no se ve.
func mostrar(lugar: Vector3, color: Color, avance: float) -> void:
	visible = avance > 0.0 and avance < 1.0
	if visible:
		global_position = lugar
		_material.albedo_color = color
		scale = Vector3.ONE * maxf(sin(avance * PI), 0.05)
