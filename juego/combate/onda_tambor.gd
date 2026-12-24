class_name OndaTambor
extends MeshInstance3D
## La onda que sale cuando la araña pega con la cola en el piso, llevando el tambor del sapo. Se abre redonda y
## le pega una sola vez a cada enemigo que alcanza, para cualquier lado. Va por el piso: al que está bien en el
## aire no lo toca, y lo que está atrás de una piedra o una pared queda a cubierto, igual que con la del sapo.

const TINTA := Color(0.106, 0.071, 0.094)
const AGUA := Color(0.10, 0.52, 0.56)
const ESPUMA := Color(1.0, 0.96, 0.86)
const TIERRA := Color(0.80, 0.42, 0.24)

## Desde dónde sale y hasta dónde llega, en metros desde la araña, y cuánto tarda.
const DESDE := 1.2
const RADIO := 9.0
const DURA := 0.42
## Después de llegar, la ola se deshace en el lugar.
const SE_DESHACE := 0.16
const ALTO := 1.35
## Qué franja de altura alcanza, desde los pies de la araña.
const ABAJO := 0.8
const ARRIBA := 1.7
const LADOS := 64
## Lo que la corta: el terrario, los estorbos y lo que hay para trepar. A esta altura del piso, así pasa las lomitas.
const CAPAS_TAPAN := 1 | 8 | 16
const ALTURA_MIRA := 0.9
## Un escalón más hondo que esto la corta.
const ESCALON := 1.2

var dano := 50.0
var fuerza := 2.4
var autor: Node3D
var radio := DESDE

var _t := 0.0
var _tocados: Array[Vida] = []
var _de_paso: Array[RID] = []          # los cuerpos de los enemigos: no tapan
var _hasta := PackedFloat32Array()     # hasta dónde llega por cada lado
var _im := ImmediateMesh.new()


static func soltar(arana: Node3D, dano_: float, fuerza_: float) -> OndaTambor:
	var o := OndaTambor.new()
	o.autor = arana
	o.dano = dano_
	o.fuerza = fuerza_
	arana.get_parent().add_child(o)
	o.global_transform = Transform3D(Basis.IDENTITY, arana.global_position)
	return o


func _ready() -> void:
	mesh = _im
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-RADIO - 2.0, -6, -RADIO - 2.0), Vector3(RADIO * 2.0 + 4.0, 12, RADIO * 2.0 + 4.0))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	material_override = m


func _physics_process(delta: float) -> void:
	if _hasta.is_empty():
		_mirar_alrededor()
	_t += delta
	var s := clampf(_t / DURA, 0.0, 1.0)
	radio = lerpf(DESDE, RADIO, 1.0 - pow(1.0 - s, 1.6))
	if _t <= DURA + delta:
		_buscar()
	_dibujar()
	if _t > DURA + SE_DESHACE:
		queue_free()


## Por cada lado, a qué distancia hay algo que la corta.
func _mirar_alrededor() -> void:
	for zona: Node in get_tree().get_nodes_in_group("objetivos"):
		var n := zona
		while n:
			if n is CollisionObject3D:
				_de_paso.append((n as CollisionObject3D).get_rid())
			n = n.get_parent()
	for i in LADOS:
		var choque := _choque(_lado(i) * (RADIO + 1.0))
		_hasta.append(choque.length() if choque != Vector3.INF else INF)


func _lado(i: int) -> Vector3:
	return Vector3.BACK.rotated(Vector3.UP, TAU * i / LADOS)


## Dónde se corta yendo hacia ahí (desde el centro), o INF si llega.
func _choque(hacia: Vector3) -> Vector3:
	var desde := global_position + Vector3.UP * ALTURA_MIRA
	var q := PhysicsRayQueryParameters3D.create(desde, desde + hacia, CAPAS_TAPAN, _de_paso)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or (r.normal as Vector3).y > 0.6:  # una lomita no la corta
		return Vector3.INF
	return (r.position as Vector3) - desde


func _buscar() -> void:
	var disco := CylinderShape3D.new()
	disco.radius = radio
	disco.height = ABAJO + ARRIBA
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = disco
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (ARRIBA - ABAJO) / 2.0)
	q.collision_mask = 4
	q.collide_with_areas = true
	q.collide_with_bodies = false
	for r in get_world_3d().direct_space_state.intersect_shape(q, 64):
		var zona := r.collider as ZonaGolpeable
		if not zona or not zona.vida or zona.vida in _tocados or zona.vida.actual <= 0.0:
			continue
		if is_instance_valid(autor) and autor.is_ancestor_of(zona):
			continue
		var hacia := zona.global_position - global_position
		hacia.y = 0.0
		if hacia.length() > 0.1 and _choque(hacia) != Vector3.INF:
			continue
		_tocados.append(zona.vida)
		var golpe := Golpe.new(dano, fuerza, autor if is_instance_valid(autor) else null)
		golpe.direccion = hacia.normalized() if hacia.length() > 0.1 else Vector3.UP
		golpe.punto = global_position + hacia.limit_length(radio) + Vector3.UP * ALTURA_MIRA
		zona.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)


# ---- dibujo: una ola con borde de tinta, como las del sapo, y atrás dos ecos más finos

func _dibujar() -> void:
	var s := clampf(_t / DURA, 0.0, 1.0)
	var queda := 1.0 - clampf((_t - DURA) / SE_DESHACE, 0.0, 1.0)
	var alto := ALTO * lerpf(1.0, 0.55, s) * queda
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var cam := get_viewport().get_camera_3d()
	var ojo := (cam.global_position - global_position).normalized() if cam else Vector3.UP
	var pisos := PackedFloat32Array()
	for i in LADOS:
		pisos.append(_piso(_lado(i) * minf(radio, _hasta[i])))
	for i in LADOS:
		var j := (i + 1) % LADOS
		if radio > minf(_hasta[i], _hasta[j]) or maxf(absf(pisos[i]), absf(pisos[j])) > ESCALON:
			continue
		var a := _lado(i)
		var b := _lado(j)
		var pico_a := alto * (0.86 + 0.14 * (1 if i % 2 else -1))
		var pico_b := alto * (0.86 + 0.14 * (1 if j % 2 else -1))
		# el lomo sube despacio de adentro y el frente cae a pique
		for cara: float in [-0.95, 0.30]:
			for franja: Array in [[0.0, 0.14, TINTA], [0.14, 0.64, AGUA], [0.64, 0.75, TINTA], [0.75, 1.0, ESPUMA]]:
				var d: float = radio + cara * (1.0 - franja[0])
				var u: float = radio + cara * (1.0 - franja[1])
				_cuadro(a * d + Vector3.UP * (pisos[i] + pico_a * franja[0]), b * d + Vector3.UP * (pisos[j] + pico_b * franja[0]),
					a * u + Vector3.UP * (pisos[i] + pico_a * franja[1]), b * u + Vector3.UP * (pisos[j] + pico_b * franja[1]), franja[2])
		for eco in 2:
			var r := radio - 1.7 - eco * 1.1
			if r < DESDE * 0.6:
				continue
			for capa: Array in [[0.13 - eco * 0.03, 0.07, TINTA], [0.07 - eco * 0.02, 0.09, AGUA]]:
				var w: float = capa[0] * queda
				var y := Vector3.UP * float(capa[1])
				_cuadro(a * (r - w) + y + Vector3.UP * pisos[i], b * (r - w) + y + Vector3.UP * pisos[j],
					a * (r + w) + y + Vector3.UP * pisos[i], b * (r + w) + y + Vector3.UP * pisos[j], capa[2])
		if i % 2 == 0:  # cascotes que levanta al pasar
			var lejos := radio + 0.25 + 0.35 * sin(i * 12.9)
			var tamano := (0.10 + 0.07 * absf(sin(i * 7.3))) * queda
			var donde := a * lejos + Vector3.UP * (pisos[i] + alto * (0.75 + 0.6 * absf(sin(i * 3.7))))
			var x := a.cross(Vector3.UP).rotated(a, _t * 14.0 + i) * tamano
			for capa: Array in [[1.6, TINTA], [1.0, TIERRA]]:
				var z: Vector3 = ojo * (0.06 if capa[1] == TIERRA else 0.0)  # el color, adelante de su borde
				_triangulo(donde + z - x * capa[0], donde + z + x * capa[0], donde + z + x.cross(a) * 1.7 * capa[0], capa[1])
	_triangulo(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, TINTA)  # siempre hay algo: una superficie vacía da error
	_im.surface_end()


## La altura del piso ahí, respecto de la araña.
func _piso(donde: Vector3) -> float:
	var p := global_position + donde
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y - global_position.y if r else -INF


func _cuadro(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangulo(a, b, c, color)
	_triangulo(b, d, c, color)


func _triangulo(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for v: Vector3 in [a, b, c]:
		_im.surface_set_color(color)
		_im.surface_add_vertex(v)
