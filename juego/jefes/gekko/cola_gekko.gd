class_name ColaGekko
extends Node3D
## La cola de Yamori después de soltarla: cae donde estaba, da un golpe seco contra el piso y queda tirada, con el farol
## volcado al lado y prendido. No pelea ni se le pega: es la única luz que queda, y se apaga cuando se muere él.

const GRAVEDAD := 45.0
## Cuánto rebota al caer, y cuánto se corre para atrás.
const REBOTA := 0.32
const SE_CORRE := 1.6
## Al caer se afloja; después se sacude un poco, cada vez menos, sin despegarse del piso.
const AFLOJA := 9.0
const SACUDE := 0.30
const SACUDE_DURA := 1.6
## A qué altura queda el medio de la base y el de la punta: es el grosor de la cola.
const BASE := 0.62
const PUNTA := 0.20
## La ese que hace en el piso: para dónde va cada tramo, en radianes.
const TIRADA := [0.0, 0.22, 0.42, 0.40, 0.10, -0.30, -0.62]
const LARGO := 9.0
const FAROL_ALTO := 0.62

var modelo := ModeloGekko.new()

var _de: ModeloGekko
var _t := 0.0
var _alto := 0.0
var _cae := -6.0            # el corte la despega apenas
var _toco := -1.0           # cuándo tocó el piso
var _floja := 0.0
var _rumbo := Vector3.BACK  # para dónde queda tirada
var _tramo: Array[float] = []


func _init(de: ModeloGekko) -> void:
	_de = de


func _ready() -> void:
	modelo.solo = ModeloGekko.DE_LA_COLA
	modelo.add_child(preload("res://jefes/gekko/gekko.glb").instantiate())
	add_child(modelo)
	global_transform = _de.global_transform
	modelo.copiar(_de)
	modelo.encima = _aflojar
	modelo.farol.plantar()
	modelo.farol.llevar(_de.farol.centro())
	var base := modelo.hueso("cola1")
	_alto = base.y
	for i in range(1, 8):
		_tramo.append(modelo.hueso("cola%d" % i).distance_to(_hasta(i)))
	_rumbo = _libre(base, (modelo.farol.nace() - base) * Vector3(1, 0, 1))


## Para el lado que apuntaba, o el más parecido donde entre entera.
func _libre(base: Vector3, va: Vector3) -> Vector3:
	va = va.normalized() if va.length() > 0.3 else -global_basis.z
	var zona := Terrario.INTERIOR.grow(-1.0)
	for i in 13:
		var d := va.rotated(Vector3.UP, PI / 12.0 * i * (1.0 if i % 2 else -1.0))
		var p := base + d * (LARGO + SE_CORRE)
		if zona.has_point(Vector3(p.x, 2.0, p.z)):
			return d
	return va


func _hasta(i: int) -> Vector3:
	return modelo.hueso("cola%d" % (i + 1)) if i < 7 else modelo.farol.nace()


func _physics_process(delta: float) -> void:
	_t += delta
	_caer(delta)
	_floja = lerpf(_floja, 1.0, 1.0 - exp(-AFLOJA * delta))
	# el farol cae al lado de la punta, volcado
	var punta := modelo.farol.nace()
	var volcado := punta + _rumbo.rotated(Vector3.UP, -0.95) * (modelo.farol.corta * 0.75 + FarolGekko.CENTRO)
	volcado = volcado.clamp(Terrario.INTERIOR.position + Vector3.ONE * FAROL_ALTO, Terrario.INTERIOR.end - Vector3.ONE * FAROL_ALTO)
	volcado.y = FAROL_ALTO
	modelo.farol.llevar(modelo.farol.centro().lerp(volcado, 1.0 - exp(-9.0 * delta)))
	modelo.pasar(delta)


func _caer(delta: float) -> void:
	if _alto <= BASE and _toco >= 0.0 and _cae == 0.0:
		return
	_cae += GRAVEDAD * delta
	_alto -= _cae * delta
	global_position += _rumbo * SE_CORRE * maxf(1.0 - _t / 0.5, 0.0) * delta * 4.0
	if _alto > BASE:
		return
	_alto = BASE
	if _toco < 0.0:
		_toco = _t
		_cae *= -REBOTA
		Sonidos.tocar(self, "sapo_seco", 3.0, 0.85)
		get_tree().call_group("camara_accion", "sacudir", 0.12)
	else:
		_cae = 0.0


## Lo que se le suma a la pose de cuando se soltó: cada tramo se acuesta en el piso, y la base queda apoyada.
func _aflojar() -> void:
	var sacude := 0.0
	if _toco >= 0.0:
		sacude = SACUDE * pow(maxf(1.0 - (_t - _toco) / SACUDE_DURA, 0.0), 2.0)
	for i in range(1, 8):
		var baja := (BASE - PUNTA) / 7.0 / _tramo[i - 1]
		var gira: float = TIRADA[i - 1] + sacude * i / 7.0 * sin(_t * 17.0 - i * 0.9)
		var va := (global_basis.inverse() * (_rumbo.rotated(Vector3.UP, gira) - Vector3.UP * baja)).normalized()
		var ahora := (modelo.to_local(_hasta(i)) - modelo.to_local(modelo.hueso("cola%d" % i))).normalized()
		var eje := ahora.cross(va)
		if eje.length() > 0.0001:
			modelo.torcer("cola%d" % i, eje.normalized(), ahora.angle_to(va) * _floja)
	modelo.position.y += _alto - modelo.hueso("cola1").y


## Se murió él: el farol se apaga.
func apagarse() -> void:
	modelo.farol.prendido = false
