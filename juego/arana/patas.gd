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

class Pata extends Pierna:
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
var _adelante := 0              # cuántas patas hay adelante
## Lleva puntos del modelo en descanso a donde está la katana ahora.
var katana_en_mundo := Transform3D.IDENTITY
## La mano izquierda suelta la katana y va a "mano_libre" (ejes del modelo). "suelta" va de 0 (en la
## katana) a 1. Se pone en cada paso; la usa moscas.gd para comer.
var suelta := 0.0
var mano_libre := Vector3.ZERO
## Dónde quedó esa mano en el mundo, con los ejes del cuerpo.
var mano_en_mundo := Transform3D.IDENTITY
var _cuerpo: int
var _cuerpo_quieto: Transform3D   # el cuerpo en descanso, y al revés
var _desde_cuerpo: Transform3D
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
## Cuánto tira la cola al costado, en radianes (positivo, a su derecha). También la pone arana.gd, para el farolazo.
var cola_al_costado := 0.0
var _coletea := 0.0
const RAPIDEZ_COLA := 45.0
const RAPIDEZ_COLETAZO := 45.0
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
## Lo mismo, girando para pegarle o desviarle a alguien.
const RAPIDEZ_PASAR_PELEANDO := 28.0
const SALTO_LUGAR := 0.15
const SALTO_GIRO := 0.05
var _pared_previa := Transform3D.IDENTITY
var _falta_lugar := Vector3.ZERO
var _falta_giro := Quaternion.IDENTITY
var _apuro := 0.0               # cuánto le queda de girar rápido
## Colgando de un hilo, cabeza abajo (arana/bajada.gd): "pared" es dónde va este nodo, el cuerpo no se mueve de donde está.
var colgando := false
## Cuánto abre las patas (0: van para atrás con la caída; 1: abiertas), y cuánto hilo soltó: con las de atrás lo va pasando.
var abre := 1.0
var hilo := 0.0
## De 0 a 1: suelta el hilo y busca el piso con todas.
var cae := 0.0
## La punta del abdomen, de donde sale el hilo, y en cuánto de hilo da una pasada cada pata de atrás.
const PUNTA_COLA := Vector3(0, 0.82, -1.62)
const PASADA := 1.1
## Dónde van las patas colgando, del lado derecho: abiertas, y cayendo. Las de adelante y las del medio.
const COLGADA_ABIERTA: Array[Vector3] = [Vector3(1.10, 0.62, 1.55), Vector3(1.72, 0.50, 0.25)]
const COLGADA_CAYENDO: Array[Vector3] = [Vector3(1.20, 1.35, -0.45), Vector3(1.15, 1.10, -1.15)]
var _puntas_colgada: Array[Vector3] = []
## Se inclina hacia donde arranca o dobla, y se echa atrás al frenar. Radianes por unidad de aceleración.
const INERCIA := 0.005
const INERCIA_MAX := 0.13
var _inercia := Vector3.ZERO
var _velocidad_previa := Vector3.ZERO
var _voltea := false


## Cuánto se ve la katana: 0 mientras es el abanico de Kuroyama. La pone trofeos/abanico.gd.
var tamano_katana := 1.0


func _ready() -> void:
	_base = transform
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	_cuerpo = esqueleto.find_bone("cuerpo")
	_cuerpo_quieto = esqueleto.get_bone_global_rest(_cuerpo)
	_desde_cuerpo = _cuerpo_quieto.affine_inverse()
	_abdomen = esqueleto.find_bone("abdomen")
	_katana = esqueleto.find_bone("katana")
	_palpos = [esqueleto.find_bone("palpo_a"), esqueleto.find_bone("palpo_b")]
	for g in 2:
		for nombre: String in GRUPOS[g]:
			var p := _crear(nombre)
			p.grupo = g
			patas.append(p)
			_adelante += int(p.punta.z > 0)
	brazos = [_crear("brazo_a"), _crear("brazo_b")]
	apoyar()


func _crear(nombre: String) -> Pata:
	var p := Pata.new()
	p.medir(esqueleto, esqueleto.find_bone(nombre + "_femur"), esqueleto.find_bone(nombre + "_tibia"), esqueleto.find_bone(nombre + "_pie"))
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


## Va dando una vuelta en el aire: el cuerpo gira entero con ella y las patas se juntan. Hay que llamarla en cada paso.
func voltear() -> void:
	_voltea = true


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
	if not colgando:
		_puntas_colgada.clear()
	var parada := Transform3D(Basis(Vector3.UP, _perfil.x), _base.origin)
	if colgando:
		global_transform = pared
		_pared_previa = Transform3D()
	elif _pegado > 0.0:
		var arriba := (get_parent() as Node3D).global_transform * parada
		_seguir_pared(delta)
		var agarrada := Transform3D(Basis(_falta_giro) * pared.basis * Basis(Vector3.UP, _perfil.x), pared.origin + _falta_lugar)
		global_transform = arriba.interpolate_with(agarrada, smoothstep(0.0, 1.0, _pegado))
	else:
		transform = parada
		_pared_previa = Transform3D()
	_sentir_inercia(delta, velocidad)
	var rapidez := velocidad.length()
	_marcha = lerpf(_marcha, clampf(rapidez / 3.0, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	_vuelo = lerpf(_vuelo, clampf(velocidad.y * 0.045, -0.45, 0.6) if en_aire else 0.0, 1.0 - exp(-9.0 * delta))
	if colgando:
		_descolgarse(delta)
	elif pegada:
		_agarrarse(delta)
	elif _voltea:
		_hacerse_bolita(delta)
	elif en_aire:
		_recoger(delta, velocidad)
	else:
		_dar_pasos(delta, velocidad, rapidez)
	_acomodar_cuerpo(delta, torso)
	_voltea = false
	_empunar(katana)
	_doblar(patas)


## Colgada, gira hacia el enemigo más rápido que al trepar.
func apurar_giro() -> void:
	_apuro = 0.25


## Cuánto está girada de perfil respecto del frente de la araña.
func giro_de_perfil() -> float:
	return _perfil.x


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
	_apuro -= delta
	var queda := exp(-(RAPIDEZ_PASAR_PELEANDO if _apuro > 0.0 else RAPIDEZ_PASAR) * delta)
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
	var alto := ((get_parent() as Node3D).global_transform * _base.origin).y
	var r := _rayo(Vector3(punto.x, alto + 1.5, punto.z), Vector3(punto.x, alto - 40.0, punto.z), capas_suelo)
	return r.position if r else Vector3(punto.x, alto, punto.z)


## Altura del suelo justo en el centro.
func suelo_debajo() -> float:
	return _suelo_en(_de_pie().origin).y


## Parada a medias en un borde: para qué lado está el vacío. Cero si está todo alrededor.
func hacia_el_hueco() -> Vector3:
	var suma := Vector3.ZERO
	var centro := _de_pie().origin
	for i in 16:  # apenas más ancho que el choque del cuerpo
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0) * 1.6
		if centro.y - _suelo_en(centro + d).y > 0.0:
			suma += d
	return suma.normalized() if suma.length() > 0.5 else Vector3.ZERO


## Altura media del suelo debajo del cuerpo. Lo que está mucho más abajo es el vacío de un borde y no cuenta.
func altura_del_suelo() -> float:
	var centro := suelo_debajo()
	var suma := centro
	var pie := _de_pie()
	for d: Vector3 in [Vector3(0.8, 0, 0.8), Vector3(-0.8, 0, 0.8), Vector3(0.8, 0, -0.8), Vector3(-0.8, 0, -0.8)]:
		var y := _suelo_en(pie * d).y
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


## Dando la vuelta, las patas van pegadas al cuerpo y giran con él.
func _hacerse_bolita(delta: float) -> void:
	for p in patas:
		var ideal := esqueleto.global_transform * Vector3(p.punta.x * 0.62, 0.42, p.punta.z * 0.62)
		p.pos = ideal + (p.pos - ideal) * exp(-30.0 * delta)
		p.t = 1.0


## De dónde sale el hilo ahora, en el mundo.
func punta_cola() -> Vector3:
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(_abdomen) * esqueleto.get_bone_global_rest(_abdomen).affine_inverse() * PUNTA_COLA


## Cabeza abajo en el hilo: las de adelante y las del medio, abiertas en el aire; las dos de atrás lo van pasando, una y una.
func _descolgarse(delta: float) -> void:
	var recien := _puntas_colgada.is_empty()
	for i in patas.size():
		var p := patas[i]
		var lado := signf(p.punta.x)
		var de_atras := p.punta.z < -1.0
		var meta: Vector3
		if de_atras:
			var u := fposmod(hilo / PASADA + (0.5 if lado > 0.0 else 0.0), 1.0)
			# agarrada, el hilo se la lleva para arriba; después vuelve por afuera a buscar más abajo
			var sube := u / 0.6 if u < 0.6 else 1.0 - smoothstep(0.6, 1.0, u)
			var afuera := 0.0 if u < 0.6 else sin(PI * (u - 0.6) / 0.4)
			var pasa := Vector3(lado * (0.05 + 0.40 * afuera), PUNTA_COLA.y + 0.22 * afuera, lerpf(-1.80, -2.30, sube))
			meta = pasa.lerp(Vector3(lado * 0.10, PUNTA_COLA.y, -2.35), 1.0 - abre)
		else:
			var cual := 0 if p.punta.z > 0.0 else 1
			meta = COLGADA_CAYENDO[cual].lerp(COLGADA_ABIERTA[cual], abre)
			meta.x *= lado
			meta += Vector3(0.05 * sin(_tiempo * 1.7 + i * 1.9), 0.07 * sin(_tiempo * 2.3 + i * 2.4), 0.05 * cos(_tiempo * 2.0 + i)) * abre
		meta = meta.lerp(p.punta * Vector3(0.95, 1.0, 0.95), smoothstep(0.0, 1.0, cae))
		if recien:
			_puntas_colgada.append(meta)
		else:
			_puntas_colgada[i] = _puntas_colgada[i].lerp(meta, 1.0 - exp(-(24.0 if de_atras else 13.0) * delta))
		p.pos = esqueleto.global_transform * _puntas_colgada[i]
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
	var levantadas := [0, 0]
	var apoya := false
	for p in patas:
		if p.t < 1.0:
			p.t = minf(p.t + delta / duracion, 1.0)
			apoya = apoya or p.t >= 1.0
			p.hasta = _apoyo(p, velocidad * duracion * 0.85)
			var s := smoothstep(0.0, 1.0, p.t)
			p.pos = p.desde.lerp(p.hasta, s) + Vector3.UP * sin(p.t * PI) * ALTURA_PASO
			var estirada := _estirada(p)
			if estirada > 0.97:  # en el aire nunca se aleja más de lo que da la pata
				var h := _cadera_en_mundo(p)
				p.pos = h + (p.pos - h) * 0.97 / estirada
			if p.t < 1.0:
				levantadas[p.grupo] += 1
		elif _estirada(p) > ESTIRADA_MAX:  # giro brusco: esta pata no espera su turno
			p.desde = p.pos
			p.t = 0.0
			levantadas[p.grupo] += 1
	if apoya:
		_sonar_paso(Sonidos.pasos, rapidez)
	if levantadas[0] + levantadas[1] > 0:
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
	return esqueleto.global_transform * (esqueleto.get_bone_pose(_cuerpo) * _desde_cuerpo * p.cadera)


## Qué parte del largo total está usando la pata: 1 es estirada del todo.
func _estirada(p: Pata) -> float:
	return _cadera_en_mundo(p).distance_to(p.pos) / p.largo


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
	var largo := a / maxf(_adelante, 1) - b / maxf(patas.size() - _adelante, 1)
	var ancho := (c - d) / 3.0
	var n := largo.cross(ancho).normalized()
	if n.y < 0.5:
		n = Vector3.UP
	if _pegado > 0.0 or _voltea or colgando:  # pegada o dándose vuelta: el "arriba" es el del cuerpo, no el del piso
		_normal = esqueleto.global_transform.basis.y.normalized()
	else:
		_normal = _normal.lerp(n, 1.0 - exp(-8.0 * delta)).normalized()

	var local := (esqueleto.global_transform.basis.inverse() * _normal).normalized()
	var inclinar := Basis(Quaternion(Vector3.UP, local)) * Basis(Vector3.UP, torso) * Basis(Vector3.RIGHT, _inercia.z - _cabeceo - _vuelo - _perfil.y) * Basis(Vector3.BACK, -_inercia.x)
	_aplaste = lerpf(_aplaste, 0.0, 1.0 - exp(-9.0 * delta))
	_cabeceo = lerpf(_cabeceo, 0.0, 1.0 - exp(-10.0 * delta))
	var respira := sin(_tiempo * 1.9)
	var rebote := respira * 0.012 * (1.0 - _marcha) + sin(_tiempo * 17.0) * 0.018 * _marcha
	esqueleto.set_bone_pose(_cuerpo, Transform3D(inclinar * _cuerpo_quieto.basis, _cuerpo_quieto.origin + Vector3.UP * (rebote - _aplaste - _perfil.z)))

	# el abdomen se queda un poco atrás al girar
	var giro := 0.0 if _pegado > 0.0 or _voltea or colgando else angle_difference(_giro_previo, global_rotation.y) / delta
	_giro_previo = global_rotation.y
	_cola = lerpf(_cola, clampf(-giro * 0.06, -0.25, 0.25), 1.0 - exp(-7.0 * delta))
	_alza = lerpf(_alza, cola_alta, 1.0 - exp(-RAPIDEZ_COLA * delta))
	_coletea = lerpf(_coletea, cola_al_costado, 1.0 - exp(-RAPIDEZ_COLETAZO * delta))
	_girar(_abdomen, Basis(Vector3.UP, _cola + _coletea) * Basis(Vector3.RIGHT, respira * 0.02 + _alza))
	for i in 2:
		_girar(_palpos[i], Basis(Vector3.RIGHT, sin(_tiempo * 3.1 + i * 2.2) * 0.07))


## Gira un hueso hijo del cuerpo, con ejes de la araña.
func _girar(hueso: int, giro: Basis) -> void:
	var descanso := esqueleto.get_bone_global_rest(hueso)
	esqueleto.set_bone_pose(hueso, _desde_cuerpo * Transform3D(giro * descanso.basis, descanso.origin))


# ---- katana: los dos brazos van a donde está el mango

func _empunar(katana: Transform3D) -> void:
	esqueleto.set_bone_pose(_katana, _desde_cuerpo * katana * KatanaArana.agrandada(tamano_katana) * esqueleto.get_bone_global_rest(_katana))
	var torso := esqueleto.global_transform * esqueleto.get_bone_pose(_cuerpo) * _desde_cuerpo
	katana_en_mundo = torso * katana
	for p in brazos:
		p.pos = katana_en_mundo * p.punta
	brazos[1].pos = brazos[1].pos.lerp(torso * mano_libre, suelta)
	mano_en_mundo = Transform3D(torso.basis, brazos[1].pos)
	_doblar(brazos)


## Dobla cada pata hasta su apoyo.
func _doblar(cuales: Array[Pata]) -> void:
	var cuerpo := esqueleto.get_bone_pose(_cuerpo)
	var mover := cuerpo * _desde_cuerpo
	var al_cuerpo := cuerpo.affine_inverse()
	var al_modelo := esqueleto.global_transform.affine_inverse()
	for p in cuales:
		p.doblar(mover, al_modelo * p.pos)
		esqueleto.set_bone_pose(p.femur, al_cuerpo * p.femur_doblado)
		esqueleto.set_bone_pose(p.tibia, p.femur_doblado.affine_inverse() * p.tibia_doblada)


# ---- aspecto

func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	var tipo := original.resource_name.get_slice(".", 0)
	var b: Vector2 = BRILLO.get(tipo, Vector2(0.0, 0.95))
	malla.material_override = EstiloComic.pintura(original.albedo_texture, Color.WHITE, b.x, b.y)
	EstiloComic.agregar_tinta_animada(malla, TINTA.get(tipo, 2.5), 5.6)
