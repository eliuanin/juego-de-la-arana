class_name EstrellasTecho
extends MultiMeshInstance3D
## La pieza de un nene de noche: las estrellas que brillan en la oscuridad, pegadas en el techo y en dos paredes, y una
## luna. Se ven con el terrario de la mantis de fondo cuando la cámara sale (jefes/mantis/muerte_mantis.gd).
## Peleando no están.

const BRILLA := preload("res://terrarios/estrellas_techo.gdshader")
const CUANTAS := 170
## La pieza, desde el terrario: medio ancho, alto del techo y medio largo.
const PIEZA := Vector3(150, 78, 150)
const TAMANO := Vector2(1.3, 3.6)
const TARDA := 3.5

var _brillo := ShaderMaterial.new()


func _ready() -> void:
	_brillo.shader = BRILLA
	material_override = _brillo
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _estrella()
	multimesh.instance_count = CUANTAS
	for i in CUANTAS:
		var donde: Vector3
		var plano: Basis          # el dibujo mira para adentro de la pieza
		var x := azar.randf_range(-1.0, 1.0)
		var y := azar.randf()
		if i % 3 == 0:
			donde = Vector3(x * PIEZA.x, lerpf(20.0, PIEZA.y, y), -PIEZA.z)
			plano = Basis.IDENTITY
		elif i % 6 == 1:
			donde = Vector3(-PIEZA.x, lerpf(20.0, PIEZA.y, y), x * PIEZA.z)
			plano = Basis(Vector3.UP, PI / 2.0)
		else:
			donde = Vector3(x * PIEZA.x, PIEZA.y, lerpf(-PIEZA.z, PIEZA.z * 0.3, y))
			plano = Basis(Vector3.RIGHT, PI / 2.0)
		var mide := lerpf(TAMANO.x, TAMANO.y, pow(azar.randf(), 2.0))
		multimesh.set_instance_transform(i, Transform3D(plano * Basis(Vector3.BACK, azar.randf() * TAU) * Basis.from_scale(Vector3.ONE * mide), donde))
		multimesh.set_instance_custom_data(i, Color(azar.randf(), 0, 0, 0))
	var luna := MultiMeshInstance3D.new()
	luna.multimesh = MultiMesh.new()
	luna.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	luna.multimesh.use_custom_data = true
	luna.multimesh.mesh = _luna()
	luna.multimesh.instance_count = 1
	luna.multimesh.set_instance_transform(0, Transform3D(Basis(Vector3.BACK, 0.4) * Basis.from_scale(Vector3.ONE * 9.0), Vector3(-62, 52, -PIEZA.z + 1.0)))
	luna.multimesh.set_instance_custom_data(0, Color(0.05, 0, 0, 0))
	luna.material_override = _brillo
	luna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(luna)


func prender() -> void:
	create_tween().tween_method(func(s: float) -> void: _brillo.set_shader_parameter("prendidas", s), 0.0, 1.25, TARDA)


static func _estrella() -> ArrayMesh:
	var borde := PackedVector2Array()
	for i in 10:
		borde.append(Vector2.UP.rotated(PI * i / 5.0) * (1.0 if i % 2 == 0 else 0.46))
	return _recorte(borde)


static func _luna() -> ArrayMesh:
	var borde := PackedVector2Array()
	for i in 21:
		borde.append(Vector2.from_angle(lerpf(-2.2, 2.2, i / 20.0)))
	for i in range(1, 20):
		borde.append(Vector2.from_angle(lerpf(1.75, -1.75, i / 20.0)) * 0.82 + Vector2(-0.44, 0))
	return _recorte(borde)


static func _recorte(borde: PackedVector2Array) -> ArrayMesh:
	var puntos := PackedVector3Array()
	for p in borde:
		puntos.append(Vector3(p.x, p.y, 0))
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(borde)
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return malla
