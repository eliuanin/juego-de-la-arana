class_name Vendaval
extends Node3D
## La pared de viento que sale del abanicazo de la araña, con el abanico de Kuroyama. Corre para adelante abriéndose, y le pega una
## vez a cada enemigo que alcanza: saca poco, pero le gasta la postura (Golpe.postura), le corta el ataque y lo corre para atrás.
## Barre a las crías del escorpión y se lleva lo que le tiren (grupo "tiros"), menos lo rojo. Los estorbos grandes la frenan.
## Cuánto pega depende del viento juntado con los desvíos: de "nada" a "todo", el doble.

## [sin viento juntado, con todo]
const DANO_POR := Vector2(1.0, 1.7)
const POSTURA := Vector2(1.5, 3.0)
const EMPUJA := Vector2(1.0, 2.0)
const ALCANCE := Vector2(10.0, 13.5)
const DESDE := 1.0
const DURA := 0.42
const SE_DESHACE := 0.26
## La mitad del ancho, al salir y al llegar, y cuánto más ancho con todo el viento.
const ANCHO := Vector2(1.5, 3.4)
const MAS_ANCHO := 1.25
## Qué franja pega detrás del frente, cuánto de más por el cuerpo del que recibe, y hasta qué altura.
const GRUESO := 2.4
const SOBRA := 0.6
const ALTO := 4.5
## Cuántos metros es un paso, en cuánto se corre el jefe, y cuánto lugar deja contra el vidrio.
const PASO := 1.6
const CORRE := 0.34
const MARGEN := 4.5
const CAPAS_TAPAN := 1 | 8 | 16
const ALTURA_MIRA := 1.3

const TINTA := Color(0.106, 0.071, 0.094)
const CELESTE := Color(0.45, 0.74, 0.97)
const CLARO := Color(0.94, 0.985, 1.0)
const POLVO := Color(0.86, 0.66, 0.46)
const FILAS := 3
const ALTURAS := 6
const TRAMOS := 16

var dano := 26.0
var fuerza := 2.4
var autor: Node3D
var frente := Vector3.BACK
## De 0 a 1: el viento que llevaba juntado.
var junto := 0.0

var _t := 0.0
var _tocados: Array[Vida] = []
var _corridos: Array[Dictionary] = []
var _de_paso: Array[RID] = []
var _hasta := INF
var _mirado := false
var _im := ImmediateMesh.new()


static func soltar(arana: Node3D, dano_: float, fuerza_: float, junto_: float) -> Vendaval:
	var v := Vendaval.new()
	v.autor = arana
	v.junto = junto_
	v.dano = dano_ * lerpf(DANO_POR.x, DANO_POR.y, junto_)
	v.fuerza = fuerza_
	var f := arana.global_basis.z * Vector3(1, 0, 1)
	if f.length() > 0.01:
		v.frente = f.normalized()
	arana.get_parent().add_child(v)
	v.global_transform = Transform3D(Basis.IDENTITY, arana.global_position)
	return v


## Uno quieto, para que no trabe la primera vez (estilo/precarga.gd).
static func precargar(en: Node3D) -> void:
	var v := Vendaval.new()
	en.add_child(v)
	v._t = DURA * 0.5
	v._dibujar()


static func aire() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	return m


static func cuadro(im: ImmediateMesh, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, color: Color) -> void:
	for p: Vector3 in [a0, b0, a1, a1, b0, b1]:
		im.surface_set_color(color)
		im.surface_add_vertex(p)


func _ready() -> void:
	var m := MeshInstance3D.new()
	m.mesh = _im
	m.material_override = aire()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 15, 40))
	add_child(m)


func _physics_process(delta: float) -> void:
	if not _mirado:
		_mirar_adelante()
	_t += delta
	if _t <= DURA + delta:
		_buscar()
		for tiro in get_tree().get_nodes_in_group("tiros"):
			_soplar(tiro as Node3D)
	_correr(delta)
	_dibujar()
	if _t > DURA + maxf(SE_DESHACE, CORRE):
		queue_free()


## Hasta dónde llegó, desde la araña, y la mitad de su ancho ahí.
func lejos() -> float:
	var s := clampf(_t / DURA, 0.0, 1.0)
	return lerpf(DESDE, lerpf(ALCANCE.x, ALCANCE.y, junto), 1.0 - pow(1.0 - s, 1.7))


func _medio(d: float) -> float:
	return lerpf(ANCHO.x, ANCHO.y, clampf(d / ALCANCE.x, 0.0, 1.2)) * lerpf(1.0, MAS_ANCHO, junto)


func _mirar_adelante() -> void:
	_mirado = true
	for zona: Node in get_tree().get_nodes_in_group("objetivos"):
		var n := zona
		while n:
			if n is CollisionObject3D:
				_de_paso.append((n as CollisionObject3D).get_rid())
			n = n.get_parent()
	var choque := _choque(global_position, frente * (ALCANCE.y + 1.0))
	if choque != Vector3.INF:
		_hasta = choque.length()


## Dónde se corta yendo hacia ahí, contado desde ese lugar, o INF si llega. Una lomita no la corta.
func _choque(de: Vector3, hacia: Vector3) -> Vector3:
	var desde := de + Vector3.UP * ALTURA_MIRA
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + hacia, CAPAS_TAPAN, _de_paso))
	if r.is_empty() or (r.normal as Vector3).y > 0.6:
		return Vector3.INF
	return (r.position as Vector3) - desde


## Si está pasando por ese lugar (desde la araña). "atras": cuánto más atrás del frente también cuenta.
func _toca(hacia: Vector3, atras := 0.0) -> bool:
	var adelante := hacia.dot(frente)
	var costado := absf(hacia.dot(frente.cross(Vector3.UP)))
	var d := lejos()
	return costado <= _medio(adelante) + SOBRA and adelante > d - GRUESO - atras and adelante <= minf(d, _hasta) + SOBRA


func _buscar() -> void:
	var disco := CylinderShape3D.new()
	disco.radius = lejos() + _medio(lejos())
	disco.height = ALTO + 1.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = disco
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (ALTO - 1.0) / 2.0)
	q.collision_mask = 4
	q.collide_with_areas = true
	q.collide_with_bodies = false
	for r in get_world_3d().direct_space_state.intersect_shape(q, 64):
		var zona := r.collider as ZonaGolpeable
		if not zona or not zona.vida or zona.vida in _tocados or zona.vida.actual <= 0.0:
			continue
		if is_instance_valid(autor) and autor.is_ancestor_of(zona):
			continue
		var hacia := (zona.global_position - global_position) * Vector3(1, 0, 1)
		if not _toca(hacia) or hacia.length() > 0.1 and _choque(global_position, hacia) != Vector3.INF:
			continue
		_tocados.append(zona.vida)
		var golpe := Golpe.new(dano, fuerza, autor if is_instance_valid(autor) else null)
		golpe.corta = true
		golpe.de_lejos = true  # no es la katana: la piedra del sapo no la frena
		golpe.postura = lerpf(POSTURA.x, POSTURA.y, junto)
		golpe.empuja = lerpf(EMPUJA.x, EMPUJA.y, junto)
		golpe.direccion = frente
		golpe.punto = global_position + hacia + Vector3.UP * ALTURA_MIRA
		zona.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)
		var jefe := zona.vida.get_parent() as Node3D
		if golpe.resultado == Golpe.Resultado.RECIBIDO and jefe and jefe.has_method("se_corre"):
			_corridos.append({"jefe": jefe, "falta": PASO * golpe.empuja, "cuanto": PASO * golpe.empuja})


## A los que se dejan, los va corriendo para atrás. Kuroyama y las crías se corren solos, con Golpe.empuja.
func _correr(delta: float) -> void:
	for c in _corridos:
		if c.falta <= 0.0 or not is_instance_valid(c.jefe) or not c.jefe.se_corre():
			continue
		var jefe: Node3D = c.jefe
		var paso := minf(c.falta, c.cuanto * delta / CORRE)
		c.falta -= paso
		var va := jefe.global_position + frente * paso
		var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
		if terrario:  # sin meterlo en el vidrio; si ya estaba más allá, no lo trae
			var caja := Terrario.INTERIOR
			for eje: int in [0, 2]:
				var o := terrario.global_position[eje]
				var de := jefe.global_position[eje]
				va[eje] = clampf(va[eje], minf(o + caja.position[eje] + MARGEN, de), maxf(o + caja.end[eje] - MARGEN, de))
		if _choque(jefe.global_position, frente * (paso + 2.0)) != Vector3.INF:
			c.falta = 0.0
			continue
		jefe.global_position = va


func _soplar(tiro: Node3D) -> void:
	if not tiro or tiro.is_queued_for_deletion() or not tiro.has_method("llevarselo"):
		return
	var hacia := tiro.global_position - global_position
	if hacia.y > ALTO + 1.0 or not _toca(hacia * Vector3(1, 0, 1), 1.0):
		return
	tiro.remove_from_group("tiros")
	tiro.llevarselo(frente)


# ---- dibujo: medias lunas de aire acostadas, una fila atrás de otra, con los bordes que se enroscan y polvo al ras

func _dibujar() -> void:
	_im.clear_surfaces()
	var queda := 1.0 - clampf((_t - DURA) / SE_DESHACE, 0.0, 1.0)
	var d := lejos()
	queda *= clampf(1.0 - (d - _hasta) / 2.5, 0.0, 1.0)
	if queda <= 0.0:
		return
	var lado := Vector3.UP.cross(frente)
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var ancho := _medio(d)
	var alto := lerpf(2.5, 3.5, junto)
	for fila in FILAS + int(junto * 2.0):
		for i in ALTURAS:
			var azar := fposmod((fila * ALTURAS + i) * 0.618, 1.0)
			var va := d - fila * 1.15 - azar * 0.8
			if va < 0.4:
				continue
			var h := 0.25 + alto * (i + 0.6 * azar) / ALTURAS
			var suyo := ancho * (1.0 - 0.10 * fila) * (0.72 + 0.4 * fposmod(azar * 5.3, 1.0))
			var corrido := (azar - 0.5) * ancho * 0.5
			var ve := queda * (1.0 - 0.18 * fila)
			var gordo := (0.15 + 0.08 * junto) * (1.0 - 0.12 * fila)
			for capa: Array in [[1.45, TINTA, 0.55], [1.0, CELESTE, 0.85], [0.45, CLARO, 1.0]]:
				_luna(lado, va, h, suyo, corrido, gordo * capa[0], Color(capa[1], ve * capa[2]))
	for borde: float in [-1.0, 1.0]:  # el rulo de cada punta
		for i in 3:
			_rulo(lado * borde, d - 0.6 - i * 0.9, ancho * 0.95, 0.5 + 0.8 * i, queda)
	for i in 12:
		var azar := fposmod(i * 0.755, 1.0)
		var p := frente * (d - 0.3 - azar * 1.8) + lado * (float(i) / 11.0 - 0.5) * 2.0 * ancho + Vector3.UP * (0.12 + 0.5 * azar)
		var r := (0.16 + 0.26 * fposmod(azar * 3.7, 1.0)) * queda
		cuadro(_im, p - lado * r, p + Vector3.UP * r, p - Vector3.UP * r * 0.6, p + lado * r, Color(POLVO, 0.8 * queda))
	_im.surface_end()


func _luna(lado: Vector3, va: float, h: float, medio: float, corrido: float, gordo: float, color: Color) -> void:
	var antes := Vector3.ZERO
	var antes_g := Vector3.ZERO
	for j in TRAMOS + 1:
		var u := 2.0 * j / TRAMOS - 1.0
		var p := frente * (va - medio * 0.55 * u * u) + lado * (corrido + u * medio) + Vector3.UP * (h + 0.10 * sin(u * 4.0 + h * 3.0 + _t * 20.0))
		var g := (Vector3.UP * 0.75 + frente * 0.65) * gordo * (1.0 - u * u)
		if j > 0:
			cuadro(_im, antes - antes_g, antes + antes_g, p - g, p + g, color)
		antes = p
		antes_g = g


func _rulo(afuera: Vector3, va: float, lejos_: float, h: float, queda: float) -> void:
	if va < 0.4:
		return
	var antes := Vector3.ZERO
	var antes_g := Vector3.ZERO
	for j in TRAMOS + 1:
		var s := float(j) / TRAMOS
		var a := s * TAU * 1.1 - _t * 14.0
		var r := 0.55 * (1.0 - 0.75 * s)
		var p := frente * (va + sin(a) * r) + afuera * (lejos_ + cos(a) * r) + Vector3.UP * (h + 0.25 * s)
		var g := Vector3.UP * 0.06 * sin(PI * minf(s + 0.08, 1.0))
		if j > 0:
			cuadro(_im, antes - antes_g, antes + antes_g, p - g, p + g, Color(CLARO, queda * 0.9))
		antes = p
		antes_g = g
