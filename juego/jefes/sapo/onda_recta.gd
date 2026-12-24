class_name OndaRecta
extends Node3D
## La onda chica del tambor: sale derecho hacia donde estaba parada la araña, como un rayo, y no dobla.
## Se esquiva corriéndose al costado, con el dash o saltándola. También se puede desviar.
## Si la araña está trepada, va por el aire en línea recta hasta ahí.
## Si se choca con algo (una piedra, un farol, un tronco, una pared) termina ahí: lo de atrás queda a cubierto.

const VELOCIDAD := 32.0
## Con qué se choca: el terrario, los estorbos (piedras, faroles, torii) y lo que hay para trepar.
const CAPAS_FRENAN := 1 | 8 | 16
## A qué altura de la onda mira si se choca: lo que está más abajo no la frena.
const ALTURA_CHOQUE := 0.45
## Medio ancho de lo que se ve, y cuánto le suma el cuerpo de la araña.
const MEDIO := 1.0
const CUERPO := 0.6
const ALTO := 0.9
const LARGO := 60.0
const TINTA := Color(0.028, 0.017, 0.030)
const ESPUMA := Color(1.0, 0.96, 0.86)

var dano := 10.0
var fuerza := 0.8
var color := Color("5ab8bd")
var autor: Node3D
var direccion := Vector3.FORWARD

var _paso := false
var _recorrido := 0.0


func _ready() -> void:
	look_at(global_position + direccion, Vector3.UP if absf(direccion.y) < 0.98 else Vector3.RIGHT)
	var malla := MeshInstance3D.new()
	malla.mesh = _dibujo()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	malla.material_override = m
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(malla)


func _physics_process(delta: float) -> void:
	var antes := global_position
	var choque := _choque(antes, antes + direccion * VELOCIDAD * delta)
	global_position = choque.position - Vector3.UP * ALTURA_CHOQUE if choque else antes + direccion * VELOCIDAD * delta
	_recorrido += VELOCIDAD * delta
	if not _paso:
		_buscar(antes)
	if choque:
		queue_free()
		return
	var terrario := get_tree().get_first_node_in_group("terrario") as Terrario
	if _recorrido > LARGO or not Terrario.INTERIOR.grow(0.5).has_point(global_position - terrario.global_position):
		queue_free()


## Lo primero que se interpone entre donde estaba y donde va a estar, sin contar al sapo.
func _choque(desde: Vector3, hasta: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(desde + Vector3.UP * ALTURA_CHOQUE, hasta + Vector3.UP * ALTURA_CHOQUE, CAPAS_FRENAN)
	if autor is CollisionObject3D:
		q.exclude = [(autor as CollisionObject3D).get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _buscar(antes: Vector3) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not arana:
		return
	var cerca := Geometry3D.get_closest_point_to_segment(arana.global_position, antes, global_position)
	var d := arana.global_position - cerca
	if Vector2(d.x, d.z).length() > MEDIO + CUERPO or d.y > ALTO or d.y < -2.0:
		return
	_paso = true
	var golpe := Golpe.new(dano, fuerza, autor)
	golpe.direccion = direccion
	golpe.punto = arana.global_position + Vector3.UP * 0.6
	arana.vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)
	if golpe.resultado != Golpe.Resultado.IGNORADO:
		queue_free()


## Una ola corta y curva, más baja en las puntas, y atrás la estela pegada al piso. Adelante es -Z.
func _dibujo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 12
	for i in lados:
		var a := -1.0 + 2.0 * i / lados
		var b := -1.0 + 2.0 * (i + 1) / lados
		for franja: Array in [[0.0, 0.16, TINTA], [0.16, 0.66, color], [0.66, 0.76, TINTA], [0.76, 1.0, ESPUMA]]:
			for cara: float in [0.0, 1.0]:  # el frente cae a pique, atrás sube de a poco
				_tira(st, [_ola(a, franja[0], cara), _ola(b, franja[0], cara), _ola(b, franja[1], cara), _ola(a, franja[1], cara)], franja[2])
	for x: float in [-0.62, 0.0, 0.62]:
		var largo := 4.6 if x == 0.0 else 3.2
		for borde: Array in [[0.17, 0.04, TINTA], [0.10, 0.06, color]]:
			var g: float = borde[0]
			var y: float = borde[1]
			_tira(st, [Vector3(x - g, y, 0.7), Vector3(x + g, y, 0.7), Vector3(x + 0.02, y, largo), Vector3(x - 0.02, y, largo)], borde[2])
	return st.commit()


func _ola(lado: float, h: float, cara: float) -> Vector3:
	var alto := ALTO * sqrt(maxf(1.0 - lado * lado, 0.0))
	return Vector3(lado * MEDIO, h * alto + 0.02, lado * lado * 0.7 + cara * (1.0 - h) * 0.7)


func _tira(st: SurfaceTool, p: Array, c: Color) -> void:
	st.set_color(c.linear_to_srgb() if c == TINTA else c)
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(p[k])
