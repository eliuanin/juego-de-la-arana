class_name CuerpoArana
extends Node3D
## Animación de la tarántula, toda por código: las patas pisan el suelo de verdad y los brazos siguen a la katana.
## El modelo mira hacia +Z y su izquierda es +X.

## Puntas de las seis patas de apoyo en reposo. Se mueven de a tres, en dos grupos cruzados.
const PUNTAS := {
	"p21": Vector3(1.51, 0.04, 0.56), "p2-1": Vector3(-1.51, 0.04, 0.66),
	"p31": Vector3(1.54, 0.04, -0.45), "p3-1": Vector3(-1.54, 0.04, -0.55),
	"p41": Vector3(1.25, 0.04, -1.57), "p4-1": Vector3(-1.25, 0.04, -1.47),
}
const GRUPOS := [["p21", "p3-1", "p41"], ["p2-1", "p31", "p4-1"]]
const MANOS := {"p1i": Vector3(0.2349, 0.7372, 1.1158), "p1d": Vector3(0.2347, 0.9089, 1.1397)}
const FILO := [Vector3(0.36, 1.05, 1.12), Vector3(0.80, 1.85, 1.24)] ## base y punta de la hoja, en reposo

@export var alto_paso := 0.32
@export var largo_paso := 0.95

var velocidad := Vector3.ZERO ## la pone arana.gd, en el mundo
var en_piso := true
var katana := Katana.new()

var _esq: Skeleton3D
var _hueso := {}
var _reposo := {}
var _global := {}
var _pies := {}
var _grupo := -1 ## grupo que está en el aire, -1 si están todas apoyadas
var _ultimo := 1
var _t := 0.0
var _dura := 0.2
var _reloj := 0.0
var _vel_suave := Vector3.ZERO
var _inclinar := Vector3.ZERO
var _altura := 0.0
var _vel_altura := 0.0
var _panza := Vector2.ZERO
var _vel_panza := Vector2.ZERO
var _giro_previo := 0.0
var _estela: Array[Dictionary] = []

@onready var estela: MeshInstance3D = $Estela


func _ready() -> void:
	_esq = find_children("*", "Skeleton3D", true, false)[0]
	for i in _esq.get_bone_count():
		_hueso[_esq.get_bone_name(i)] = i
		_reposo[_esq.get_bone_name(i)] = _esq.get_bone_global_rest(i)
	var pintura := preload("res://modelos/arana_pintura.jpg")
	for malla: MeshInstance3D in _esq.find_children("*", "MeshInstance3D", true, false):
		var nombre := malla.mesh.surface_get_material(0).resource_name
		var m := Estilo.comic(nombre, pintura, 1.0)
		m.set_shader_parameter("relleno", Vector3(0.46, 0.40, 0.62)) # más luz que el fondo, para que se lea siempre
		m.next_pass = Estilo.tinta(Estilo.RECETAS[nombre][2], 5.6)
		malla.material_override = m
		malla.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 7))
	estela.mesh = ImmediateMesh.new()
	estela.top_level = true
	estela.global_transform = Transform3D.IDENTITY
	reiniciar()


func reiniciar() -> void:
	for p: String in PUNTAS:
		var q := _apoyo(p, Vector3.ZERO)
		_pies[p] = {"pos": q, "desde": q}
	_giro_previo = global_rotation.y


## Dónde quiere pisar una pata, según dónde está el cuerpo.
func _apoyo(pata: String, adelanto: Vector3) -> Vector3:
	var p := _esq.global_transform * (PUNTAS[pata] as Vector3) + adelanto
	var rayo := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 1.6, 1)
	var choque := get_world_3d().direct_space_state.intersect_ray(rayo)
	if not choque.is_empty():
		p.y = choque.position.y + 0.04
	return p


func _physics_process(delta: float) -> void:
	_reloj += delta
	_mover_pies(delta)
	_posar(delta)
	_dibujar_estela(delta)


func _mover_pies(delta: float) -> void:
	var plana := Vector3(velocidad.x, 0, velocidad.z)
	var giro := angle_difference(_giro_previo, global_rotation.y) / delta
	_giro_previo = global_rotation.y
	if not en_piso:
		# en el aire las patas van con el cuerpo, un poco recogidas
		_grupo = -1
		for p: String in PUNTAS:
			var meta := _esq.global_transform * ((PUNTAS[p] as Vector3) * Vector3(0.88, 1, 0.88) + Vector3(0, clampf(velocidad.y * 0.05, -0.25, 0.3), 0))
			var pie: Dictionary = _pies[p]
			pie.pos = (pie.pos as Vector3) + velocidad * delta
			pie.pos = pie.pos.lerp(meta, 1.0 - exp(-14.0 * delta))
		return
	var rapidez := plana.length() + absf(giro) * 1.3
	if _grupo < 0:
		# le toca al grupo que quedó más lejos de su lugar
		var peor := 0.0
		var cual := 1 - _ultimo
		for g in 2:
			var error := 0.0
			for p: String in GRUPOS[g]:
				error = maxf(error, (_pies[p].pos as Vector3).distance_to(_apoyo(p, Vector3.ZERO)))
			if error > peor + 0.02:
				peor = error
				cual = g
		if peor > (0.07 if rapidez < 0.4 else 0.22):
			_grupo = cual
			_t = 0.0
			for p: String in GRUPOS[cual]:
				_pies[p].desde = _pies[p].pos
	if _grupo < 0:
		return
	_dura = clampf(largo_paso / maxf(rapidez, 0.1), 0.085, 0.24)
	_t += delta / _dura
	var u := minf(_t, 1.0)
	for p: String in GRUPOS[_grupo]:
		var pie: Dictionary = _pies[p]
		var radio := _esq.global_transform * (PUNTAS[p] as Vector3) - global_position
		var adelanto := (plana + Vector3.UP.cross(radio) * giro) * _dura * (0.5 + (1.0 - u))
		var meta := _apoyo(p, adelanto.limit_length(0.75))
		pie.pos = (pie.desde as Vector3).lerp(meta, smoothstep(0.0, 1.0, u))
		pie.pos.y += sin(u * PI) * alto_paso * clampf(0.45 + rapidez * 0.12, 0.45, 1.0)
	if _t >= 1.0:
		_ultimo = _grupo
		_grupo = -1


## Golpe hacia abajo del cuerpo, para la caída del salto.
func aterrizar(fuerza: float) -> void:
	_vel_altura = -clampf(fuerza * 0.35, 0.8, 4.0)
	reiniciar_pies_suave()


func reiniciar_pies_suave() -> void:
	for p: String in PUNTAS:
		_pies[p].pos.y = _apoyo(p, Vector3.ZERO).y


func _posar(delta: float) -> void:
	var inv := _esq.global_transform.affine_inverse()
	var local := inv.basis * velocidad
	var acel := (local - _vel_suave) * 6.0
	_vel_suave = _vel_suave.lerp(local, 1.0 - exp(-6.0 * delta))
	# el cuerpo se inclina con el suelo que pisan las patas y con la aceleración
	var pie := {}
	for p: String in PUNTAS:
		pie[p] = inv * (_pies[p].pos as Vector3)
	var alto := func(lista: Array) -> float:
		var s := 0.0
		for p: String in lista:
			s += minf(pie[p].y, 0.6)
		return s / lista.size()
	var cabeceo := 0.0
	var rolido := 0.0
	if en_piso:
		cabeceo = -(alto.call(["p21", "p2-1"]) - alto.call(["p41", "p4-1"])) / 2.1 * 0.5
		rolido = (alto.call(["p21", "p31", "p41"]) - alto.call(["p2-1", "p3-1", "p4-1"])) / 3.0 * 0.5
	else:
		cabeceo = clampf(-velocidad.y * 0.025, -0.2, 0.2)
	var meta := Vector3(cabeceo + clampf(acel.z * 0.006, -0.16, 0.16), 0, rolido - clampf(acel.x * 0.006, -0.16, 0.16))
	if katana.ocupada():
		meta.y = katana.postura.basis.y.x * 0.16
		# se levanta para tomar impulso y cae con el golpe
		meta.x += remap(katana.postura.origin.y, 0.6, 1.6, 0.10, -0.24)
	_inclinar = _inclinar.lerp(meta, 1.0 - exp(-12.0 * delta))
	_vel_altura += (-_altura * 260.0 - _vel_altura * 20.0) * delta
	_altura += _vel_altura * delta
	var rebote := 0.0
	if _grupo >= 0:
		rebote = sin(minf(_t, 1.0) * PI) * 0.035
	var piv: Transform3D = _reposo["cuerpo"]
	var y := clampf(_altura, -0.35, 0.2) + sin(_reloj * 1.8) * 0.012 + rebote
	if en_piso:
		y += clampf(alto.call(PUNTAS.keys()) - 0.04, -0.2, 0.4) * 0.6
	var cuerpo := Transform3D(Basis.from_euler(_inclinar), Vector3(0, y, 0) + piv.origin) * Transform3D(Basis(), -piv.origin)
	_poner("cuerpo", cuerpo * piv)
	# la panza llega tarde a todo
	var tira := Vector2(-acel.z * 0.010 - _vel_altura * 0.05, -acel.x * 0.012)
	_vel_panza += ((tira - _panza) * 130.0 - _vel_panza * 11.0) * delta
	_panza += _vel_panza * delta
	_panza = _panza.clamp(Vector2(-0.28, -0.35), Vector2(0.28, 0.35))
	var ab: Transform3D = _reposo["abdomen"]
	var respira := sin(_reloj * 1.8 + 0.8) * 0.018
	var d_ab := cuerpo * _alrededor(ab.origin, Basis.from_euler(Vector3(_panza.x + respira, _panza.y, 0)))
	_poner("abdomen", d_ab * ab)
	for q in [1, -1]:
		var c: Transform3D = _reposo["cinta%d" % q]
		var viento := sin(_reloj * 3.1 + q) * 0.05 + clampf(_vel_suave.z * 0.03, -0.1, 0.22)
		_poner("cinta%d" % q, d_ab * _alrededor(c.origin, Basis.from_euler(Vector3(viento + _panza.x, _panza.y * 1.5 + sin(_reloj * 2.3 + q * 2.0) * 0.05, 0))) * c)
		var pl: Transform3D = _reposo["palpo%d" % q]
		_poner("palpo%d" % q, cuerpo * _alrededor(pl.origin, Basis.from_euler(Vector3(sin(_reloj * 5.0 + q * 1.4) * 0.05, 0, 0))) * pl)
	for p: String in PUNTAS:
		_pata(p, cuerpo, pie[p])
	# katana y brazos
	var kat := cuerpo * katana.movimiento()
	_poner("katana", kat * (_reposo["katana"] as Transform3D))
	for b: String in MANOS:
		_dos_huesos(b + "_femur", b + "_tibia", MANOS[b], cuerpo, kat * (MANOS[b] as Vector3))
	if katana.cortando():
		var g := _esq.global_transform * kat
		_estela.push_front({"a": g * (FILO[0] as Vector3), "b": g * (FILO[1] as Vector3), "vida": 1.0})


func _pata(p: String, cuerpo: Transform3D, punta: Vector3) -> void:
	var tobillo0: Vector3 = _reposo[p + "_pie"].origin
	var punta0: Vector3 = PUNTAS[p]
	# el pie queda casi parado y acompaña a la pata cuando se estira
	var corrido := (punta - cuerpo * punta0) * Vector3(1, 0, 1)
	var tobillo := punta + (tobillo0 - punta0).rotated(Vector3.UP, _inclinar.y) - corrido * 0.18
	tobillo = _dos_huesos(p + "_femur", p + "_tibia", tobillo0, cuerpo, tobillo)
	var b := _marco(punta - tobillo, Vector3.FORWARD) * _marco(punta0 - tobillo0, Vector3.FORWARD).inverse()
	_poner(p + "_pie", Transform3D(b * (_reposo[p + "_pie"] as Transform3D).basis, tobillo))


## Dobla una pata de dos tramos para que su punta llegue a la meta. Devuelve hasta dónde llegó.
func _dos_huesos(femur: String, tibia: String, fin0: Vector3, cuerpo: Transform3D, meta: Vector3) -> Vector3:
	var rf: Transform3D = _reposo[femur]
	var rt: Transform3D = _reposo[tibia]
	var a := rf.origin.distance_to(rt.origin)
	var b := rt.origin.distance_to(fin0)
	var cadera := cuerpo * rf.origin
	var eje := meta - cadera
	var largo := clampf(eje.length(), absf(a - b) + 0.05, (a + b) * 0.995)
	eje = eje.normalized()
	var eje0 := (fin0 - rf.origin).normalized()
	var polo0 := rt.origin - rf.origin
	polo0 = (polo0 - eje0 * polo0.dot(eje0)).normalized()
	var polo := cuerpo.basis * polo0
	polo = (polo - eje * polo.dot(eje)).normalized()
	var x := (a * a - b * b + largo * largo) / (2.0 * largo)
	var rodilla := cadera + eje * x + polo * sqrt(maxf(a * a - x * x, 0.0))
	var llega := cadera + eje * largo
	var n0 := eje0.cross(polo0)
	var n := eje.cross(polo)
	_poner(femur, Transform3D(_marco(rodilla - cadera, n) * _marco(rt.origin - rf.origin, n0).inverse() * rf.basis, cadera))
	_poner(tibia, Transform3D(_marco(llega - rodilla, n) * _marco(fin0 - rt.origin, n0).inverse() * rt.basis, rodilla))
	return llega


func _marco(eje: Vector3, lado: Vector3) -> Basis:
	var y := eje.normalized()
	var x := (lado - y * lado.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func _alrededor(centro: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, centro - b * centro)


## Pone un hueso en su lugar final. El padre tiene que haberse puesto antes.
func _poner(nombre: String, t: Transform3D) -> void:
	_global[nombre] = t
	var i: int = _hueso[nombre]
	var padre := _esq.get_bone_parent(i)
	var l := t
	if padre >= 0:
		l = (_global[_esq.get_bone_name(padre)] as Transform3D).affine_inverse() * t
	_esq.set_bone_pose_position(i, l.origin)
	_esq.set_bone_pose_rotation(i, l.basis.orthonormalized().get_rotation_quaternion())


func _dibujar_estela(delta: float) -> void:
	var m := estela.mesh as ImmediateMesh
	m.clear_surfaces()
	for e in _estela:
		e.vida -= delta * 4.5
	_estela = _estela.filter(func(e: Dictionary) -> bool: return e.vida > 0.0)
	if _estela.size() < 3:
		return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for e in _estela:
		var v: float = e.vida
		m.surface_set_color(Color(1, 0.98, 0.92, minf(v * 1.6, 1.0)))
		m.surface_add_vertex(e.b)
		m.surface_set_color(Color(0.76, 0.10, 0.13, v * 0.9))
		m.surface_add_vertex((e.b as Vector3).lerp(e.a, v * 0.8))
	m.surface_end()
