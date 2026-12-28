class_name BajadaArana
extends Node
## Cómo entra la araña a una pelea: se descuelga del techo cabeza abajo, con el hilo saliéndole de la cola, como una araña de
## verdad. Cae rápido, frena de golpe y el hilo cede; baja despacio pasándolo con las patas de atrás mientras gira hasta quedar de
## frente al jefe; se queda quieta, suelta el hilo, da la vuelta y cae parada. Enter la saltea.
## La arranca terrarios/pelea.gd. Al empezar de nuevo va la corta: un solo tirón, sin mover la cámara.
## Es solo dibujo: el cuerpo de la araña está desde el principio en el piso, en su lugar, y lo que baja es "Patas".

## Ya está en el piso (o la saltearon): le toca al jefe.
signal llego

## Los momentos de la larga, en segundos: termina de caer, termina de bajar, suelta el hilo, y cuánto se la ve ya en el piso.
const CAE := 1.15
const BAJA := 3.35
const SUELTA := 3.75
const PARADA := 0.85
## Alturas de la punta de la cola: cuánto debajo del techo empieza, dónde frena (como mucho; en un techo bajo, FRENA_PARTE de
## lo que hay), y dónde se suelta.
const DESDE_TECHO := 0.5
const FRENA := 8.6
const FRENA_PARTE := 0.62
const HASTA := 4.7
## Cuánto cede el hilo al frenar, cada cuánto rebota y qué tan rápido se calma.
const CEDE := 0.75
const REBOTA := 11.0
const CALMA := 3.6
## Cuánto da vuelta colgada, en grados, y cuánto se hamaca.
const GIRA := 250.0
const HAMACA := 0.045
## Al soltarse: la gravedad con la que cae.
const GRAVEDAD := 30.0
## La luz que la acompaña mientras baja.
const LUZ := Color("cfe0ff")
const LUZ_FUERZA := 2.4
const LUZ_LLEGA := 6.5
## La corta: desde qué altura, y cuánto tarda en frenar.
const CORTA_DESDE := 9.0
const CORTA_CAE := 0.45
const CORTA_SUELTA := 0.55
const CORTA_HASTA := 4.2

## Para las pruebas que necesitan al jefe entrando desde el primer momento: en true, la pelea arranca sin la bajada.
static var apagada := false

var arana: Arana
var corta := false
var _t := 0.0
var _techo := Vector3.ZERO
var _piso := Vector3.ZERO
var _parada := Transform3D.IDENTITY     # dónde queda el dibujo, ya en el piso
var _suelta_de := Transform3D.IDENTITY
var _cae_en := 0.0
var _en_piso := -1.0
var _toma := -1
var _camara: CamaraArana
var _luz: OmniLight3D       # en los terrarios de noche es negra sobre negro
var _escondidas: Array[CanvasLayer] = []


func _ready() -> void:
	_piso = arana.global_position
	_parada = arana.global_transform * arana.patas._base
	_camara = get_viewport().get_camera_3d() as CamaraArana
	arana.controlada = false
	arana.direccion = Vector2.ZERO
	arana.set_physics_process(false)
	var arriba := _buscar_techo()
	arana.patas.colgando = true
	arana.patas.cae = 0.0
	_colgar(0.0)
	arana.descolgar(1.0 / Engine.physics_ticks_per_second)
	arana.telarana.colgar(_techo, arriba.get("normal", Vector3.DOWN), arriba.get("collider"), _suelta() + 1.2)
	Sonidos.tocar(arana, "tela_tira", 2.0, 0.8)
	if corta:
		return
	Despedida.aviso(self)
	for capa: Node in [get_parent().get_node_or_null("Textos"), arana.get_node_or_null("Pantalla")]:
		if capa is CanvasLayer and capa.visible:
			capa.hide()
			_escondidas.append(capa)
	_luz = OmniLight3D.new()
	_luz.light_color = LUZ
	_luz.light_energy = LUZ_FUERZA
	_luz.omni_range = LUZ_LLEGA
	add_child(_luz)
	_filmar()


## A qué se pega el hilo: lo primero que haya arriba.
func _buscar_techo() -> Dictionary:
	var espacio := arana.get_world_3d().direct_space_state
	var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(_piso + Vector3.UP * 5.0, _piso + Vector3.UP * 60.0, TelaranaArana.AL_ESCENARIO))
	_techo = r.position if r else Vector3(_piso.x, _piso.y + Terrario.INTERIOR.size.y, _piso.z)
	return r


func _suelta() -> float:
	return CORTA_SUELTA if corta else SUELTA


## A qué altura del piso va la punta de la cola.
func _altura(t: float) -> float:
	var arriba := _techo.y - _piso.y - DESDE_TECHO
	if corta:
		var s := clampf(t / CORTA_CAE, 0.0, 1.0)
		return lerpf(minf(arriba, CORTA_DESDE), CORTA_HASTA, s * (2.0 - s))
	var frena := minf(FRENA, arriba * FRENA_PARTE)
	if t < CAE:  # cae cada vez más rápido
		return lerpf(arriba, frena, pow(t / CAE, 2.2))
	var pasa := t - CAE
	var baja := lerpf(frena, HASTA, smoothstep(0.25, BAJA - CAE, pasa))
	return baja - CEDE * sin(REBOTA * pasa) * exp(-CALMA * pasa)


## Pone el dibujo colgando de la cola: la cabeza para abajo y el lomo para el lado del jefe, más lo que le falta girar.
func _colgar(t: float) -> void:
	var largo := _techo.y - _piso.y - _altura(t)
	var falta := 0.0 if corta else GIRA * (1.0 - smoothstep(0.0, BAJA, t))
	var vaiven := HAMACA * exp(-0.35 * t) * (0.0 if corta else 1.0)
	var cuelga := Basis(Vector3.RIGHT, vaiven * sin(t * 2.6)) * Basis(Vector3.BACK, vaiven * cos(t * 2.1))
	var ejes := cuelga * Basis(Vector3.UP, deg_to_rad(falta)) * _parada.basis * Basis(Vector3.RIGHT, PI / 2.0)
	var cola := _techo + cuelga * Vector3.DOWN * largo
	arana.patas.pared = Transform3D(ejes, cola - ejes * PatasArana.PUNTA_COLA)
	arana.patas.hilo = largo
	arana.patas.abre = 1.0 if corta else smoothstep(CAE - 0.22, CAE + 0.10, t)


func _physics_process(delta: float) -> void:
	_t += delta
	if _en_piso >= 0.0:
		_en_piso += delta
		if _en_piso >= PARADA:
			_terminar()
			return
	elif _t < _suelta():
		_colgar(_t)
		arana.descolgar(delta)
	else:
		_caer(delta)
	if not corta:
		_filmar()


## Suelta el hilo y da la vuelta en el aire, hasta quedar parada.
func _caer(delta: float) -> void:
	var patas := arana.patas
	if _cae_en == 0.0:
		_suelta_de = patas.pared
		_cae_en = sqrt(2.0 * maxf(_suelta_de.origin.y - _parada.origin.y, 0.1) / GRAVEDAD)
		arana.telarana.soltar()
		Sonidos.tocar(arana, "salto", 0.0, 0.9)
	var s := clampf((_t - _suelta()) / _cae_en, 0.0, 1.0)
	var lugar := _suelta_de.origin.lerp(_parada.origin, s)
	lugar.y = lerpf(_suelta_de.origin.y, _parada.origin.y, s * s)
	var ejes := _suelta_de.basis.get_rotation_quaternion().slerp(_parada.basis.get_rotation_quaternion(), smoothstep(0.0, 0.9, s))
	patas.pared = Transform3D(Basis(ejes), lugar)
	patas.cae = smoothstep(0.1, 0.9, s)
	arana.descolgar(delta)
	if s >= 1.0:
		_pisar()


func _pisar() -> void:
	_en_piso = 0.0
	_apoyar()
	arana.patas.aterrizar(1.0)
	get_tree().call_group("camara_accion", "sacudir", 0.05 if corta else 0.10)
	if corta:
		_terminar()


## Deja de colgar: vuelve a moverse sola, parada en su lugar.
func _apoyar() -> void:
	arana.patas.colgando = false
	arana.patas.transform = arana.patas._base
	arana.patas.apoyar()
	arana.set_physics_process(true)


func _terminar() -> void:
	if is_queued_for_deletion():
		return
	arana.controlada = true
	if not corta:
		for capa in _escondidas:
			capa.show()
		if _camara:  # de frente a de espaldas, de una: yendo de a poco la atravesaría
			_camara.dejar_de_filmar(0.001)
			_camara.plantar()
	queue_free()
	llego.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if corta or _t < Despedida.SALTEA_DESDE or not evento.is_pressed() or evento.is_echo() or not Despedida.saltea(evento) or is_queued_for_deletion():
		return
	get_viewport().set_input_as_handled()
	if _en_piso < 0.0:
		arana.telarana.cortar()
		_apoyar()
	_terminar()


# ---- la cámara: siempre del lado del jefe, así él no se ve

func _filmar() -> void:
	if not _camara:
		return
	var va := 0 if _t < CAE + 0.35 else 1
	var frente := _parada.basis.z
	var costado := _parada.basis.x
	var mira := arana.patas.pared.origin if _en_piso < 0.0 else _parada.origin + Vector3.UP * 0.9
	var desde: Vector3
	if va == 0:  # desde el piso, mirando para arriba: se le viene encima
		desde = _piso + frente * 4.6 + costado * 2.0 + Vector3.UP * maxf(1.0, (_techo.y - _piso.y) * 0.62 - 6.0)
	else:  # cerca, bajando con ella
		var s := smoothstep(CAE + 0.35, SUELTA + 0.4, _t)
		desde = _piso + frente * lerpf(5.6, 5.0, s) + costado * lerpf(-3.4, -2.2, s) + Vector3.UP * lerpf(4.4, 1.3, s)
	_camara.filmar(Transform3D(Basis.IDENTITY, desde).looking_at(mira), 0.8 if va == 0 else 0.55)
	if _luz:
		_luz.global_position = mira + (desde - mira).normalized() * 3.0 + Vector3.UP * 1.5
	if va != _toma:
		_toma = va
		_camara.cortar_a_la_toma()
		_camara._ubicar()  # ya, sin esperar al próximo cuadro
