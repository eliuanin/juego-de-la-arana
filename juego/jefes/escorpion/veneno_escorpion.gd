extends Node3D
## Un chorro de veneno que escupe el escorpión: vuela en arco hacia donde va a estar la araña.
## Sirve para bajarla de las paredes y del techo: si le pega estando pegada, la despega.
## Con un dash a tiempo se esquiva, y con el desvío se lo saca de encima.

const GRAVEDAD := 9.0
const RADIO_TOQUE := 0.85
const DURA := 3.0

var velocidad := Vector3.ZERO
var golpe: Golpe
var objetivo: Node3D
var _vida := 0.0
var _gota: MeshInstance3D


## Sale desde "desde" y cae en "hacia" en "tiempo" segundos.
static func lanzar(padre: Node, desde: Vector3, hacia: Vector3, tiempo: float, dano: float, autor: Node, a: Node3D) -> Node3D:
	var v: Node3D = (load("res://jefes/escorpion/veneno_escorpion.gd") as GDScript).new()
	v.top_level = true
	padre.add_child(v)
	v.global_position = desde
	v.velocidad = (hacia - desde) / tiempo + Vector3.UP * 0.5 * GRAVEDAD * tiempo
	v.golpe = Golpe.new(dano, 1.2, autor)
	v.golpe.de_lejos = true
	v.objetivo = a
	return v


func _ready() -> void:
	var bola := SphereMesh.new()
	bola.radius = 0.24
	bola.height = 0.42
	bola.radial_segments = 8
	bola.rings = 4
	var verde := StandardMaterial3D.new()
	verde.albedo_color = Color("9ee03a")
	verde.emission_enabled = true
	verde.emission = Color("6fbf1a")
	verde.emission_energy_multiplier = 0.8
	verde.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	bola.material = verde
	_gota = MeshInstance3D.new()
	_gota.mesh = bola
	_gota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_gota)
	EstiloComic.agregar_tinta(_gota, 0, 2.4, 5.6)


func _physics_process(delta: float) -> void:
	_vida += delta
	var antes := global_position
	velocidad += Vector3.DOWN * GRAVEDAD * delta
	var despues := antes + velocidad * delta
	if velocidad.length() > 0.1:
		_gota.look_at(despues, Vector3.UP if absf(velocidad.normalized().y) < 0.95 else Vector3.RIGHT)
		_gota.scale = Vector3(0.85, 0.85, 1.5)
	if _tocar(antes, despues):
		_salpicar()
		return
	var q := PhysicsRayQueryParameters3D.create(antes, despues, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r or _vida > DURA:
		global_position = r.position if r else despues
		_salpicar()
		return
	global_position = despues


## Le pega a la araña si pasó cerca de ella en este paso.
func _tocar(antes: Vector3, despues: Vector3) -> bool:
	if not is_instance_valid(objetivo) or not golpe:
		return false
	var centro := objetivo.global_position + objetivo.global_basis.y * 0.5
	var punto := Geometry3D.get_closest_point_to_segment(centro, antes, despues)
	if punto.distance_to(centro) > RADIO_TOQUE:
		return false
	var v := objetivo.get("vida") as Vida
	if not v:
		return false
	golpe.punto = punto
	golpe.direccion = (despues - antes).normalized()
	var g := golpe
	golpe = null  # toca una vez sola
	v.recibir(g)
	if g.resultado == Golpe.Resultado.IGNORADO:  # la esquivó con un dash: pasa de largo
		return false
	if g.resultado != Golpe.Resultado.DESVIADO and objetivo.has_method("soltarse"):
		objetivo.soltarse()
	Impacto.mostrar(get_parent(), g)
	return true


func _salpicar() -> void:
	set_physics_process(false)
	Sonidos.tocar(self, "escorpion_veneno_cae")
	var t := create_tween()
	t.tween_property(_gota, "scale", Vector3(2.2, 0.2, 2.2), 0.08)
	t.tween_property(_gota, "scale", Vector3.ONE * 0.01, 0.35)
	t.tween_callback(queue_free)
