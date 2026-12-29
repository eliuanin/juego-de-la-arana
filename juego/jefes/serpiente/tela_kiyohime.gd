class_name TelaKiyohime
## Una tira de tela del obi de Kiyohime: las dos puntas largas de la fase 2 y las dos cintas del moño. Son tres hileras de puntos:
## el medio, atado de un lado, y las dos orillas, que van sueltas alrededor. Cae, se comba, flamea, y se apoya en el cuerpo, en la
## campana y en el piso. El Blender (piezas_kiyohime.py, TIRAS) le pone un hueso a cada punto. Trabaja en los ejes del modelo.

const PESO := 90.0
const FRENO := 3.5
const TOPE := 0.35                    # lo más que se mueve en 1/120 de segundo, suelta
const GORDA := 0.16
## No se pliega del todo: lo más cerca que quedan dos puntos salteados, en tramos.
const DURA := 1.75
## Cuánto la frena el aire de plano, y cuánto y a qué ritmo flamea cuando va rápido.
const AIRE := 2.0
const FLAMEA := 0.5
const FLAMEA_RITMO := 11.0
## Lo que tarda en agarrarla y en soltarla un golpe (por segundo), y cuánto se encoge cada tramo si quedó estirada.
const AGARRA := 4.5
const SUELTA := 4.0
const ENCOGE := 7.0
## Apoyada: cuánto de lo que resbala le queda por cuadro (de 1/60), y por debajo de cuánto movimiento se queda quieta.
const ROZA := 0.55
const QUIETA := 0.35
## Las orillas: cuánto tiran a quedar planas con el medio (por segundo), colgando y de más en un golpe.
const ORILLA_PLANA := 7.0
const ORILLA_GOLPE := 40.0
## Cuánto copia cada tramo de la orilla a sus vecinos, por segundo: sin esto queda dentada.
const ORILLA_PAREJA := 40.0
## Qué tan rápido gira la tela detrás de sus orillas, y cuánto se frenan contra el medio: sin esto tiemblan.
const ORILLA_GIRA := 20.0
const ORILLA_FRENO := 5.0
## A cuánto del centro de una vértebra puede llegar a tocarla.
const CERCA := 2.9

## Dónde está cada punto del medio, del nudo a la punta.
var en := PackedVector3Array()
## En un golpe, quien ataca la lleva con una función que recibe de 0 (el nudo) a 1 (la punta) y devuelve el lugar. Sin función,
## cuelga. El peso, de 0 a 1, dice cuánto manda; se mueve solo.
var manda := Callable()
var peso := 0.0

var _cuerpo: CuerpoSerpiente
var _lado := 1.0
var _piso := 0.0                       # las del otro lado se apoyan apenas más arriba: si se cruzan, no se mezclan
var _tramos := 0
var _tramo := 1.0
var _mide := 1.0
var _antes := PackedVector3Array()
var _ultimo := PackedVector3Array()    # cuánto se movió cada punto la vez pasada
var _anchos := PackedVector3Array()    # para dónde se abre cada tramo
var _media := PackedFloat32Array()     # y la mitad de lo que mide de ancho
var _orillas := [PackedVector3Array(), PackedVector3Array()]
var _orillas_antes := [PackedVector3Array(), PackedVector3Array()]
var _huesos: Skeleton3D
var _hueso := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]  # el medio y las dos orillas
var _reposo := [[], [], []]


## medio y orilla son los nombres de los huesos ("punta", "orilla"); k es 0 a la izquierda y 1 a la derecha.
func _init(cuerpo: CuerpoSerpiente, huesos: Skeleton3D, medio: String, orilla: String, k: int) -> void:
	_cuerpo = cuerpo
	_huesos = huesos
	_lado = 1.0 if k == 0 else -1.0
	_piso = 0.04 * k
	var l := "LR"[k]
	while huesos.find_bone("%s%02d_%s" % [medio, _tramos, l]) >= 0:
		var centro := Vector3.ZERO
		for q in 3:
			var b := huesos.find_bone("%s%02d_%s%s" % [medio if q == 0 else orilla, _tramos, l, ["", "a", "b"][q]])
			var reposo := huesos.get_bone_global_rest(b)
			_hueso[q].append(b)
			_reposo[q].append(Transform3D(Basis.IDENTITY, -reposo.origin) * reposo)
			if q == 0:
				centro = reposo.origin
			elif q == 1:
				_media.append(reposo.origin.distance_to(centro))
		_tramos += 1
	_media.append(_media[-1])
	_tramo = huesos.get_bone_global_rest(_hueso[0][0]).origin.distance_to(huesos.get_bone_global_rest(_hueso[0][1]).origin)


## La pone de golpe, saliendo del nudo para el costado y cayendo.
func descolgar(nace: Vector3, sale: Vector3, ancho: Vector3) -> void:
	en.clear()
	for i in _tramos + 1:
		var x := nace + (sale * i + Vector3.DOWN * maxf(i - 2.0, 0.0)) * _tramo * 0.7
		en.append(Vector3(x.x, maxf(x.y, GORDA), x.z))
	_antes = en.duplicate()
	_mide = _tramo
	_anchos.resize(_tramos + 1)
	_anchos.fill(ancho)
	for e in 2:
		var orilla := PackedVector3Array()
		for i in _tramos + 1:
			orilla.append(en[i] + ancho * _media[i] * (1.0 - 2.0 * e))
		_orillas[e] = orilla
		_orillas_antes[e] = orilla.duplicate()


## nace: dónde está atada. sale: para dónde tira al salir del nudo. ancho: para dónde se abre ahí.
func mover(delta: float, tiempo: float, nace: Vector3, sale: Vector3, ancho: Vector3) -> void:
	if en.is_empty():
		descolgar(nace, sale, ancho)
	var lleva := manda.is_valid()
	peso = move_toward(peso, 1.0 if lleva else 0.0, delta * (AGARRA if lleva else SUELTA))
	if delta <= 0.0:
		return
	_mide = move_toward(_mide, _tramo, ENCOGE * delta)
	var p := en
	var iba := en.duplicate()  # al final, cuánto se movió cada punto
	p[0] = nace
	for i in range(1, _tramos + 1):
		var plana := (p[i] - p[i - 1]).cross(_anchos[i]).normalized()
		var va := _con_aire((p[i] - _antes[i]).limit_length(TOPE * delta * 120.0), plana, delta)
		# cuando va rápido, el aire la hace flamear: una onda que corre hacia la punta
		va += plana * va.length() * FLAMEA * delta * sin(tiempo * FLAMEA_RITMO - i * 0.75 + _lado) * minf(i / 5.0, 1.0)
		_antes[i] = p[i]
		p[i] += va
	p[1] = p[1].lerp(p[0] + sale * _mide, 1.0 - pow(0.75, delta * 120.0))
	var cerca := []  # de cada punto, las vértebras que puede llegar a tocar
	for i in _tramos + 1:
		var suyas := PackedInt32Array()
		var j := 0
		while j < CuerpoSerpiente.CUANTAS:
			var falta := p[i].distance_to(_cuerpo.vertebras[j].origin) - CERCA
			if falta < 0.0:
				suyas.append(j)
			j += maxi(int(falta), 1)  # hay un metro entre vértebra y vértebra: las que siguen tampoco llegan
		cerca.append(suyas)
	var toca := PackedVector3Array()
	toca.resize(_tramos + 1)
	for vez in 5:
		for i in range(1, _tramos + 1):
			var d := p[i] - p[i - 1]
			var sobra := d * (1.0 - _mide / maxf(d.length(), 0.001))
			if i == 1 or vez == 4:  # la última pasada va del nudo a la punta: que no se despegue
				p[i] -= sobra
			else:
				p[i] -= sobra * 0.5
				p[i - 1] += sobra * 0.5
				d = p[i] - p[i - 2]
				if d.length() < _mide * DURA:
					p[i] += d.normalized() * (_mide * DURA - d.length()) * 0.5
			var x := _afuera(p[i], cerca[i], GORDA + 0.12, GORDA + _piso)
			toca[i] += x - p[i]
			p[i] = p[i - 1] + (x - p[i - 1]).limit_length(_mide * 1.06) if vez == 4 else x
	for i in range(1, _tramos + 1):
		p[i] = _sin_temblar(p[i], iba[i], i)
		_antes[i] = _al_rozar(p[i], _antes[i], toca[i], delta)
	if lleva:
		var largo := 0.0
		for i in range(1, _tramos + 1):
			p[i] = p[i].lerp(manda.call(float(i) / _tramos), smoothstep(0.0, 1.0, peso))
			largo += p[i].distance_to(p[i - 1])
		_mide = maxf(largo / _tramos, _tramo)
	for i in _tramos + 1:
		iba[i] = (p[i] - iba[i]).limit_length(TOPE * delta * 120.0)
	_ultimo = iba
	en = p
	_mover_orillas(cerca, iba, ancho, delta)


## Un punto apretado, o tironeado por sus vecinos, va y viene en el lugar: si vuelve sobre sus pasos, la mitad.
func _sin_temblar(x: Vector3, estaba: Vector3, i: int) -> Vector3:
	if i < _ultimo.size() and (x - estaba).dot(_ultimo[i]) < 0.0:
		return (x + estaba) * 0.5
	return x


## La tela corta el aire de canto y se frena de plano: por eso cae hamacándose y no como una piedra.
func _con_aire(va: Vector3, plana: Vector3, delta: float) -> Vector3:
	va -= plana * va.dot(plana) * (1.0 - exp(-AIRE * delta))
	return va * exp(-FRENO * delta) + Vector3.DOWN * PESO * delta * delta


## Las dos orillas van sueltas alrededor del medio: caen, se comban y llegan tarde. Lo que tira a la tela plana es poco.
func _mover_orillas(cerca: Array, iba: PackedVector3Array, ancho_nudo: Vector3, delta: float) -> void:
	var p := en
	var eran := _anchos.duplicate()
	var tira := 1.0 - exp(-(ORILLA_PLANA + ORILLA_GOLPE * peso) * delta)
	var pareja := 1.0 - exp(-ORILLA_PAREJA * delta)
	var gira := 1.0 - exp(-ORILLA_GIRA * delta)
	var sigue := exp(-ORILLA_FRENO * delta)
	for i in _tramos + 1:
		var otro := mini(i + 1, _tramos)
		var va := (p[otro] - p[maxi(i - 1, 0)]).normalized()
		var plano := ancho_nudo
		if i > 0:  # lo torcido se reparte entre vecinas; en un golpe pega de plano
			plano = eran[i] + eran[i - 1] + eran[otro]
			plano += Vector3.UP * (1.0 if plano.y >= 0.0 else -1.0) * peso * 0.3
		plano = (plano - va * plano.dot(va)).normalized()
		if plano == Vector3.ZERO:
			plano = eran[i]
		for e in 2:
			var orilla: PackedVector3Array = _orillas[e]
			var antes: PackedVector3Array = _orillas_antes[e]
			var suyo := plano * (1.0 - 2.0 * e)
			var x := p[i] + suyo * _media[i]
			if i > 0:
				var quiere := x
				x = orilla[i] + _con_aire(iba[i].lerp((orilla[i] - antes[i]).limit_length(TOPE * delta * 120.0), sigue), va.cross(plano), delta)
				x = x.lerp(quiere, tira)
				x = x.lerp(p[i] + (orilla[i - 1] - p[i - 1] + orilla[otro] - p[otro]) * 0.5, pareja)
				var d := x - p[i]
				d -= va * d.dot(va) * 0.7
				d += suyo * maxf(_media[i] * 0.4 - d.dot(suyo), 0.0)  # cada una de su lado: si se cruzan, se da vuelta de golpe
				var mide := d.length()
				x = p[i] + d * (clampf(mide, _media[i] * 0.65, _media[i]) / maxf(mide, 0.001))
			var afuera := _afuera(x, cerca[i], GORDA, 0.12 + _piso)
			var toco := afuera - x
			if (afuera - orilla[i]).dot(orilla[i] - antes[i]) < 0.0:  # como _sin_temblar
				afuera = (afuera + orilla[i]) * 0.5
			antes[i] = _al_rozar(afuera, orilla[i], toco, delta)
			orilla[i] = afuera
			_orillas[e] = orilla
			_orillas_antes[e] = antes
		var ancho: Vector3 = _orillas[0][i] - _orillas[1][i]
		ancho -= va * ancho.dot(va)
		_anchos[i] = plano.lerp(ancho.normalized(), gira).normalized()


## Lleva los huesos a donde quedó. raiz: del modelo a los ejes del hueso padre.
func vestir(raiz: Transform3D) -> void:
	for i in _tramos:
		_poner(raiz, 0, i, en, _anchos[i])
		for e in 2:
			_poner(raiz, e + 1, i, _orillas[e], (_orillas[e][i] - en[i]) * (1.0 - 2.0 * e))


## Un hueso: de un punto al que sigue, con el ancho para ese lado.
func _poner(raiz: Transform3D, hilera: int, i: int, por: PackedVector3Array, ancho: Vector3) -> void:
	var va := por[i + 1] - por[i]
	var x := va.normalized() * _lado
	ancho = (ancho - x * ancho.dot(x)).normalized()
	_huesos.set_bone_pose(_hueso[hilera][i], raiz * Transform3D(Basis(x * va.length() / _tramo, ancho.cross(x), ancho), por[i]) * _reposo[hilera][i])


## Afuera del cuerpo (que entre vértebra y vértebra es liso), de la campana y del piso.
func _afuera(x: Vector3, cuales: PackedInt32Array, aire: float, piso: float) -> Vector3:
	for j in cuales:
		var v := _cuerpo.vertebras[j]
		var d := x - v.origin
		var junto := _cuerpo.radios[j] + aire
		d -= v.basis.z * clampf(d.dot(v.basis.z), -0.5, 0.5)
		if d.length_squared() < junto * junto:
			var va := d.normalized() * (junto - d.length())
			if x.y + va.y < piso:  # abajo de la panza no entra: sale por el costado, que si no queda pellizcada contra el piso y salta
				var alto := piso - v.origin.y
				d.y = 0.0
				va = d.normalized() * maxf(sqrt(maxf(junto * junto - alto * alto, 0.0)) - d.length(), 0.0)
			x += va
	x = _fuera_de_la_campana(x)
	x.y = maxf(x.y, piso)
	return x


## Tampoco se mete en la campana: resbala por el costado, o se apoya arriba si le queda más cerca.
func _fuera_de_la_campana(x: Vector3) -> Vector3:
	if _cuerpo.tesoro == Vector2.INF:
		return x
	var d := Vector2(x.x, x.z) - _cuerpo.tesoro
	var falta := CampanaKiyohime.RADIO + 0.25 - d.length()
	var sube := CampanaKiyohime.ALTO + 0.2 - x.y
	if falta <= 0.0 or sube <= 0.0:
		return x
	if sube < falta:
		return x + Vector3.UP * sube
	d = d.normalized() * falta
	return x + Vector3(d.x, 0, d.y)


## Dónde hacer de cuenta que estaba un punto que tocó algo: no rebota, resbala frenándose y al final se queda quieto.
func _al_rozar(x: Vector3, antes: Vector3, toca: Vector3, delta: float) -> Vector3:
	if toca.length_squared() < 0.0000001:
		return antes
	var va := x - antes
	var n := toca.normalized()
	va -= n * va.dot(n)
	va *= pow(ROZA, delta * 60.0)
	return x if va.length() < QUIETA * delta else x - va
