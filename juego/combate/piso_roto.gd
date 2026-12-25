class_name PisoRoto
extends Node3D
## Un golpe fuerte de un jefe contra el piso: parece que lo rompe, pero es solo dibujo. Queda una marca pintada, plana,
## que se borra a los pocos segundos, y saltan cascotes y polvo que no chocan con nada. El terreno no cambia.
## Sirve para cualquier jefe: PisoRoto.golpear(get_parent(), donde, radio). El color sale de lo que haya abajo.

## Cuánto queda la marca entera y cuánto tarda en borrarse.
const QUEDA := 5.0
const SE_BORRA := 2.0
## Cuántas puede haber: con una más, se va la más vieja.
const MAXIMO := 10
## Apenas arriba del piso, y por debajo de los avisos de los ataques.
const ALTURA := 0.035
## Si el piso se aparta más que esto adentro de la marca (un escalón, una loma), no entra.
const DESNIVEL := 0.12
const DIBUJOS := 4
const TINTA := Color(0.024, 0.02, 0.039)

## Por cada suelo: el pozo y las grietas, el canto iluminado, los cascotes (claro y oscuro) y el polvo.
const SUELOS := {
	&"arena": {"hondo": Color("3a241b"), "canto": Color("e0bb84"), "claro": Color("cca063"), "oscuro": Color("8a6540"), "polvo": Color("d3b27c")},
	&"tierra": {"hondo": Color("24170f"), "canto": Color("9a7650"), "claro": Color("80603f"), "oscuro": Color("4c3724"), "polvo": Color("9c8262")},
	&"musgo": {"hondo": Color("1c140e"), "canto": Color("7f9450"), "claro": Color("5f7a37"), "oscuro": Color("54402c"), "polvo": Color("8d7d5d")},
	&"grava": {"hondo": Color("2b2824"), "canto": Color("c9c2ad"), "claro": Color("a9a18c"), "oscuro": Color("6d6759"), "polvo": Color("b8b09b")},
	&"tatami": {"hondo": Color("1d1611"), "canto": Color("d8c98c"), "claro": Color("b9a868"), "oscuro": Color("6b4430"), "polvo": Color("c9bd92")},
	&"piedra": {"hondo": Color("26222a"), "canto": Color("b0a99f"), "claro": Color("928a80"), "oscuro": Color("5d5650"), "polvo": Color("a39b90")},
	&"agua": {"hondo": Color("12303a"), "canto": Color("c4ece6"), "claro": Color("8cc9cc"), "oscuro": Color("3f8a96"), "polvo": Color("c4ece6")},
}

static var _marcas: Array[PisoRoto] = []
static var _dibujos := {}      # las grietas de cada suelo, hechas una sola vez
static var _materiales := {}
static var _coronas := {}
static var _cascote: BoxMesh
static var _nube: SphereMesh

var _marca: MeshInstance3D
var _pintura: StandardMaterial3D


## "radio" es hasta dónde llegan las grietas. "revienta" suma las púas de tierra que saltan: false si el ataque ya
## tiene su propia explosión.
static func golpear(en: Node, punto: Vector3, radio: float, revienta := true) -> PisoRoto:
	if not en is Node3D or not en.is_inside_tree():
		return null
	var espacio := (en as Node3D).get_world_3d().direct_space_state
	var abajo := _bajo(espacio, punto + Vector3.UP * 1.5)
	if abajo.is_empty():
		return null
	var suelo := &"piedra"
	var terrario := en.get_tree().get_first_node_in_group("terrario") as Terrario
	if terrario and not String((abajo.collider as Node).name).begins_with("Saliente"):
		suelo = terrario.suelo_en(abajo.position)
	var p := PisoRoto.new()
	en.add_child(p)
	p.global_position = abajo.position
	if suelo != &"agua":
		var entra := _lo_que_entra(espacio, abajo.position, radio)
		if entra > 0.0:
			p._marcar(suelo, entra)
	p._saltar(suelo, radio)
	if revienta:
		p._reventar(suelo, radio)
	var vive := p.create_tween()
	vive.tween_interval(QUEDA if p._marca else 1.5)
	if p._marca:
		vive.tween_property(p._pintura, "albedo_color:a", 0.0, SE_BORRA)
	vive.tween_callback(p.queue_free)
	return p


## Cuántas marcas se ven ahora.
static func cuantas() -> int:
	return _marcas.size()


func _exit_tree() -> void:
	_marcas.erase(self)


static func _bajo(espacio: PhysicsDirectSpaceState3D, desde: Vector3) -> Dictionary:
	return espacio.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + Vector3.DOWN * 9.0, 1))


## La marca es plana: si no entra entera se achica, y si tampoco, no hay marca.
static func _lo_que_entra(espacio: PhysicsDirectSpaceState3D, centro: Vector3, radio: float) -> float:
	for parte: float in [1.0, 0.6]:
		var bien := true
		for i in 6:
			var al_lado := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0) * radio * parte * 0.85
			var r := _bajo(espacio, centro + al_lado + Vector3.UP * 0.8)
			if r.is_empty() or absf(r.position.y - centro.y) > DESNIVEL:
				bien = false
				break
		if bien:
			return radio * parte
	return 0.0


# ---- la marca

func _marcar(suelo: StringName, radio: float) -> void:
	while _marcas.size() >= MAXIMO:
		var vieja: PisoRoto = _marcas.pop_front()
		if is_instance_valid(vieja):
			vieja.queue_free()
	_marcas.append(self)
	_pintura = StandardMaterial3D.new()
	_pintura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pintura.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pintura.vertex_color_use_as_albedo = true
	_pintura.vertex_color_is_srgb = true
	_pintura.render_priority = -1
	_marca = MeshInstance3D.new()
	_marca.mesh = _dibujo(suelo, randi() % DIBUJOS)
	_marca.material_override = _pintura
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marca.position.y = ALTURA + 0.002 * (_marcas.size() % MAXIMO)
	_marca.rotation.y = randf() * TAU
	_marca.scale = Vector3(radio, 1.0, radio) * 0.35
	add_child(_marca)
	create_tween().tween_property(_marca, "scale", Vector3(radio, 1.0, radio), 0.09).set_ease(Tween.EASE_OUT)


## Grietas que salen del centro y se abren en dos, con pedazos de aro que las unen: así parece que el piso se partió en
## placas. Cada trazo lleva al lado su canto claro, que es lo que lo hace ver hondo. Mide 1 de radio.
static func _dibujo(suelo: StringName, cual: int) -> ArrayMesh:
	var clave := "%s_%d" % [suelo, cual]
	if _dibujos.has(clave):
		return _dibujos[clave]
	var s: Dictionary = SUELOS[suelo]
	var azar := RandomNumberGenerator.new()
	azar.seed = 40 + cual
	var trazos: Array[Array] = []   # [desde, hasta, ancho al empezar, ancho al terminar]
	var rayos := 8
	var medios: Array[Vector2] = []
	for i in rayos:
		var g := TAU * (i + azar.randf_range(-0.28, 0.28)) / rayos
		var largo := azar.randf_range(0.72, 1.0)
		var p := Vector2.from_angle(g) * 0.12
		var ancho := azar.randf_range(0.080, 0.115)
		for tramo in 4:
			var fin := Vector2.from_angle(g + azar.randf_range(-0.20, 0.20)) * lerpf(0.12, largo, (tramo + 1) / 4.0)
			var ancho_fin := ancho * (0.68 if tramo < 3 else 0.0)
			trazos.append([p, fin, ancho, ancho_fin])
			if tramo == 1:
				medios.append(fin)
			elif tramo == 2 and azar.randf() < 0.7:
				var rama := (fin - p).normalized().rotated(azar.randf_range(0.6, 1.0) * (1.0 if azar.randf() < 0.5 else -1.0))
				trazos.append([p, p + rama * azar.randf_range(0.14, 0.24), ancho * 0.7, 0.0])
			p = fin
			ancho = ancho_fin
	for i in rayos:
		if azar.randf() < 0.72:
			var a := medios[i]
			var b := medios[(i + 1) % rayos]
			var quiebre := (a + b) * 0.5 * azar.randf_range(0.92, 1.18)
			trazos.append([a, quiebre, 0.044, 0.030])
			trazos.append([quiebre, b, 0.030, 0.044])
	var pozo := PackedVector2Array()
	for i in 14:
		pozo.append(Vector2.from_angle(TAU * i / 14.0) * (azar.randf_range(0.24, 0.30) if i % 2 else azar.randf_range(0.14, 0.19)))
	var puntos := PackedVector3Array()
	var colores := PackedColorArray()
	var corrido := Vector2(0.022, 0.030)
	for capa: Array in [[corrido, Color(s.canto, 0.85)], [Vector2.ZERO, s.hondo]]:
		for t: Array in trazos:
			var fino: Vector2 = (t[1] - t[0]).orthogonal().normalized()
			var c := [t[0] - fino * t[2] * 0.5, t[0] + fino * t[2] * 0.5, t[1] - fino * t[3] * 0.5, t[1] + fino * t[3] * 0.5]
			for k: int in [0, 1, 2, 1, 3, 2]:
				_punto(puntos, colores, c[k] + capa[0], capa[1])
		_abanico(puntos, colores, pozo, 1.0, capa[0], capa[1])
	_abanico(puntos, colores, pozo, 0.6, -corrido * 0.5, (s.hondo as Color).darkened(0.5))
	_dibujos[clave] = _malla(puntos, colores)
	return _dibujos[clave]


static func _abanico(puntos: PackedVector3Array, colores: PackedColorArray, borde: PackedVector2Array, parte: float, corrido: Vector2, color: Color) -> void:
	for i in borde.size():
		_punto(puntos, colores, corrido, color)
		_punto(puntos, colores, borde[i] * parte + corrido, color)
		_punto(puntos, colores, borde[(i + 1) % borde.size()] * parte + corrido, color)


static func _punto(puntos: PackedVector3Array, colores: PackedColorArray, p: Vector2, color: Color) -> void:
	puntos.append(Vector3(p.x, 0.0, p.y))
	colores.append(color)


static func _malla(puntos: PackedVector3Array, colores: PackedColorArray) -> ArrayMesh:
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_COLOR] = colores
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return m


# ---- lo que salta

## Cascotes con borde de tinta y nubes de polvo. No chocan: al caer se pierden abajo del piso.
func _saltar(suelo: StringName, radio: float) -> void:
	var s: Dictionary = SUELOS[suelo]
	var fuerza := sqrt(radio)
	if not _cascote:
		_cascote = BoxMesh.new()
		_cascote.size = Vector3(1.0, 0.7, 0.85)
		_nube = SphereMesh.new()
		_nube.radius = 0.5
		_nube.height = 1.0
		_nube.radial_segments = 10
		_nube.rings = 5
	var piedras := _particulas(_cascote, _material(true), int(12 + 6 * radio), 0.95)
	var tonos := Gradient.new()
	tonos.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tonos.offsets = [0.0, 0.55]
	tonos.colors = [s.claro, s.oscuro]
	piedras.color_initial_ramp = tonos
	piedras.emission_sphere_radius = radio * 0.25
	piedras.spread = 42.0
	piedras.initial_velocity_min = 3.2 * fuerza
	piedras.initial_velocity_max = 7.0 * fuerza
	piedras.gravity = Vector3.DOWN * 17.0
	piedras.particle_flag_rotate_y = true
	piedras.angle_max = 360.0
	piedras.angular_velocity_min = -400.0
	piedras.angular_velocity_max = 400.0
	piedras.scale_amount_min = 0.12 * fuerza
	piedras.scale_amount_max = 0.27 * fuerza
	var achica := Curve.new()  # se achican antes de desaparecer
	achica.add_point(Vector2(0.0, 1.0))
	achica.add_point(Vector2(0.65, 1.0))
	achica.add_point(Vector2(1.0, 0.0))
	piedras.scale_amount_curve = achica
	piedras.emitting = true  # al final: las piezas salen en el momento, con lo que tenga puesto
	var polvo := _particulas(_nube, _material(false), int(8 + 3 * radio), 0.8)
	polvo.color = Color(s.polvo, 0.62)
	polvo.emission_sphere_radius = radio * 0.45
	polvo.direction = Vector3.UP
	polvo.spread = 80.0
	polvo.initial_velocity_min = 1.0 * fuerza
	polvo.initial_velocity_max = 2.6 * fuerza
	polvo.damping_min = 2.0
	polvo.damping_max = 3.5
	polvo.gravity = Vector3.UP * 0.6
	polvo.scale_amount_min = 0.35 * fuerza
	polvo.scale_amount_max = 0.8 * fuerza
	var crece := Curve.new()
	crece.add_point(Vector2(0.0, 0.35))
	crece.add_point(Vector2(0.3, 1.0))
	crece.add_point(Vector2(1.0, 0.0))
	polvo.scale_amount_curve = crece
	polvo.emitting = true


func _particulas(malla: Mesh, material: Material, cuantas: int, viven: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = malla
	p.material_override = material
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = cuantas
	p.lifetime = viven
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.direction = Vector3.UP
	p.position.y = 0.1
	p.emitting = false
	add_child(p)
	p.finished.connect(p.queue_free)
	return p


static func _material(con_tinta: bool) -> StandardMaterial3D:
	if _materiales.has(con_tinta):
		return _materiales[con_tinta]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	if con_tinta:
		var borde := StandardMaterial3D.new()
		borde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		borde.albedo_color = TINTA
		borde.cull_mode = BaseMaterial3D.CULL_FRONT
		borde.grow = true
		borde.grow_amount = 0.16
		m.next_pass = borde
	else:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materiales[con_tinta] = m
	return m


## La explosión: una corona de púas de tierra que sube de golpe y se cae.
func _reventar(suelo: StringName, radio: float) -> void:
	if not _coronas.has(suelo):
		_coronas[suelo] = _corona(SUELOS[suelo])
	var c := MeshInstance3D.new()
	c.mesh = _coronas[suelo]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.rotation.y = randf() * TAU
	var ancho := radio * 0.62
	var alto := 1.5 * sqrt(radio)
	c.scale = Vector3(ancho * 0.5, alto * 0.2, ancho * 0.5)
	add_child(c)
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector3(ancho, alto, ancho), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "scale", Vector3(ancho * 1.35, 0.01, ancho * 1.35), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(c.queue_free)


## Púas de cuatro caras inclinadas para afuera, con la punta clara. Radio 1, alto 1.
static func _corona(s: Dictionary) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var puntos := PackedVector3Array()
	var colores := PackedColorArray()
	for i in 13:
		var g := TAU * (i + azar.randf_range(-0.3, 0.3)) / 13.0
		var afuera := Vector3(cos(g), 0, sin(g))
		var lado := Vector3(-afuera.z, 0, afuera.x)
		var pie := afuera * azar.randf_range(0.45, 0.62)
		var punta := afuera * azar.randf_range(0.85, 1.15) + Vector3.UP * azar.randf_range(0.5, 1.0)
		for capa: Array in [[1.0, 0.0, TINTA], [0.72, 0.05, s.claro], [0.34, 0.10, s.canto]]:
			for cara: float in [-1.0, 1.0]:   # las dos caras, cada capa un poco más afuera que la anterior
				var corre: Vector3 = afuera * capa[1] * cara * 0.5
				var medio: float = 0.17 * capa[0]
				var fin: Vector3 = pie.lerp(punta, lerpf(0.78, 1.0, capa[0]))
				puntos.append_array([pie - lado * medio + corre, pie + lado * medio + corre, fin + corre * 0.3])
				for k in 3:
					colores.append(capa[2])
	return _malla(puntos, colores)
