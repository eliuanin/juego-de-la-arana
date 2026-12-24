class_name PatasArana
extends Node3D
## Camina por código: cada pata queda clavada en el piso y da un paso cuando se queda atrás.
## Se mueven de a tres, como una araña de verdad.

const BORDE := 0.9
const TINTA := {"pelo": 3.1, "tela": 2.6, "ojos": 2.4, "acero": 3.0, "metal": 1.9, "brillo": 2.6}
const BRILLO := {"ojos": Vector2(0.95, 0.955), "acero": Vector2(0.45, 0.90), "metal": Vector2(0.4, 0.972), "brillo": Vector2(0.9, 0.95)}
const GRUPOS := [["pata2_a", "pata3_b", "pata4_a"], ["pata2_b", "pata3_a", "pata4_b"]]

## Cuánto se puede atrasar una pata antes de dar un paso.
const TOLERANCIA := 0.28
const TOLERANCIA_QUIETA := 0.12
const ALTURA_PASO := 0.30
## Si una pata apoyada se estira más que esto, da el paso ya.
const ESTIRADA_MAX := 0.90
## Altura desde la que se mide el suelo, por encima de las lomitas.
const ALTURA_RAYO := 1.1
## Qué tan rápido se pone de perfil al defender, y qué tan rápido vuelve.
const RAPIDEZ_PERFIL := 38.0
const RAPIDEZ_ENDEREZAR := 11.0
const RAPIDEZ_ATACAR := 32.0

class Pata:
	var femur: int
	var tibia: int
	var cadera: Vector3
	var rodilla: Vector3
	var punta: Vector3
	var grupo: int
	var pos: Vector3      # punta en el mundo
	var desde: Vector3
	var hasta: Vector3
	var t := 1.0          # 1 = apoyada

## Lo que se pisa, y lo que además frena a las patas de costado (otros personajes).
@export_flags_3d_physics var capas_suelo := 1
@export_flags_3d_physics var capas_obstaculos := 1 | 8

@onready var esqueleto: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]

var patas: Array[Pata] = []
var brazos: Array[Pata] = []
## Lleva puntos del modelo en descanso a donde está la katana ahora.
var katana_en_mundo := Transform3D.IDENTITY
## La mano izquierda suelta la katana y va a "mano_libre" (ejes del modelo). "suelta" va de 0 (en la
## katana) a 1. Se pone en cada paso; la usa moscas.gd para comer.
var suelta := 0.0
var mano_libre := Vector3.ZERO
## Dónde quedó esa mano en el mundo, con los ejes del cuerpo.
var mano_en_mundo := Transform3D.IDENTITY
var _cuerpo: int
var _abdomen: int
var _katana: int
var _palpos: Array[int]
var _ultimo_grupo := 1
var _tiempo := 0.0
var _marcha := 0.0
var _normal := Vector3.UP
var _giro_previo := 0.0
var _cola := 0.0
var _cabeceo := 0.0
var en_aire := false
var _vuelo := 0.0          # cuánto apunta el cuerpo hacia arriba o abajo al volar
var _aplaste := 0.0
## Cuánto levanta la cola, en radianes. La pone arana.gd en cada paso, para el coletazo del tambor.
var cola_alta := 0.0
var _alza := 0.0
const RAPIDEZ_COLA := 45.0
## De perfil: giro, inclinación hacia atrás y cuánto se agacha. Es solo la pose; el frente de la araña no cambia.
var _perfil := Vector3.ZERO
var _meta_perfil := Vector3.ZERO
var _rapidez_perfil := RAPIDEZ_ENDEREZAR
## Pegada a una pared o al techo: las patas se agarran de la superficie y el cuerpo queda con la panza
## contra ella. "pared" es dónde va este nodo en el mundo; lo pone arana.gd.
var pegada := false
var pared := Transform3D.IDENTITY
var _pegado := 0.0              # de 0 (parada normal) a 1 (pegada), para darse vuelta de a poco
var _base := Transform3D.IDENTITY
var _pos_previa := Vector3.ZERO
const RAPIDEZ_PEGARSE := 6.0
## Al pasar de una superficie a otra (o darse vuelta en el techo) "pared" cambia de golpe. El cuerpo sale
## de donde estaba y se acomoda en un ratito: esto es lo que le falta, en lugar y en giro.
const RAPIDEZ_PASAR := 10.0
const SALTO_LUGAR := 0.15
const SALTO_GIRO := 0.05
var _pared_previa := Transform3D.IDENTITY
var _falta_lugar := Vector3.ZERO
var _falta_giro := Quaternion.IDENTITY
## Se inclina hacia donde arranca o dobla, y se echa atrás al frenar. Radianes por unidad de aceleración.
const INERCIA := 0.005
const INERCIA_MAX := 0.13
var _inercia := Vector3.ZERO
var _velocidad_previa := Vector3.ZERO


func _ready() -> void:
	_base = transform
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	_cuerpo = esqueleto.find_bone("cuerpo")
	_abdomen = esqueleto.find_bone("abdomen")
	_katana = esqueleto.find_bone("katana")
	_palpos = [esqueleto.find_bone("palpo_a"), esqueleto.find_bone("palpo_b")]
	for g in 2:
		for nombre: String in GRUPOS[g]:
			var p := _crear(nombre)
			p.grupo = g
			patas.append(p)
	brazos = [_crear("brazo_a"), _crear("brazo_b")]
	apoyar()


func _crear(nombre: String) -> Pata:
	var p := Pata.new()
	p.femur = esqueleto.find_bone(nombre + "_femur")
	p.tibia = esqueleto.find_bone(nombre + "_tibia")
	p.cadera = esqueleto.get_bone_global_rest(p.femur).origin
	p.rodilla = esqueleto.get_bone_global_rest(p.tibia).origin
	p.punta = esqueleto.get_bone_global_rest(esqueleto.find_bone(nombre + "_pie")).origin
	return p


## Pone todas las patas en su lugar de una. Usar después de teletransportar a la araña.
func apoyar() -> void:
	for p in patas:
		p.pos = esqueleto.global_transform * p.punta
		p.t = 1.0
	_giro_previo = global_rotation.y


## Un envión corto del cuerpo hacia atrás, al tirar una telaraña o al recibir un golpe.
func cabecear(cuanto := 0.30) -> void:
	_cabeceo = cuanto


## El cuerpo se hunde contra el piso y vuelve solo.
func hundir(cuanto: float) -> void:
	_aplaste = maxf(_aplaste, cuanto)


## Pone el cuerpo de costado. Hay que llamarla en cada paso; si no, se endereza sola.
func perfilar(giro: float, inclinacion: float, agache: float) -> void:
	_meta_perfil = Vector3(giro, inclinacion, agache)
	_rapidez_perfil = RAPIDEZ_PERFIL


## Vuelve de frente enseguida, para que el corte salga derecho.
func enderezar() -> void:
	_meta_perfil = Vector3.ZERO
	_rapidez_perfil = RAPIDEZ_ATACAR


func actualizar(delta: float, velocidad: Vector3, katana := Transform3D.IDENTITY, torso := 0.0) -> void:
	_tiempo += delta
	_perfil = _perfil.lerp(_meta_perfil, 1.0 - exp(-_rapidez_perfil * delta))
	_meta_perfil = Vector3.ZERO
	_rapidez_perfil = RAPIDEZ_ENDEREZAR
	_pegado = move_toward(_pegado, 1.0 if pegada else 0.0, RAPIDEZ_PEGARSE * delta)
	var parada := Transform3D(Basis(Vector3.UP, _perfil.x), _base.origin)
	if _pegado > 0.0:
		var arriba := (get_parent() as Node3D).global_transform * parada
		_seguir_pared(delta)
		var agarrada := Transform3D(Basis(_falta_giro) * pared.basis, pared.origin + _falta_lugar)
		global_transform = arriba.interpolate_with(agarrada, smoothstep(0.0, 1.0, _pegado))
	else:
		transform = parada
		_pared_previa = Transform3D()
	_sentir_inercia(delta, velocidad)
	var rapidez := velocidad.length()
	_marcha = lerpf(_marcha, clampf(rapidez / 3.0, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	_vuelo = lerpf(_vuelo, clampf(velocidad.y * 0.045, -0.45, 0.6) if en_aire else 0.0, 1.0 - exp(-9.0 * delta))
	if pegada:
		_agarrarse(delta)
	elif en_aire:
		_recoger(delta, velocidad)
	else:
		_dar_pasos(delta, velocidad, rapidez)
	_acomodar_cuerpo(delta, torso)
	_empunar(katana)
	for p in patas:
		_doblar(p)


func _seguir_pared(delta: float) -> void:
	if _pared_previa == Transform3D():  # recién se pega: no viene de otra superficie
		_falta_lugar = Vector3.ZERO
		_falta_giro = Quaternion.IDENTITY
	else:
		var giro := (_pared_previa.basis * pared.basis.inverse()).get_rotation_quaternion()
		var lugar := _pared_previa.origin - pared.origin
		if giro.get_angle() > SALTO_GIRO or lugar.length() > SALTO_LUGAR:
			_falta_giro = (_falta_giro * giro).normalized()
			_falta_lugar += lugar
	_pared_previa = pared
	var queda := exp(-RAPIDEZ_PASAR * delta)
	_falta_lugar *= queda
	_falta_giro = Quaternion.IDENTITY.slerp(_falta_giro, queda)


func _sentir_inercia(delta: float, velocidad: Vector3) -> void:
	var empuje := (velocidad - _velocidad_previa) / delta
	_velocidad_previa = velocidad
	if pegada or en_aire:
		empuje = Vector3.ZERO
	empuje = global_basis.inverse() * Vector3(empuje.x, 0, empuje.z) * INERCIA
	_inercia = _inercia.lerp(empuje.limit_length(INERCIA_MAX), 1.0 - exp(-10.0 * delta))


# ---- suelo

func _rayo(desde: Vector3, hasta: Vector3, capas: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(desde, hasta, capas)
	return get_world_3d().direct_space_state.intersect_ray(q)


## Dónde estaría este nodo parado normal. Pegada a una pared el nodo se va a la pared, pero el piso
## se sigue midiendo desde donde está el cuerpo de la araña.
func _de_pie() -> Transform3D:
	return (get_parent() as Node3D).global_transform * Transform3D(Basis(Vector3.UP, _perfil.x), _base.origin)


func _suelo_en(punto: Vector3) -> Vector3:
	var alto := _de_pie().origin.y
	var r := _rayo(Vector3(punto.x, alto + 1.5, punto.z), Vector3(punto.x, alto - 40.0, punto.z), capas_suelo)
	return r.position if r else Vector3(punto.x, alto, punto.z)


## Altura del suelo justo en el centro.
func suelo_debajo() -> float:
	return _suelo_en(_de_pie().origin).y


## Parada a medias en un borde: para qué lado está el vacío. Cero si está todo alrededor.
func hacia_el_hueco() -> Vector3:
	var suma := Vector3.ZERO
	for i in 16:  # apenas más ancho que el choque del cuerpo
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0) * 1.6
		var centro := _de_pie().origin
		if centro.y - _suelo_en(centro + d).y > 0.0:
			suma += d
	return suma.normalized() if suma.length() > 0.5 else Vector3.ZERO


## Altura media del suelo debajo del cuerpo. Lo que está mucho más abajo es el vacío de un borde y no cuenta.
func altura_del_suelo() -> float:
	var centro := suelo_debajo()
	var suma := centro
	for d: Vector3 in [Vector3(0.8, 0, 0.8), Vector3(-0.8, 0, 0.8), Vector3(0.8, 0, -0.8), Vector3(-0.8, 0, -0.8)]:
		var y := _suelo_en(_de_pie() * d).y
		suma += y if centro - y < BORDE else centro
	return suma / 5.0


## Dónde debería apoyar una pata: su lugar natural, sin atravesar paredes y a la altura del piso.
func _apoyo(p: Pata, adelanto: Vector3) -> Vector3:
	var ideal := esqueleto.global_transform * p.punta + adelanto
	var centro := global_position + Vector3.UP * ALTURA_RAYO
	var r := _rayo(centro, Vector3(ideal.x, centro.y, ideal.z), capas_obstaculos)
	if r:
		var hacia := Vector3(ideal.x - centro.x, 0, ideal.z - centro.z).normalized()
		ideal = r.position - hacia * 0.12
	return _suelo_en(ideal) + Vector3.UP * p.punta.y


# ---- en el aire

## Las patas se juntan un poco y quedan atrás del movimiento.
func _recoger(delta: float, velocidad: Vector3) -> void:
	var atras := (velocidad * -0.035).limit_length(0.5)
	for i in patas.size():
		var p := patas[i]
		var lugar := Vector3(p.punta.x * 0.80, 0.22 + 0.06 * sin(_tiempo * 14.0 + i * 1.7), p.punta.z * 0.80)
		var ideal := esqueleto.global_transform * lugar + atras
		var piso := _suelo_en(ideal).y + p.punta.y
		ideal.y = maxf(ideal.y, piso)
		p.pos = ideal + (p.pos + velocidad * delta - ideal) * exp(-16.0 * delta)
		p.pos.y = maxf(p.pos.y, piso)
		p.t = 1.0


## Pegada: cada pata va a su lugar de descanso, que con el cuerpo dado vuelta queda sobre la superficie.
## Pegada y caminando por la pared o el techo, da pasos de a tres como en el piso, levantando cada
## pata hacia afuera de la superficie. Quieta, las patas se acomodan en su lugar.
func _agarrarse(delta: float) -> void:
	var afuera := global_transform.basis.y.normalized()
	var mueve := (global_position - _pos_previa) / maxf(delta, 0.0001)
	_pos_previa = global_position
	if _pegado < 1.0:  # dándose vuelta: todavía no camina
		for p in patas:
			var meta := esqueleto.global_transform * p.punta
			p.pos = meta + (p.pos - meta) * exp(-14.0 * delta)
			p.t = 1.0
		return
	var rapidez := mueve.length()
	_marcha = lerpf(_marcha, clampf(rapidez / 3.0, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	var duracion := clampf(0.5 / maxf(rapidez, 0.01), 0.075, 0.20)
	var en_el_aire := 0
	var apoya := false
	for p in patas:
		if p.t < 1.0:
			p.t = minf(p.t + delta / duracion, 1.0)
			apoya = apoya or p.t >= 1.0
			p.hasta = esqueleto.global_transform * p.punta + mueve * duracion * 0.85
			p.pos = p.desde.lerp(p.hasta, smoothstep(0.0, 1.0, p.t)) + afuera * sin(p.t * PI) * ALTURA_PASO
			en_el_aire += int(p.t < 1.0)
		elif _estirada(p) > ESTIRADA_MAX:
			p.desde = p.pos
			p.t = 0.0
			en_el_aire += 1
	if apoya:
		_sonar_paso("paso_pared", rapidez)
	if en_el_aire > 0:
		return
	var tolerancia := TOLERANCIA if rapidez > 0.3 else TOLERANCIA_QUIETA
	for g: int in [1 - _ultimo_grupo, _ultimo_grupo]:
		var atraso := 0.0
		for p in patas:
			if p.grupo == g:
				atraso = maxf(atraso, p.pos.distance_to(esqueleto.global_transform * p.punta))
		if atraso > tolerancia:
			for p in patas:
				if p.grupo == g:
					p.desde = p.pos
					p.t = 0.0
			_ultimo_grupo = g
			return


## Al tocar el piso, todas las patas buscan su apoyo y el cuerpo se agacha.
func aterrizar(fuerza: float) -> void:
	Sonidos.tocar(self, "aterriza", lerpf(-12.0, 2.0, fuerza), lerpf(1.15, 0.85, fuerza))
	_aplaste = 0.30 * fuerza
	for p in patas:
		p.desde = p.pos
		p.t = 0.35


# ---- pasos

## Corriendo pisa más fuerte.
func _sonar_paso(nombre: String, rapidez: float) -> void:
	Sonidos.tocar(self, nombre, remap(clampf(rapidez, 1.0, 7.5), 1.0, 7.5, -7.0, 1.0))


func _dar_pasos(delta: float, velocidad: Vector3, rapidez: float) -> void:
	var giro := absf(angle_difference(_giro_previo, global_rotation.y)) / delta
	var apuro := rapidez + giro * 1.2
	var duracion := clampf(0.5 / maxf(apuro, 0.01), 0.075, 0.20)
	var en_aire := [0, 0]
	var apoya := false
	for p in patas:
		if p.t < 1.0:
			p.t = minf(p.t + delta / duracion, 1.0)
			apoya = apoya or p.t >= 1.0
			p.hasta = _apoyo(p, velocidad * duracion * 0.85)
			var s := smoothstep(0.0, 1.0, p.t)
			p.pos = p.desde.lerp(p.hasta, s) + Vector3.UP * sin(p.t * PI) * ALTURA_PASO
			if _estirada(p) > 0.97:  # en el aire nunca se aleja más de lo que da la pata
				var h := _cadera_en_mundo(p)
				p.pos = h + (p.pos - h) * 0.97 / _estirada(p)
			if p.t < 1.0:
				en_aire[p.grupo] += 1
		elif _estirada(p) > ESTIRADA_MAX:  # giro brusco: esta pata no espera su turno
			p.desde = p.pos
			p.t = 0.0
			en_aire[p.grupo] += 1
	if apoya:
		_sonar_paso(Sonidos.pasos, rapidez)
	if en_aire[0] + en_aire[1] > 0:
		return
	# le toca al grupo que no se movió recién, salvo que solo el otro lo necesite
	var tolerancia := TOLERANCIA if apuro > 0.3 else TOLERANCIA_QUIETA
	for g: int in [1 - _ultimo_grupo, _ultimo_grupo]:
		var atraso := 0.0
		for p in patas:
			if p.grupo == g:
				atraso = maxf(atraso, p.pos.distance_to(_apoyo(p, Vector3.ZERO)))
		if atraso > tolerancia:
			for p in patas:
				if p.grupo == g:
					p.desde = p.pos
					p.t = 0.0
			_ultimo_grupo = g
			return


func _cadera_en_mundo(p: Pata) -> Vector3:
	return esqueleto.global_transform * (esqueleto.get_bone_pose(_cuerpo) * esqueleto.get_bone_global_rest(_cuerpo).affine_inverse() * p.cadera)


## Qué parte del largo total está usando la pata: 1 es estirada del todo.
func _estirada(p: Pata) -> float:
	return _cadera_en_mundo(p).distance_to(p.pos) / (p.cadera.distance_to(p.rodilla) + p.rodilla.distance_to(p.punta))


# ---- cuerpo

func _acomodar_cuerpo(delta: float, torso: float) -> void:
	# inclinación según el suelo debajo de cada pata
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var c := Vector3.ZERO
	var d := Vector3.ZERO
	for p in patas:
		var s := _suelo_en(p.pos)
		if p.punta.z > 0: a += s
		else: b += s
		if p.punta.x > 0: c += s
		else: d += s
	var na := patas.filter(func(p: Pata) -> bool: return p.punta.z > 0).size()
	var largo := (a / maxf(na, 1)) - (b / maxf(6 - na, 1))
	var ancho := (c - d) / 3.0
	var n := largo.cross(ancho).normalized()
	if n.y < 0.5:
		n = Vector3.UP
	if _pegado > 0.0:  # pegada o dándose vuelta: el "arriba" es el del cuerpo, no el del piso
		_normal = esqueleto.global_transform.basis.y.normalized()
	else:
		_normal = _normal.lerp(n, 1.0 - exp(-8.0 * delta)).normalized()

	var local := (esqueleto.global_transform.basis.inverse() * _normal).normalized()
	var inclinar := Basis(Quaternion(Vector3.UP, local)) * Basis(Vector3.UP, torso) * Basis(Vector3.RIGHT, _inercia.z - _cabeceo - _vuelo - _perfil.y) * Basis(Vector3.BACK, -_inercia.x)
	_aplaste = lerpf(_aplaste, 0.0, 1.0 - exp(-9.0 * delta))
	_cabeceo = lerpf(_cabeceo, 0.0, 1.0 - exp(-10.0 * delta))
	var respira := sin(_tiempo * 1.9)
	var rebote := respira * 0.012 * (1.0 - _marcha) + sin(_tiempo * 17.0) * 0.018 * _marcha
	var descanso := esqueleto.get_bone_global_rest(_cuerpo)
	esqueleto.set_bone_pose(_cuerpo, Transform3D(inclinar * descanso.basis, descanso.origin + Vector3.UP * (rebote - _aplaste - _perfil.z)))

	# el abdomen se queda un poco atrás al girar
	var giro := 0.0 if _pegado > 0.0 else angle_difference(_giro_previo, global_rotation.y) / delta
	_giro_previo = global_rotation.y
	_cola = lerpf(_cola, clampf(-giro * 0.06, -0.25, 0.25), 1.0 - exp(-7.0 * delta))
	_alza = lerpf(_alza, cola_alta, 1.0 - exp(-RAPIDEZ_COLA * delta))
	_girar(_abdomen, Basis(Vector3.UP, _cola) * Basis(Vector3.RIGHT, respira * 0.02 + _alza))
	for i in 2:
		_girar(_palpos[i], Basis(Vector3.RIGHT, sin(_tiempo * 3.1 + i * 2.2) * 0.07))


## Gira un hueso hijo del cuerpo, con ejes de la araña.
func _girar(hueso: int, giro: Basis) -> void:
	var padre := esqueleto.get_bone_global_rest(_cuerpo)
	var descanso := esqueleto.get_bone_global_rest(hueso)
	esqueleto.set_bone_pose(hueso, padre.affine_inverse() * Transform3D(giro * descanso.basis, descanso.origin))


# ---- katana: los dos brazos van a donde está el mango

func _empunar(katana: Transform3D) -> void:
	var cuerpo := esqueleto.get_bone_pose(_cuerpo)
	var descanso := esqueleto.get_bone_global_rest(_cuerpo).affine_inverse()
	esqueleto.set_bone_pose(_katana, descanso * katana * esqueleto.get_bone_global_rest(_katana))
	katana_en_mundo = esqueleto.global_transform * cuerpo * descanso * katana
	for p in brazos:
		p.pos = katana_en_mundo * p.punta
	var torso := esqueleto.global_transform * cuerpo * descanso
	brazos[1].pos = brazos[1].pos.lerp(torso * mano_libre, suelta)
	mano_en_mundo = Transform3D(torso.basis, brazos[1].pos)
	for p in brazos:
		_doblar(p)


# ---- doblar cada pata hasta su apoyo

func _doblar(p: Pata) -> void:
	var cuerpo := esqueleto.get_bone_pose(_cuerpo)
	var mover := cuerpo * esqueleto.get_bone_global_rest(_cuerpo).affine_inverse()
	var h := mover * p.cadera
	var f := esqueleto.global_transform.affine_inverse() * p.pos
	var a := p.cadera.distance_to(p.rodilla)
	var b := p.rodilla.distance_to(p.punta)
	var linea := f - h
	var largo := clampf(linea.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	var dir := linea.normalized()
	f = h + dir * largo
	# la rodilla se dobla hacia el mismo lado que en el modelo original
	var arriba := (mover.basis * _codo(p.cadera, p.rodilla, p.punta))
	arriba = (arriba - dir * arriba.dot(dir)).normalized()
	var x := (a * a - b * b + largo * largo) / (2.0 * largo)
	var k := h + dir * x + arriba * sqrt(maxf(a * a - x * x, 0.0))

	var normal0 := (p.rodilla - p.cadera).cross(p.punta - p.rodilla).normalized()
	var normal1 := (k - h).cross(f - k).normalized()
	var femur := Transform3D(_giro(p.rodilla - p.cadera, normal0, k - h, normal1) * esqueleto.get_bone_global_rest(p.femur).basis, h)
	var tibia := Transform3D(_giro(p.punta - p.rodilla, normal0, f - k, normal1) * esqueleto.get_bone_global_rest(p.tibia).basis, k)
	esqueleto.set_bone_pose(p.femur, cuerpo.affine_inverse() * femur)
	esqueleto.set_bone_pose(p.tibia, femur.affine_inverse() * tibia)


func _codo(h: Vector3, k: Vector3, f: Vector3) -> Vector3:
	var dir := (f - h).normalized()
	var v := k - h
	return (v - dir * v.dot(dir)).normalized()


func _giro(dir0: Vector3, n0: Vector3, dir1: Vector3, n1: Vector3) -> Basis:
	dir0 = dir0.normalized()
	dir1 = dir1.normalized()
	return Basis(dir1, n1, dir1.cross(n1)) * Basis(dir0, n0, dir0.cross(n0)).transposed()


# ---- aspecto

func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	var tipo := original.resource_name.get_slice(".", 0)
	var b: Vector2 = BRILLO.get(tipo, Vector2(0.0, 0.95))
	malla.material_override = EstiloComic.pintura(original.albedo_texture, Color.WHITE, b.x, b.y)
	EstiloComic.agregar_tinta_animada(malla, TINTA.get(tipo, 2.5), 5.6)
