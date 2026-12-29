extends Node3D
## Un chorro de veneno que escupe el escorpión: vuela en arco hacia donde va a estar la araña.
## Sirve para bajarla de las paredes y del techo: si le pega estando pegada, la despega.
## Con un dash a tiempo se esquiva, y con el desvío se lo saca de encima.
## Se dibuja como líquido (veneno.gdshaderinc): una cabeza gorda con una cola que culebrea por el arco. Al
## chocar revienta en gotas, y si fue contra el piso o una pared deja un charco que burbujea y se seca. El
## charco es solo dibujo: no lastima.

const GRAVEDAD := 12.0
const RADIO_TOQUE := 0.85
const DURA := 3.0
## El dibujo: el grosor de la cabeza, cuántos segundos de vuelo ocupa la cola, y lo que tarda en salir entera.
const RADIO := 0.34
const COLA := 0.15
const COLA_SALE := 0.12
const REVIENTA_DURA := 0.55
const CHARCO_DURA := 1.8
const CHARCO_RADIO := 1.15
const TIRITAS := 13

const CHORRO := preload("res://jefes/escorpion/veneno.gdshader")
const CHORRO_TINTA := preload("res://jefes/escorpion/veneno_tinta.gdshader")
const SALPICA := preload("res://jefes/escorpion/veneno_salpica.gdshader")
const SALPICA_TINTA := preload("res://jefes/escorpion/veneno_salpica_tinta.gdshader")
const CHARCO := preload("res://jefes/escorpion/veneno_charco.gdshader")

static var _malla_chorro: ArrayMesh
static var _malla_salpica: ArrayMesh

var velocidad := Vector3.ZERO
var golpe: Golpe
var objetivo: Node3D
var _vida := 0.0
var _chorro: MeshInstance3D
var _cola := 0.0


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
	v.add_to_group("tiros")
	return v


## Se lo lleva el Vendaval de la araña: ya no le pega a nadie.
func llevarselo(hacia: Vector3) -> void:
	golpe = null
	velocidad = hacia * 16.0 + Vector3.UP * 4.0


func _ready() -> void:
	if not _malla_chorro:
		_malla_chorro = _tiritas(1, 22, 12)
		_malla_salpica = _tiritas(TIRITAS, 12, 8)
	_chorro = _pieza(_malla_chorro, CHORRO, CHORRO_TINTA)
	_poner(_chorro, "radio", RADIO)
	_poner(_chorro, "caida", Vector3.DOWN * GRAVEDAD)
	_poner(_chorro, "t", randf() * 5.0)
	add_child(_chorro)


## Lo que sale de la punta del aguijón al escupir: unas gotas para adelante.
static func fogonazo(padre: Node, desde: Vector3, hacia: Vector3) -> void:
	_reventar(padre, desde, hacia, Vector2(2.6, 6.5), 0.13, 0.3)


func _physics_process(delta: float) -> void:
	_vida += delta
	var antes := global_position
	velocidad += Vector3.DOWN * GRAVEDAD * delta
	var despues := antes + velocidad * delta
	_cola = COLA * minf(_vida / COLA_SALE, 1.0)
	_poner(_chorro, "velocidad", velocidad)
	_poner(_chorro, "cola", _cola)
	_poner(_chorro, "t", _vida)
	if _tocar(antes, despues):
		_salpicar(-velocidad.normalized(), false)
		return
	var q := PhysicsRayQueryParameters3D.create(antes, despues, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r or _vida > DURA:
		global_position = r.position if r else despues
		_salpicar(r.normal if r else Vector3.UP, not r.is_empty())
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


## Revienta donde está. La cola termina de llegar y se mete en el golpe.
func _salpicar(normal: Vector3, charco: bool) -> void:
	set_physics_process(false)
	Sonidos.tocar(self, "escorpion_veneno_cae")
	_reventar(get_parent(), global_position + normal * 0.1, normal, Vector2(5.0, 7.0), 0.24, REVIENTA_DURA)
	var t := create_tween()
	t.tween_method(func(k: float) -> void: _poner(_chorro, "cola", _cola * k), 1.0, 0.0, 0.08)
	t.tween_callback(_chorro.hide)
	if charco:
		_dejar_charco(normal, t)
	t.tween_callback(queue_free)


func _dejar_charco(normal: Vector3, t: Tween) -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * CHARCO_RADIO * 2.0
	var m := ShaderMaterial.new()
	m.shader = CHARCO
	m.set_shader_parameter("dura", CHARCO_DURA)
	m.set_shader_parameter("semilla", randf() * 20.0)
	var c := MeshInstance3D.new()
	c.mesh = plano
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	c.global_transform = Transform3D(_parado_en(normal), global_position + normal * 0.06)
	t.tween_method(func(s: float) -> void: m.set_shader_parameter("t", s), 0.08, CHARCO_DURA, CHARCO_DURA - 0.08)


# ---- dibujo

## Gotas largas que salen disparadas hacia "normal" y se caen. fuerza: cuánto se abren y cuánto suben.
static func _reventar(padre: Node, lugar: Vector3, normal: Vector3, fuerza: Vector2, radio: float, dura: float) -> void:
	var s := _pieza(_malla_salpica, SALPICA, SALPICA_TINTA)
	s.top_level = true
	padre.add_child(s)
	var base := _parado_en(normal).rotated(normal, randf() * TAU)
	s.global_transform = Transform3D(base, lugar)
	_poner(s, "velocidad", Vector3(fuerza.x, fuerza.y, 0.0))
	_poner(s, "caida", base.inverse() * (Vector3.DOWN * 17.0))
	_poner(s, "radio", radio)
	_poner(s, "dura", dura)
	_poner(s, "cola", 0.12)
	_poner(s, "t", 0.0)
	var t := s.create_tween()
	t.tween_method(func(k: float) -> void: _poner(s, "t", k), 0.0, dura, dura)
	t.tween_callback(s.queue_free)


## Una base con el eje Y para donde mira "normal".
static func _parado_en(normal: Vector3) -> Basis:
	var x := normal.cross(Vector3.FORWARD if absf(normal.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, normal, x.cross(normal))


## La malla con su pintura, y colgado de ella el borde de tinta.
static func _pieza(malla: Mesh, pintura: Shader, tinta: Shader) -> MeshInstance3D:
	var piezas: Array[MeshInstance3D] = []
	for sombreado: Shader in [pintura, tinta]:
		var m := ShaderMaterial.new()
		m.shader = sombreado
		var p := MeshInstance3D.new()
		p.mesh = malla
		p.material_override = m
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piezas.append(p)
	piezas[0].add_child(piezas[1])
	return piezas[0]


static func _poner(pieza: MeshInstance3D, nombre: String, valor: Variant) -> void:
	(pieza.material_override as ShaderMaterial).set_shader_parameter(nombre, valor)
	((pieza.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(nombre, valor)


## Tubos sin forma: el sombreado los pone en su lugar. En UV2.x va el número de tirita.
static func _tiritas(cuantas: int, anillos: int, lados: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in cuantas:
		for i in anillos + 1:
			for j in lados + 1:
				var g := TAU * j / lados
				st.set_uv(Vector2(float(j) / lados, 0.0))
				st.set_uv2(Vector2(n, 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(cos(g), sin(g), pow(float(i) / anillos, 1.9)))  # más anillos en la cabeza
		var primero := n * (anillos + 1) * (lados + 1)
		for i in anillos:
			for j in lados:
				var a := primero + i * (lados + 1) + j
				var b := a + lados + 1
				for k: int in [a, b, a + 1, a + 1, b, b + 1]:
					st.add_index(k)
	var malla := st.commit()
	malla.custom_aabb = AABB(Vector3.ONE * -6.0, Vector3.ONE * 12.0)  # el sombreado la estira
	return malla
