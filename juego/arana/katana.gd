class_name KatanaArana
extends Node
## Los golpes de la araña: tres cortes que se encadenan. Mueve la katana, y los brazos la siguen.

signal cortando

## Cada pose: dónde está la mano, hacia dónde apunta la hoja y hacia dónde mira el filo.
## Ejes de la araña: +Z adelante, +X su izquierda.
const GOLPES := [
	{ # de arriba a la izquierda hacia abajo a la derecha
		"dano": 10.0, "fuerza": 1.0, "prep": 0.15, "corte": 0.11, "vuelta": 0.30, "impulso": 3.5, "torso": [0.35, -0.35],
		"poses": [[Vector3(0.30, 1.15, 0.80), Vector3(0.60, 0.75, -0.30), Vector3(0.2, 0.3, 1)],
			[Vector3(0.05, 1.00, 1.15), Vector3(0.20, 0.30, 1.0), Vector3(-0.7, -0.6, 0.2)],
			[Vector3(-0.25, 0.80, 0.95), Vector3(-0.85, -0.05, 0.50), Vector3(-0.4, -0.5, -0.7)]],
	},
	{ # vuelve de derecha a izquierda, parejo
		"dano": 10.0, "fuerza": 1.0, "prep": 0.13, "corte": 0.11, "vuelta": 0.30, "impulso": 3.5, "torso": [-0.40, 0.35],
		"poses": [[Vector3(-0.28, 0.90, 0.85), Vector3(-0.95, 0.20, -0.10), Vector3(0, 0, 1)],
			[Vector3(0.0, 0.90, 1.18), Vector3(0.0, 0.08, 1.0), Vector3(1, 0, 0)],
			[Vector3(0.28, 0.95, 0.92), Vector3(0.95, 0.15, 0.20), Vector3(0.2, 0, -1)]],
	},
	{ # de arriba hacia abajo, pesado
		"dano": 25.0, "fuerza": 1.7, "prep": 0.27, "corte": 0.10, "vuelta": 0.45, "impulso": 5.0, "torso": [0.0, 0.0],
		"poses": [[Vector3(0.0, 1.55, 0.70), Vector3(0.05, 0.75, -0.65), Vector3(0, 0.65, 0.75)],
			[Vector3(0.0, 1.35, 1.10), Vector3(0.0, 0.70, 0.72), Vector3(0, -0.72, 0.70)],
			[Vector3(0.0, 0.85, 1.15), Vector3(0.0, -0.10, 1.0), Vector3(0, -1, -0.1)]],
	},
	{ # cayendo sobre alguien: empieza igual que el anterior y termina clavando hacia abajo
		"dano": 25.0, "fuerza": 1.7, "prep": 0.27, "corte": 0.10, "vuelta": 0.45, "impulso": 0.0, "torso": [0.0, 0.0],
		"poses": [[Vector3(0.0, 1.55, 0.70), Vector3(0.05, 0.75, -0.65), Vector3(0, 0.65, 0.75)],
			[Vector3(0.0, 1.10, 1.15), Vector3(0.0, 0.0, 1.0), Vector3(0, -1, 0)],
			[Vector3(0.0, 0.65, 1.00), Vector3(0.0, -1.0, -0.15), Vector3(0, 0.15, -1)]],
	},
]
## Los que se encadenan en el piso son los primeros. Los otros dos salen en el aire.
const CADENA := 3
const EN_CAIDA := 2
const CLAVADA := 3
const MANO := Vector3(0.14, 0.66, 1.06)
const HOJA := Vector3(0.50, 0.86, 0.12)
const FILO := Vector3(0.86, -0.50, 0.0)
## Desde qué momento de la vuelta se puede encadenar el golpe siguiente.
const ENLACE := 0.06
## Un toque hecho un poco antes de tiempo igual cuenta.
const MEMORIA := 0.35
const ALCANCE_AYUDA := 4.6

const SONIDO := preload("res://combate/sonidos/corte.wav")

## Qué tan rápido vuelve la katana a su lugar cuando no corta, y cuando se levanta para defender.
const RAPIDEZ_VOLVER := 12.0
const RAPIDEZ_DEFENSA := 60.0

var golpe := -1            ## -1 = sin atacar
var bloqueada := false     ## mientras defiende o está aturdida, no arranca ningún corte
var en_aire := false
## Si el corte salió en el aire, la katana queda en alto mientras esto sea verdadero.
var esperar := false
## Hay alguien justo abajo: en vez de cortar adelante, clava.
var hacia_abajo := false
## Los cortes que salen en el aire pegan esto más fuerte. Lo pone arana.gd según de qué altura cae.
## Cayendo de alto (más de 1) no espera a tener a alguien abajo: clava en seguida y baja clavando
## hasta el piso, así el espadazo fuerte arranca al apretar y no recién al llegar.
var fuerza_caida := 1.0
## Cayendo de alto, la katana sube en esta parte del tiempo de siempre.
const PREP_CAYENDO := 0.55
var _cayendo := false
var _t := 0.0
var _pedido := 0.0
var _desde_mano := MANO
var _desde_giro := Quaternion.IDENTITY
var _desde_torso := 0.0
var _mano := MANO
var _giro := Quaternion.IDENTITY
var _torso := 0.0
var _cortando := false
var _meta_mano := MANO
var _meta_giro := Quaternion.IDENTITY
var _rapidez := RAPIDEZ_VOLVER
var _rebote := 0.0
var _medio := Vector3.ZERO
var _sonido := AudioStreamPlayer.new()

@onready var filo: Filo = $Filo
@onready var arana: Node3D = get_parent()


func _ready() -> void:
	_sonido.stream = SONIDO
	_sonido.volume_db = -6.0
	add_child(_sonido)
	filo.impacto.connect(func(_z: ZonaGolpeable, g: Golpe) -> void: Impacto.mostrar(arana.get_parent(), g))


func atacar() -> void:
	_pedido = MEMORIA


func atacando() -> bool:
	return golpe >= 0


## La hoja ya salió y todavía no terminó de cortar.
func en_corte() -> bool:
	return golpe >= 0 and _t >= GOLPES[golpe].prep and _t < GOLPES[golpe].prep + GOLPES[golpe].corte


## Corta el golpe por la mitad. La katana vuelve sola a su lugar.
func cancelar() -> void:
	golpe = -1
	_pedido = 0.0
	filo.terminar()


## Lleva la katana a una postura. Hay que llamarla en cada paso; si no, vuelve a descansar.
func sostener(mano: Vector3, hoja: Vector3, corte: Vector3) -> void:
	_meta_mano = mano
	_meta_giro = _orientar([mano, hoja, corte])
	_rapidez = RAPIDEZ_DEFENSA


## El golpe desviado empuja la katana un instante.
func rebotar() -> void:
	_mano += Vector3(0.0, 0.10, -0.16)
	_giro = Quaternion(Vector3.RIGHT, -0.45) * _giro
	_rebote = 0.16


func medio_de_la_hoja() -> Vector3:
	return _medio


## En la preparación todavía se puede girar; después el golpe ya salió.
func puede_girar() -> bool:
	return golpe < 0 or _t < GOLPES[golpe].prep


func actualizar(delta: float) -> void:
	_pedido -= delta
	if golpe >= 0:
		_t += delta
		var g: Dictionary = GOLPES[golpe]
		if _cayendo and esperar and fuerza_caida <= 1.0 and _t >= g.prep and not _cortando:
			_t = g.prep - 0.001
		elif _cayendo and not _cortando and golpe == EN_CAIDA and (hacia_abajo or fuerza_caida > 1.0) and _t >= g.prep * PREP_CAYENDO:
			golpe = CLAVADA
			g = GOLPES[golpe]
		elif golpe == CLAVADA and en_aire:  # sigue clavando hasta tocar el piso
			_t = minf(_t, g.prep + g.corte - 0.001)
		if _pedido > 0.0 and _t >= g.prep + g.corte + ENLACE:
			_empezar((golpe + 1) % CADENA)
		elif _t >= g.prep + g.corte + g.vuelta:
			golpe = -1
			_mano = MANO
			_giro = Quaternion.IDENTITY
			_torso = 0.0
	elif _pedido > 0.0 and not bloqueada:
		_empezar(0)
	if golpe >= 0:
		_animar()
	else:
		_descansar(delta)


## Cómo se movió la katana respecto de su lugar de descanso.
func pose() -> Transform3D:
	var b := Basis(_giro)
	return Transform3D(b, _mano - b * MANO)


func torso() -> float:
	return _torso


func despues_de_mover(katana: Transform3D) -> void:
	var hoja := HOJA.normalized()
	_medio = katana * (MANO + hoja * 1.0)
	filo.mover(katana * (MANO + hoja * 0.40), katana * (MANO + hoja * 1.82))


func _empezar(n: int) -> void:
	_cayendo = en_aire
	golpe = EN_CAIDA if _cayendo else n
	_t = 0.0
	_pedido = 0.0
	_cortando = false
	filo.terminar()
	_desde_mano = _mano
	_desde_giro = _giro
	_desde_torso = _torso
	apuntar()


## Sin cortar: va hacia la postura pedida, o hacia su lugar de descanso.
func _descansar(delta: float) -> void:
	_rebote -= delta
	var s := 1.0 - exp(-(RAPIDEZ_VOLVER if _rebote > 0.0 else _rapidez) * delta)
	_mezclar(_mano, _giro, _meta_mano, _meta_giro, s)
	_torso = lerpf(_torso, 0.0, s)
	_meta_mano = MANO
	_meta_giro = Quaternion.IDENTITY
	_rapidez = RAPIDEZ_VOLVER


func _animar() -> void:
	var g: Dictionary = GOLPES[golpe]
	var p: Array = g.poses
	if _t < g.prep:
		var s := ease(_t / g.prep, 0.4)
		_mezclar(_desde_mano, _desde_giro, p[0][0], _orientar(p[0]), s)
		_torso = lerpf(_desde_torso, g.torso[0], s)
	elif _t < g.prep + g.corte:
		if not _cortando:
			_cortando = true
			var extra := fuerza_caida if _cayendo else 1.0
			filo.empezar(Golpe.new(g.dano * extra, g.fuerza * sqrt(extra), arana))
			if extra > 1.5:
				var cam := get_tree().get_first_node_in_group("camara_accion")
				if cam:
					cam.sacudir(0.12 * extra)
			_sonido.pitch_scale = randf_range(0.95, 1.1) / sqrt(g.fuerza)
			_sonido.play()
			cortando.emit()
		var s: float = (_t - g.prep) / g.corte * 2.0
		var i := mini(int(s), 1)
		_mezclar(p[i][0], _orientar(p[i]), p[i + 1][0], _orientar(p[i + 1]), s - i)
		_torso = lerpf(g.torso[0], g.torso[1], s / 2.0)
	else:
		filo.terminar()
		var s: float = (_t - g.prep - g.corte) / g.vuelta
		s = smoothstep(0.25, 1.0, s)
		_mezclar(p[2][0], _orientar(p[2]), MANO, Quaternion.IDENTITY, s)
		_torso = lerpf(g.torso[1], 0.0, s)


func _mezclar(m0: Vector3, g0: Quaternion, m1: Vector3, g1: Quaternion, s: float) -> void:
	_mano = m0.lerp(m1, s)
	_giro = g0.slerp(g1, s)


func _orientar(pose_: Array) -> Quaternion:
	return (_marco(pose_[1], pose_[2]) * _marco(HOJA, FILO).transposed()).get_rotation_quaternion()


func _marco(hoja: Vector3, corte: Vector3) -> Basis:
	var y := hoja.normalized()
	var x := (corte - y * corte.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


## Si hay alguien cerca y adelante, la araña gira hacia él. Con un enemigo fijado, siempre gira hacia ese.
func apuntar() -> void:
	var mejor := ALCANCE_AYUDA
	var fijado: Node3D = arana.fijado if is_instance_valid(arana.fijado) else null
	if fijado:
		var f := fijado.global_position - arana.global_position
		if Vector2(f.x, f.z).length() > 0.8:
			arana.mirar_hacia(Vector2(f.x, f.z))
	for zona: Node3D in get_tree().get_nodes_in_group("objetivos"):
		if arana.is_ancestor_of(zona) or (fijado and not fijado.is_ancestor_of(zona)):
			continue
		var d := zona.global_position - arana.global_position
		d.y = 0.0
		if d.length() < mejor and (fijado or arana.global_basis.z.angle_to(d) < deg_to_rad(70)):
			mejor = d.length()
			arana.mirar_hacia(Vector2(d.x, d.z))
