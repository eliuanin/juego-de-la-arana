class_name Envenenado
extends CPUParticles3D
## Las burbujas verdes que larga un envenenado mientras le queda veneno. Es solo dibujo: el daño lo lleva vida.gd.

const VERDE := Color("7fdc1f")
const TINTA := Color("1b1218")

var _vida: Vida


## Se las pone a quien es dueño de esa zona. Si ya las tiene, siguen las mismas.
static func mostrar(zona: ZonaGolpeable) -> void:
	for n in zona.get_children():
		if n is Envenenado:
			return
	var e := Envenenado.new()
	e._vida = zona.vida
	zona.add_child(e)
	var forma := zona.find_children("*", "CollisionShape3D", true, false)
	if forma:
		e.position = (forma[0] as Node3D).position


func _init() -> void:
	var bola := SphereMesh.new()
	bola.radius = 0.11
	bola.height = 0.22
	bola.radial_segments = 10
	bola.rings = 5
	bola.material = _color(VERDE, false)
	# el borde de tinta: la misma bola, apenas más grande y dada vuelta
	var borde := _color(TINTA, true)
	bola.material.next_pass = borde
	mesh = bola
	amount = 26
	lifetime = 1.0
	local_coords = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emission_sphere_radius = 0.9
	direction = Vector3.UP
	spread = 25.0
	gravity = Vector3(0, 0.8, 0)
	initial_velocity_min = 0.5
	initial_velocity_max = 1.4
	scale_amount_min = 0.5
	scale_amount_max = 1.5
	var tamano := Curve.new()
	tamano.add_point(Vector2(0.0, 0.2))
	tamano.add_point(Vector2(0.25, 1.0))
	tamano.add_point(Vector2(0.8, 0.8))
	tamano.add_point(Vector2(1.0, 0.0))
	scale_amount_curve = tamano
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	if emitting and (not is_instance_valid(_vida) or _vida.veneno <= 0.0 or _vida.actual <= 0.0):
		emitting = false
		get_tree().create_timer(lifetime).timeout.connect(queue_free)


static func _color(color: Color, dado_vuelta: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if dado_vuelta:
		m.cull_mode = BaseMaterial3D.CULL_FRONT
		m.grow = true
		m.grow_amount = 0.03
	return m
