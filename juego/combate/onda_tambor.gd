class_name OndaTambor
extends MeshInstance3D
## La onda que sale cuando la araña pega con la cola en el piso, llevando el tambor del sapo. Son tres olas
## rectas que salen hacia adelante en abanico: una al medio y una a cada lado. Cada enemigo que alcanzan
## recibe un solo golpe, aunque lo toquen dos. Van por el piso: al que está bien en el aire no lo tocan.
## Si una se choca con algo (una piedra, una pared) termina ahí, y lo que está atrás queda a cubierto.

const TINTA := Color(0.106, 0.071, 0.094)
const AGUA := Color(0.10, 0.52, 0.56)
const ESPUMA := Color(1.0, 0.96, 0.86)
const TIERRA := Color(0.80, 0.42, 0.24)

## Hacia dónde sale cada ola, en grados desde el frente de la araña.
const CARRILES := [-28.0, 0.0, 28.0]
## Desde dónde salen y hasta dónde llegan, en metros desde la araña, y cuánto tardan.
const DESDE := 1.2
const ALCANCE := 11.0
const DURA := 0.45
## Medio ancho de cada ola.
const MEDIO := 1.1
## Cuánto más ancha pega que lo que se ve: el cuerpo del que recibe.
const SOBRA := 0.5
## Después de llegar, cada ola se deshace en el lugar.
const SE_DESHACE := 0.16
const ALTO := 1.35
## Qué franja de altura alcanza, desde los pies de la araña.
const ABAJO := 0.8
const ARRIBA := 1.7
## En cuántos pedazos se dibuja cada ola, para que siga el piso.
const PEDAZOS := 8
## Lo que la corta: el terrario, los estorbos y lo que hay para trepar. A esta altura del piso, así pasa las lomitas.
const CAPAS_TAPAN := 1 | 8 | 16
const ALTURA_MIRA := 0.9
## Un escalón más hondo que esto la corta.
const ESCALON := 1.2

var dano := 50.0
var fuerza := 2.4
var autor: Node3D
## Hacia dónde mira la araña al soltarla (en el plano).
var frente := Vector3.BACK
## Cuánto avanzó la ola, desde la araña.
var lejos := DESDE

var _t := 0.0
var _tocados: Array[Vida] = []
var _de_paso: Array[RID] = []          # los cuerpos de los enemigos: no tapan
var _rumbos: Array[Vector3] = []       # hacia dónde va cada ola
var _hasta := PackedFloat32Array()     # hasta dónde llega cada una antes de chocar
var _im := ImmediateMesh.new()


static func soltar(arana: Node3D, dano_: float, fuerza_: float) -> OndaTambor:
	var o := OndaTambor.new()
	o.autor = arana
	o.dano = dano_
	o.fuerza = fuerza_
	var f := arana.global_basis.z
	f.y = 0.0
	if f.length() > 0.01:
		o.frente = f.normalized()
	arana.get_parent().add_child(o)
	o.global_transform = Transform3D(Basis.IDENTITY, arana.global_position)
	return o


func _ready() -> void:
	mesh = _im
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var r := ALCANCE + MEDIO + 2.0
	custom_aabb = AABB(Vector3(-r, -6, -r), Vector3(r * 2.0, 12, r * 2.0))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	material_override = m
	for g: float in CARRILES:
		_rumbos.append(frente.rotated(Vector3.UP, deg_to_rad(g)))


func _physics_process(delta: float) -> void:
	if _hasta.is_empty():
		_mirar_adelante()
	_t += delta
	var s := clampf(_t / DURA, 0.0, 1.0)
	lejos = lerpf(DESDE, ALCANCE, 1.0 - pow(1.0 - s, 1.6))
	if _t <= DURA + delta:
		_buscar()
	_dibujar()
	if _t > DURA + SE_DESHACE:
		queue_free()


## Por cada ola, a qué distancia hay algo que la corta.
func _mirar_adelante() -> void:
	for zona: Node in get_tree().get_nodes_in_group("objetivos"):
		var n := zona
		while n:
			if n is CollisionObject3D:
				_de_paso.append((n as CollisionObject3D).get_rid())
			n = n.get_parent()
	for rumbo in _rumbos:
		var choque := _choque(rumbo * (ALCANCE + 1.0))
		_hasta.append(choque.length() if choque != Vector3.INF else INF)


## Dónde se corta yendo hacia ahí (desde el centro), o INF si llega.
func _choque(hacia: Vector3) -> Vector3:
	var desde := global_position + Vector3.UP * ALTURA_MIRA
	var q := PhysicsRayQueryParameters3D.create(desde, desde + hacia, CAPAS_TAPAN, _de_paso)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or (r.normal as Vector3).y > 0.6:  # una lomita no la corta
		return Vector3.INF
	return (r.position as Vector3) - desde


## Qué ola alcanza ese lugar (hacia, desde la araña y en el plano), o -1 si ninguna.
func _ola_que_toca(hacia: Vector3) -> int:
	for i in _rumbos.size():
		var rumbo := _rumbos[i]
		var adelante := hacia.dot(rumbo)
		var costado := absf(hacia.dot(rumbo.cross(Vector3.UP)))
		if costado <= MEDIO + SOBRA and adelante > 0.0 and adelante <= minf(lejos, _hasta[i]) + SOBRA:
			return i
	return -1


func _buscar() -> void:
	var disco := CylinderShape3D.new()
	disco.radius = lejos + MEDIO + SOBRA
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
		var ola := _ola_que_toca(hacia)
		if ola < 0:
			continue
		if hacia.length() > 0.1 and _choque(hacia) != Vector3.INF:
			continue
		_tocados.append(zona.vida)
		var golpe := Golpe.new(dano, fuerza, autor if is_instance_valid(autor) else null)
		golpe.direccion = _rumbos[ola]
		golpe.punto = global_position + hacia + Vector3.UP * ALTURA_MIRA
		zona.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)


# ---- dibujo: tres olas derechas con borde de tinta, como las del sapo, y atrás dos ecos más finos

func _dibujar() -> void:
	var s := clampf(_t / DURA, 0.0, 1.0)
	var queda := 1.0 - clampf((_t - DURA) / SE_DESHACE, 0.0, 1.0)
	var alto := ALTO * lerpf(1.0, 0.6, s) * queda
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var cam := get_viewport().get_camera_3d()
	var ojo := (cam.global_position - global_position).normalized() if cam else Vector3.UP
	for i in _rumbos.size():
		var d := minf(lejos, _hasta[i])
		var se_va := queda * clampf(1.0 - (lejos - _hasta[i]) / 2.5, 0.0, 1.0)  # la que se chocó se deshace ahí
		if se_va > 0.0:
			_dibujar_ola(_rumbos[i], d, alto * se_va / maxf(queda, 0.001), se_va, ojo, i)
	_triangulo(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, TINTA)  # siempre hay algo: una superficie vacía da error
	_im.surface_end()


func _dibujar_ola(rumbo: Vector3, d: float, alto: float, queda: float, ojo: Vector3, n: int) -> void:
	var lado := rumbo.cross(Vector3.UP)
	var pisos := PackedFloat32Array()
	for k in PEDAZOS + 1:
		pisos.append(_piso(rumbo * d + lado * lerpf(-MEDIO, MEDIO, k / float(PEDAZOS))))
	for k in PEDAZOS:
		if maxf(absf(pisos[k]), absf(pisos[k + 1])) > ESCALON:
			continue
		var la := lado * lerpf(-MEDIO, MEDIO, k / float(PEDAZOS))
		var lb := lado * lerpf(-MEDIO, MEDIO, (k + 1) / float(PEDAZOS))
		# las puntas bajan, así no queda cortada a cuchillo
		var punta_a := 1.0 - pow(absf(lerpf(-1.0, 1.0, k / float(PEDAZOS))), 3.0) * 0.6
		var punta_b := 1.0 - pow(absf(lerpf(-1.0, 1.0, (k + 1) / float(PEDAZOS))), 3.0) * 0.6
		var pico_a := alto * punta_a * (0.9 + 0.1 * (1 if k % 2 else -1))
		var pico_b := alto * punta_b * (0.9 + 0.1 * (1 if (k + 1) % 2 else -1))
		var ya := Vector3.UP * pisos[k]
		var yb := Vector3.UP * pisos[k + 1]
		# el lomo sube despacio de atrás y el frente cae a pique
		for cara: float in [-0.95, 0.30]:
			for franja: Array in [[0.0, 0.14, TINTA], [0.14, 0.64, AGUA], [0.64, 0.75, TINTA], [0.75, 1.0, ESPUMA]]:
				var de: Vector3 = rumbo * (d + cara * (1.0 - franja[0]))
				var al: Vector3 = rumbo * (d + cara * (1.0 - franja[1]))
				_cuadro(de + la + ya + Vector3.UP * pico_a * franja[0], de + lb + yb + Vector3.UP * pico_b * franja[0],
					al + la + ya + Vector3.UP * pico_a * franja[1], al + lb + yb + Vector3.UP * pico_b * franja[1], franja[2])
		for eco in 2:
			var r := d - 1.7 - eco * 1.1
			if r < DESDE * 0.6:
				continue
			for capa: Array in [[0.13 - eco * 0.03, 0.07, TINTA], [0.07 - eco * 0.02, 0.09, AGUA]]:
				var w: float = capa[0] * queda
				var y := Vector3.UP * float(capa[1])
				_cuadro(rumbo * (r - w) + la + y + ya, rumbo * (r - w) + lb + y + yb,
					rumbo * (r + w) + la + y + ya, rumbo * (r + w) + lb + y + yb, capa[2])
		if k % 2 == 0:  # cascotes que levanta al pasar
			var semilla := k + n * 31
			var donde := rumbo * (d + 0.25 + 0.35 * sin(semilla * 12.9)) + la + ya \
				+ Vector3.UP * alto * (0.75 + 0.6 * absf(sin(semilla * 3.7)))
			var tamano := (0.10 + 0.07 * absf(sin(semilla * 7.3))) * queda
			var x := lado.rotated(rumbo, _t * 14.0 + semilla) * tamano
			for capa: Array in [[1.6, TINTA], [1.0, TIERRA]]:
				var z: Vector3 = ojo * (0.06 if capa[1] == TIERRA else 0.0)  # el color, adelante de su borde
				_triangulo(donde + z - x * capa[0], donde + z + x * capa[0], donde + z + x.cross(rumbo) * 1.7 * capa[0], capa[1])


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
