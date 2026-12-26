class_name AguaTambor
## Las piezas de agua del coletazo del tambor (ola, corona, gota, y el charco y el rastro del piso), con sus colores.
## Las usan la araña (combate/onda_tambor.gd) y el sapo (jefes/sapo/aura_sapo.gd y onda_recta.gd).
## El modelo sale de terrario/fuentes/trofeos/ola.py.

const MODELO := preload("res://trofeos/ola.glb")
const OLA := preload("res://trofeos/ola.gdshader")
const ESPUMA := preload("res://trofeos/espuma.gdshader")
const CHARCO := preload("res://trofeos/charco.gdshader")
## La misma agua en ámbar, para los golpes más fuertes del sapo.
const EN_AMBAR := {"hondo": Color(0.60, 0.19, 0.06), "medio": Color(0.86, 0.40, 0.09), "claro": Color(0.98, 0.56, 0.12),
	"veta": Color(1.0, 0.88, 0.58), "sombra": Color(0.96, 0.76, 0.46)}

static var _mallas := {}
static var _materiales := {}


## Una pieza nueva, con sus colores puestos. "charco" mide 1 de radio, y "rastro" va de 0 a 1 para atrás (-Z).
static func pieza(nombre: String, ambar := false) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	if nombre in ["charco", "rastro"]:
		p.mesh = _plano(nombre)
		p.material_override = _material(nombre, ambar)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return p
	p.mesh = _malla(nombre)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nombre in ["ola", "corona"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in p.mesh.get_surface_count():
		p.set_surface_override_material(i, _material(p.mesh.surface_get_material(i).resource_name, ambar))
	return p


## De 0 a 1 cada una: cuánto tiene de recién nacida y cuánto de rota. Con las dos en 0, está entera.
static func forma(p: MeshInstance3D, nace: float, rompe: float) -> void:
	p.set_blend_shape_value(p.find_blend_shape_by_name("nace"), nace)
	p.set_blend_shape_value(p.find_blend_shape_by_name("rompe"), rompe * (1.0 - nace))


## Cuánto se ve el agua del piso (el charco, el rastro), de 0 a 1.
static func aclarar(p: MeshInstance3D, alfa: float) -> void:
	p.set_instance_shader_parameter("alfa", alfa)


## Gotas que saltan de la cresta.
static func gotas(ambar := false) -> CPUParticles3D:
	var g := CPUParticles3D.new()
	g.mesh = _gota(ambar)
	g.position = Vector3(0, 1.45, 0.5)
	g.amount = 22
	g.lifetime = 0.5
	g.emitting = false
	g.local_coords = false
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	g.emission_box_extents = Vector3(1.1, 0.12, 0.15)
	g.direction = Vector3(0, 1.0, 0.7)
	g.spread = 28.0
	g.gravity = Vector3(0, -13, 0)
	g.initial_velocity_min = 2.5
	g.initial_velocity_max = 5.5
	g.scale_amount_min = 0.035
	g.scale_amount_max = 0.11
	g.particle_flag_align_y = true
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


static func _plano(nombre: String) -> Mesh:
	if not _mallas.has(nombre):
		var plano := PlaneMesh.new()
		plano.size = Vector2(2.0, 2.0) if nombre == "charco" else Vector2(2.6, 1.0)
		if nombre == "rastro":
			plano.center_offset = Vector3(0, 0, -0.5)
			plano.flip_faces = false
		_mallas[nombre] = plano
	return _mallas[nombre]


static func _malla(nombre: String) -> Mesh:
	if not _mallas.has("ola"):
		var modelo := MODELO.instantiate()
		for m: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
			_mallas[String(m.name)] = m.mesh
		modelo.free()
	return _mallas[nombre]


## La gota de cada color: es la misma malla con otro material.
static func _gota(ambar: bool) -> Mesh:
	var clave := "gota_ambar" if ambar else "gota_clara"
	if not _mallas.has(clave):
		var gota: Mesh = _malla("gota").duplicate()
		gota.surface_set_material(0, _material("ola_espuma", ambar))
		_mallas[clave] = gota
	return _mallas[clave]


static func _material(nombre: String, ambar := false) -> ShaderMaterial:
	var clave := nombre + ("_ambar" if ambar else "")
	if _materiales.has(clave):
		return _materiales[clave]
	var m := ShaderMaterial.new()
	match nombre:
		"ola_agua", "ola_espuma":
			m.shader = OLA if nombre == "ola_agua" else ESPUMA
			var borde := ShaderMaterial.new()
			borde.shader = EstiloComic.TINTA
			borde.set_shader_parameter("grosor", 1.5 if nombre == "ola_agua" else 1.0)
			borde.set_shader_parameter("distancia_ref", 10.0)
			m.next_pass = borde
		_:
			m.shader = CHARCO
			m.set_shader_parameter("rastro", nombre == "rastro")
	if ambar:
		for parte: String in EN_AMBAR:
			m.set_shader_parameter(parte, EN_AMBAR[parte])
	_materiales[clave] = m
	return m
