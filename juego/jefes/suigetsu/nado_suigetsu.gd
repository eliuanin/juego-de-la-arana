class_name NadoSuigetsu
extends Node
## Cómo se mueve uno de los peces de Suigetsu por su pecera: flota arriba, se hunde, da vueltas alrededor de la hoja del medio, y sale del agua de un
## salto por encima de alguien para volver a entrar del otro lado. No pega: eso va en la pelea.
## Entre las hojas de loto hay cuatro claros de agua, uno por lado (CLAROS): solo por ahí sale, entra y flota.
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
## La vuelta que da, entre la hoja del medio y los vidrios (medio ancho y medio fondo), y a qué rapidez.
const VUELTA := Vector2(23.0, 17.5)
## Los ángulos de los claros sobre esa vuelta, y el del fondo, que es donde flota.
const CLAROS: Array[float] = [0.0, PI / 2.0, PI, -PI / 2.0]
const FONDO := -PI / 2.0
const RAPIDEZ := 19.0
const TARDA_BAJAR := 1.3
const TARDA_SUBIR := 1.5
const TARDA_AVISAR := 1.0
const TARDA_SALTAR := 1.6
## Lo que nada, frenando, desde que avisa hasta el claro; y qué parte del salto va derecho para arriba y para abajo.
const LLEGA := 11.0
const DERECHO := 0.17
## Qué tan alto pasa la raíz en lo más alto del salto.
const CUMBRE := 5.5
const GIRA := 5.0
const CHAPUZON := Vector2(4.5, 6.5)

var estado := Estado.FLOTA
var pez: ModeloSuigetsu
## El salto pasa por acá arriba.
var blanco := Vector3.ZERO
## Lo que va a hacer apenas llegue a un claro: saltar o subir.
var _pedido := Estado.NADA
var _claro := 0.0
var _angulo_desde := 0.0
var _t := 0.0
var _angulo := 0.0
var _medio := en_la_vuelta(FONDO) + Vector3.UP * MEDIO
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _mira := Vector3.BACK


func empezar(cual: ModeloSuigetsu) -> void:
	pez = cual
	estado = Estado.FLOTA
	_pedido = Estado.NADA
	_medio = en_la_vuelta(FONDO) + Vector3.UP * MEDIO
	_mira = Vector3.BACK
	_poner()


## Se hunde donde está, y se queda dando vueltas.
func hundirse() -> void:
	if estado == Estado.FLOTA:
		_pasar(Estado.BAJA)


## En el próximo claro asoma y salta por encima de ese punto.
func saltar(sobre: Vector3) -> void:
	if estado == Estado.NADA:
		blanco = sobre
		_pedido = Estado.AVISA


## La próxima vez que pase por el fondo, sale a flote.
func subir() -> void:
	if estado == Estado.NADA:
		_pedido = Estado.SUBE


## Si ya le pidieron algo y todavía no llegó al claro.
func ocupado() -> bool:
	return _pedido != Estado.NADA


static func en_la_vuelta(angulo: float) -> Vector3:
	return Vector3(cos(angulo) * VUELTA.x, 0.0, sin(angulo) * VUELTA.y)


## Cuánto avanza, en unidades, por cada radián de la vuelta en ese lugar.
static func _por_radian(angulo: float) -> float:
	return Vector2(sin(angulo) * VUELTA.x, cos(angulo) * VUELTA.y).length()


func _pasar(a: Estado) -> void:
	estado = a
	_t = 0.0
	_desde = _medio
	_angulo_desde = _angulo
	match a:
		Estado.BAJA:
			_angulo = FONDO
		Estado.NADA:
			_pedido = Estado.NADA
			pez.nadando = true
		Estado.SALTA:
			# de los otros tres claros, el que queda más derecho pasando por encima del blanco
			var ida := Vector3(blanco.x - _medio.x, 0, blanco.z - _medio.z).normalized()
			var mejor := -INF
			for claro in CLAROS:
				var lugar := en_la_vuelta(claro)
				var vuelta := Vector3(lugar.x - blanco.x, 0, lugar.z - blanco.z).normalized()
				if absf(angle_difference(claro, _angulo)) > 0.3 and ida.dot(vuelta) > mejor:
					mejor = ida.dot(vuelta)
					_claro = claro
			_hasta = en_la_vuelta(_claro)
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
		Estado.NADA:
			_angulo = wrapf(_angulo + RAPIDEZ * delta / _por_radian(_angulo), -PI, PI)
			_medio = en_la_vuelta(_angulo) + Vector3.UP * (HONDO + MEDIO)
			for claro: float in [FONDO] if _pedido == Estado.SUBE else CLAROS:
				var falta := fposmod(claro - _angulo, TAU)
				var justo := LLEGA / _por_radian(claro)
				if ocupado() and falta <= justo and falta > justo * 0.75:
					_claro = claro
					_pasar(_pedido)
					break
		Estado.AVISA:
			var s := clampf(_t / TARDA_AVISAR, 0.0, 1.0)
			_llegar(s)
			# asoma y se vuelve a hundir, para tomar impulso
			_medio.y = lerpf(HONDO, ASOMA, sin(PI * s)) + MEDIO
			if s >= 1.0:
				_pasar(Estado.SALTA)
		Estado.SALTA:
			var s := clampf(_t / TARDA_SALTAR, 0.0, 1.0)
			# una curva que a la mitad pasa justo por encima del blanco
			var h := smoothstep(DERECHO, 1.0 - DERECHO, s)
			var codo := blanco * 2.0 - (_desde + _hasta) / 2.0
			_medio = _desde.lerp(codo, h).lerp(codo.lerp(_hasta, h), h)
			_medio.y = lerpf(HONDO, CUMBRE, 4.0 * s * (1.0 - s)) + MEDIO
			if s >= 1.0:
				_angulo = _claro
				_fin(Estado.NADA)
		Estado.SUBE:
			_llegar(clampf(_t / TARDA_AVISAR, 0.0, 1.0))
			var s := clampf((_t - TARDA_AVISAR) / TARDA_SUBIR, 0.0, 1.0)
			_medio.y = lerpf(HONDO, 0.0, s * s * (3.0 - 2.0 * s)) + MEDIO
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
	elif estado == Estado.SUBE and _t < TARDA_AVISAR * 0.6 and paso.length() > 0.001:
		meta = Vector3(paso.x, 0.0, paso.z).normalized()
	elif estado == Estado.BAJA:
		meta = _mira
	_mira = _hacia(_mira, meta, (GIRA * 2.5 if estado == Estado.SALTA else GIRA) * delta)
	_poner()


func _fin(sigue: Estado) -> void:
	var que := estado
	_pasar(sigue)
	termino.emit(que)


## Lo que le falta hasta el claro, frenando de a poco.
func _llegar(s: float) -> void:
	_angulo = _angulo_desde + fposmod(_claro - _angulo_desde + 0.5, TAU) * (1.0 - (1.0 - s) * (1.0 - s)) - 0.5 * (1.0 - (1.0 - s) * (1.0 - s))
	_medio = en_la_vuelta(_angulo) + Vector3.UP * (HONDO + MEDIO)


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
