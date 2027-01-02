class_name NadoSuigetsu
extends Node
## Cómo se mueve uno de los peces de Suigetsu por su pecera: flota arriba, se hunde, da vueltas pegado a los vidrios (ahí se
## ve su reflejo), y sale del agua de un salto por encima de alguien para volver a entrar del otro lado. No pega: eso va en la pelea.
##
## Todo se cuenta desde el medio del cuerpo (MEDIO), que es de donde gira.

signal entro_al_agua(donde: Vector3)
signal salio_del_agua(donde: Vector3)
## Terminó de hundirse, de saltar o de subir.
signal termino(que: Estado)

enum Estado {FLOTA, BAJA, NADA, AVISA, SALTA, SUBE}

const MEDIO := 6.5
## La altura de la raíz cuando nada abajo: el lomo queda cubierto.
const HONDO := -17.0
## Al avisar que va a saltar sube hasta acá: el halo, o la corona, asoma y corta el agua.
const ASOMA := -11.0
## La vuelta que da, pegada a los vidrios (medio ancho y medio fondo), y a qué rapidez.
const VUELTA := Vector2(22.5, 16.0)
const RAPIDEZ := 19.0
const TARDA_BAJAR := 1.3
const TARDA_SUBIR := 1.7
const TARDA_AVISAR := 1.0
const TARDA_SALTAR := 1.5
## Qué tan alto pasa la raíz en lo más alto del salto.
const CUMBRE := 5.5
## Cuánto tarda en acomodarse a la vuelta después de hundirse o de saltar.
const ACOMODA := 1.4
const GIRA := 5.0
const CHAPUZON := Vector2(4.5, 6.5)

var estado := Estado.FLOTA
var pez: ModeloSuigetsu
## El salto pasa por acá arriba.
var blanco := Vector3.ZERO
var _t := 0.0
var _angulo := 0.0
var _medio := Vector3.UP * MEDIO
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _mira := Vector3.BACK


func empezar(cual: ModeloSuigetsu) -> void:
	pez = cual
	estado = Estado.FLOTA
	_medio = Vector3.UP * MEDIO
	_mira = Vector3.BACK
	_poner()


## Se hunde donde está, y se queda dando vueltas.
func hundirse() -> void:
	if estado == Estado.FLOTA:
		_pasar(Estado.BAJA)


## Asoma, apunta y salta por encima de ese punto.
func saltar(sobre: Vector3) -> void:
	if estado == Estado.NADA:
		blanco = sobre
		pez.nadando = true
		_pasar(Estado.AVISA)


## Vuelve al medio y sale a flote.
func subir() -> void:
	if estado == Estado.NADA:
		_pasar(Estado.SUBE)


func _pasar(a: Estado) -> void:
	estado = a
	_t = 0.0
	_desde = _medio
	match a:
		Estado.NADA:
			_angulo = atan2(_medio.z / VUELTA.y, _medio.x / VUELTA.x) if Vector2(_medio.x, _medio.z).length() > 1.0 else PI / 2.0
			pez.nadando = true
		Estado.SALTA:
			var ida := blanco - _medio
			ida.y = 0.0
			ida = ida.normalized() if ida.length() > 1.0 else _mira
			# cae del otro lado, adentro de la vuelta
			var p := Vector2(_medio.x, _medio.z) / VUELTA
			var v := Vector2(ida.x, ida.z) / VUELTA
			var b := p.dot(v)
			var largo := (-b + sqrt(maxf(b * b - v.length_squared() * (p.length_squared() - 1.0), 0.0))) / v.length_squared()
			_hasta = _medio + ida * maxf(largo * 0.9, 14.0)
		Estado.FLOTA:
			pez.nadando = false


func _physics_process(delta: float) -> void:
	if not is_instance_valid(pez):
		return
	_t += delta
	var antes := _medio
	match estado:
		Estado.BAJA:
			var s := clampf(_t / TARDA_BAJAR, 0.0, 1.0)
			_medio.y = lerpf(_desde.y, HONDO + MEDIO, s * s * (3.0 - 2.0 * s))
			if s >= 1.0:
				_fin(Estado.NADA)
		Estado.NADA, Estado.AVISA:
			_dar_vueltas(delta)
			if estado == Estado.AVISA:
				# asoma y se vuelve a hundir, para tomar impulso
				_medio.y = lerpf(HONDO, ASOMA, sin(PI * clampf(_t / TARDA_AVISAR, 0.0, 1.0))) + MEDIO
				if _t >= TARDA_AVISAR:
					_pasar(Estado.SALTA)
		Estado.SALTA:
			var s := clampf(_t / TARDA_SALTAR, 0.0, 1.0)
			_medio = _desde.lerp(_hasta, s)
			_medio.y = lerpf(HONDO, CUMBRE, 4.0 * s * (1.0 - s)) + MEDIO
			if s >= 1.0:
				_fin(Estado.NADA)
		Estado.SUBE:
			var s := clampf(_t / TARDA_SUBIR, 0.0, 1.0)
			var v := smoothstep(0.0, 0.6, s)
			_medio = _desde.lerp(Vector3.ZERO, v)
			_medio.y = lerpf(HONDO, 0.0, smoothstep(0.35, 1.0, s)) + MEDIO
			if s >= 1.0:
				_fin(Estado.FLOTA)
	if (antes.y > 0.0) != (_medio.y > 0.0):
		var lugar := Vector3(_medio.x, 0.0, _medio.z)
		Salpicadura.corona(pez.get_parent(), pez.get_parent().global_transform * lugar, CHAPUZON.x, CHAPUZON.y)
		(entro_al_agua if _medio.y <= 0.0 else salio_del_agua).emit(lugar)
	var paso := _medio - antes
	var meta := Vector3.BACK
	if estado in [Estado.NADA, Estado.AVISA, Estado.SALTA] and paso.length() > 0.001:
		meta = paso.normalized()
		if estado != Estado.SALTA:
			meta = Vector3(meta.x, 0.0, meta.z).normalized()
		else:
			meta = (meta * Vector3(1, 0.75, 1)).normalized()
	elif estado == Estado.SUBE and _t < TARDA_SUBIR * 0.35 and paso.length() > 0.001:
		meta = Vector3(paso.x, 0.0, paso.z).normalized()
	elif estado == Estado.BAJA:
		meta = _mira
	_mira = _hacia(_mira, meta, (GIRA * 2.5 if estado == Estado.SALTA else GIRA) * delta)
	_poner()


func _fin(sigue: Estado) -> void:
	var que := estado
	_pasar(sigue)
	termino.emit(que)


func _dar_vueltas(delta: float) -> void:
	var lugar := Vector2(cos(_angulo), sin(_angulo)) * VUELTA
	var lleva := Vector2(-sin(_angulo) * VUELTA.x, cos(_angulo) * VUELTA.y)
	_angulo += RAPIDEZ * delta / lleva.length()
	var junta := 1.0 if estado == Estado.AVISA else smoothstep(0.0, ACOMODA, _t)
	_medio = Vector3(lugar.x, HONDO + MEDIO, lugar.y).lerp(_medio, 1.0 - maxf(junta, 1.0 - exp(-1.5 * delta)))


## Gira de una dirección a la otra sin pasar de ese ángulo, y sin trabarse si son opuestas.
static func _hacia(de: Vector3, a: Vector3, tope: float) -> Vector3:
	var falta := de.angle_to(a)
	if falta < 0.001:
		return a
	var eje := de.cross(a)
	eje = eje.normalized() if eje.length() > 0.01 else Vector3.UP
	return de.rotated(eje, minf(falta * minf(tope, 1.0), falta)).normalized()


func _poner() -> void:
	var giro := Basis.looking_at(-_mira, Vector3.UP if absf(_mira.y) < 0.98 else Vector3.BACK)
	pez.transform = Transform3D(giro, _medio - giro.y * MEDIO)
