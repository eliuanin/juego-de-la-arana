class_name BrilloOjos
extends Node3D
## El resplandor de los ojos de la mantis: uno en cada ojo, por encima de la neblina.

var modelo: ModeloMantis
var _brillos: Array[MeshInstance3D] = []


func _init(de: ModeloMantis, color: Color) -> void:
	modelo = de
	var degrade := GradientTexture2D.new()
	degrade.fill = GradientTexture2D.FILL_RADIAL
	degrade.fill_from = Vector2(0.5, 0.5)
	degrade.fill_to = Vector2(1.0, 0.5)
	degrade.gradient = Gradient.new()
	degrade.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	degrade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0)])
	for lado in 2:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = degrade
		m.albedo_color = color
		m.render_priority = 4
		m.disable_fog = true
		var b := MeshInstance3D.new()
		b.mesh = QuadMesh.new()
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		_brillos.append(b)


## De 0 a 1, cuánto brillan. "t" es para que latan.
func mover(cuanto: float, t: float) -> void:
	var late := 1.0 + 0.10 * sin(t * 5.0)
	for i in 2:
		_brillos[i].visible = cuanto > 0.02
		_brillos[i].global_position = modelo.lugar_ojo(i) + modelo.global_basis.z.normalized() * 0.12
		_brillos[i].scale = Vector3(1.5 * late, 1.0 * late, 1.0) * maxf(cuanto, 0.02)
