class_name PatasGekko
## Las patas de Yamori. Cuando manda (camina, gira, espera o apunta, por cualquier superficie), cada mano y cada pie queda
## pegado donde pisó, y cuando el cuerpo se le va lejos da un paso, en diagonal como un gekko. Así no se desliza, vaya para
## donde vaya. Cuando no manda, las patas van donde diga la animación.
## Siempre, el hombro y la cadera acompañan a la pata para que llegue más lejos, y los dedos se despegan desde la punta al
## levantarla y se abren al apoyar.

const PATAS := [["hombro_L", "brazo_L", "antebrazo_L", "mano_L"], ["anca_R", "muslo_R", "canilla_R", "pie_R"],
		["hombro_R", "brazo_R", "antebrazo_R", "mano_R"], ["anca_L", "muslo_L", "canilla_L", "pie_L"]]
## Cuánto se le tiene que ir el cuerpo para dar un paso, quieto y a las corridas, y a cuánto lo da aunque no le toque.
const PASO := Vector2(0.38, 1.2)
const CORRIENDO := 12.0
const ESTIRADA := 2.1
## Lo mismo, según qué parte del largo de la pata está usando: 1 es estirada del todo.
const TIRANTE := 0.96
## Girando en el lugar también se apura: cuánto cuenta cada radián por segundo.
const APURO_GIRO := 1.6
## Cuánto dura un paso, quieto y a las corridas, cuánto levanta la pata y cuánto la abre al pasar.
const DURA := Vector2(0.17, 0.085)
const ALTO := 0.55
const ABRE := 0.22
const RINCON := 0.8
## Pisa adelantada, para que el cuerpo le pase por encima.
const ADELANTA := 0.95
## Una diagonal sale recién cuando a la otra, ya apoyada, le queda adelante esta parte: así van parejas, una y una.
const ALTERNA := 0.4
## Cuánto culebrean el pecho y la cadera por cada unidad que se adelanta una pata.
const CULEBREA := 0.27
const CULEBREA_TOPE := 0.52
const CULEBREA_SIGUE := 32.0
const TOMA := 20.0
## Más rápido que esto no caminó: lo cambiaron de lugar.
const SALTO := 60.0
const VUELCO := 14.0
## Cuánto giran el hombro y el anca por cada unidad que se adelanta la pata, su tope, y cuánto se levantan con ella.
const HOMBRO := 0.30
const HOMBRO_TOPE := 0.55
const HOMBRO_ALZA := 0.22
## Los dedos: cuánto se despegan, cuánto se juntan en el aire, y a qué altura ya están despegados del todo.
const DESPEGA := 0.95
const JUNTA := 0.16
const DESPEGADO := 0.45
const DEDOS_SIGUEN := 32.0

## Cuántas patas apoyó en este paso.
var apoyo := 0
## Las que no pisan: cuál, y dónde está colgando, en los ejes del modelo.
var sueltas := {}
## Si dice algo, dónde se apoya una pata que iba a ese lugar del mundo, y hacia dónde mira lo que pisa: para el rincón entre el piso y la pared.
var apoya: Callable

var _huesos: Skeleton3D
var _patas := []            # por cada una: sus huesos y cómo pisa parado
var _dedos := []            # por cada una, sus cinco: hueso, descanso, eje para despegarlo y eje para abrirlo
var _pisa: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _de: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _mira: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]  # para dónde quedó puesta
var _mira_de: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY, Quaternion.IDENTITY]
var _va: Array[float] = [1.0, 1.0, 1.0, 1.0]  # cuánto va del paso; 1, apoyada
var _despega: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _culebreo := Vector2.ZERO
var _peso := 0.0
var _antes := Vector3.INF
var _frente := Basis.IDENTITY
var _rapidez := Vector3.ZERO
var _gira := Vector3.ZERO


func _init(huesos: Skeleton3D) -> void:
	_huesos = huesos
	for p: Array in PATAS:
		var h := p.map(func(n: String) -> int: return huesos.find_bone(n))
		var pisada := huesos.get_bone_global_rest(h[3])
		var largo := huesos.get_bone_rest(h[2]).origin.length() + huesos.get_bone_rest(h[3]).origin.length()
		_patas.append([h, pisada.origin, pisada.basis.get_rotation_quaternion(), largo])
		var dedos := []
		for i in range(1, 6):
			var d := huesos.find_bone("dedo%d_%s" % [i, p[3]])
			var de := huesos.get_bone_global_rest(d)
			var hacia := (de.basis.y * Vector3(1, 0, 1)).normalized()
			var a_lo_ancho := signf(Vector3.BACK.cross(hacia).y)
			dedos.append([d, huesos.get_bone_rest(d).basis.get_rotation_quaternion(), (de.basis.inverse() * hacia.cross(Vector3.UP)).normalized(), (de.basis.inverse() * Vector3.DOWN).normalized() * a_lo_ancho])
		_dedos.append(dedos)


## Cuánto doblan el pecho y la cadera para acompañar los pasos.
func culebreo(delta: float) -> Vector2:
	var meta := Vector2.ZERO
	if _peso > 0.01:
		var adelante := []
		for i in 4:
			adelante.append((_huesos.to_local(_pisa[i]) - _patas[i][1]).z)
		var tope := Vector2.ONE * CULEBREA_TOPE
		meta = (Vector2(adelante[2] - adelante[0], adelante[1] - adelante[3]) * CULEBREA).clamp(-tope, tope) * _peso
	_culebreo = _culebreo.lerp(meta, 1.0 - exp(-CULEBREA_SIGUE * delta))
	return _culebreo


## Un paso: después de posar el cuerpo.
func pasar(delta: float, manda: bool) -> void:
	apoyo = 0
	_medir(delta)
	_peso = lerpf(_peso, 1.0 if manda else 0.0, 1.0 - exp(-TOMA * delta))
	var pose := []
	for i in 4:
		pose.append(_huesos.get_bone_global_pose(_patas[i][0][3]))
	if _peso < 0.01:
		for i in 4:
			_pisa[i] = _huesos.global_transform * pose[i].origin
			_mira[i] = _huesos.global_basis.get_rotation_quaternion() * pose[i].basis.get_rotation_quaternion()
			_va[i] = 1.0
	else:
		_dar_pasos(delta)
	var al_modelo := _huesos.global_basis.get_rotation_quaternion().inverse()
	for i in 4:
		var hasta: Vector3 = pose[i].origin.lerp(_huesos.to_local(_pisa[i]), _peso)
		var puesta: Quaternion = pose[i].basis.get_rotation_quaternion().slerp(al_modelo * _mira[i], _peso)
		_acompanar(i, hasta)
		_estirar(_patas[i][0], hasta, puesta)
		_mover_dedos(i, hasta, delta)


## El peso las lleva a la rastra, sin despegarlas.
func arrastrar(cuanto: Vector3) -> void:
	for i in 4:
		_pisa[i] += cuanto


## Qué tan rápido va y gira el cuerpo.
func _medir(delta: float) -> void:
	var aca := _huesos.global_position
	var frente := _huesos.global_basis.orthonormalized()
	var va := (aca - _antes) / delta if _antes.is_finite() else Vector3.ZERO
	var giro := (frente * _frente.inverse()).get_rotation_quaternion()
	var gira := giro.get_axis() * giro.get_angle() / delta if giro.get_angle() > 0.0001 else Vector3.ZERO
	_antes = aca
	_frente = frente
	if va.length() > SALTO or gira.length() > VUELCO:
		_peso = 0.0
		va = Vector3.ZERO
		gira = Vector3.ZERO
	var k := 1.0 - exp(-25.0 * delta)
	_rapidez = _rapidez.lerp(va, k)
	_gira = _gira.lerp(gira, k)


func _dar_pasos(delta: float) -> void:
	var piso := _huesos.global_basis.y.normalized()
	var aca := _huesos.global_position
	var corre := clampf((_rapidez.length() + _gira.length() * APURO_GIRO) / CORRIENDO, 0.0, 1.0)
	var dura := lerpf(DURA.x, DURA.y, corre)
	var lejos: Array[float] = []
	var adelante: Array[float] = []
	for i in 4:
		var falta := _parada(i) - _pisa[i]
		lejos.append(falta.length() + absf(falta.dot(piso)) * 4.0)  # la que quedó en el aire baja ya
		adelante.append(-falta.dot(_rapidez.normalized()))
	var tope := lerpf(PASO.x, PASO.y, corre)
	for i in 4:
		if sueltas.has(i):
			_pisa[i] = _pisa[i].lerp(_huesos.to_global(sueltas[i]), 1.0 - exp(-12.0 * delta))
			_va[i] = 1.0
			continue
		var otras := 1 - i / 2  # las dos de la otra diagonal
		var puede := _va[otras * 2] >= 0.6 and _va[otras * 2 + 1] >= 0.6 and maxf(adelante[otras * 2], adelante[otras * 2 + 1]) <= maxf(ADELANTA * ALTERNA * corre, 0.3)
		var le_toca := lejos[i] >= maxf(lejos[otras * 2], lejos[otras * 2 + 1]) * 0.8
		var la_otra := i + 1 - 2 * (i % 2)  # la de su misma diagonal sale con ella
		var sale := lejos[i] > tope or lejos[i] > tope * 0.6 and _va[la_otra] < 0.4
		if _va[i] >= 1.0 and (sale and puede and le_toca or lejos[i] > ESTIRADA or _tirante(i) > TIRANTE):
			_va[i] = 0.0
			_de[i] = _pisa[i]
			_mira_de[i] = _mira[i]
		if _va[i] < 1.0:
			_va[i] = minf(_va[i] + delta / dura, 1.0)
			apoyo += int(_va[i] >= 1.0)
			var u := _va[i]
			var s := smoothstep(0.0, 1.0, u)
			var parada := _parada(i)
			var va := (_rapidez + _gira.cross(parada - aca)).slide(piso)  # lo que se le mueve el lugar a esta pata
			var hasta := parada + va * dura * (1.0 - u) + va.limit_length(CORRIENDO) / CORRIENDO * ADELANTA
			if apoya.is_valid():
				hasta = _apoyada(i, hasta)[0]
			var afuera := _huesos.global_basis.x.normalized() * signf(_patas[i][1].x)
			var alto := sin(pow(u, 0.8) * PI)
			_pisa[i] = _de[i].lerp(hasta, s) + (piso * ALTO + afuera * ABRE) * alto
			# la muñeca: sale colgando y llega con la palma para adelante
			var cae := 0.65 * sin(PI * minf(u * 1.6, 1.0)) - 0.30 * sin(PI * maxf(u * 1.6 - 0.6, 0.0))
			var derecha := _huesos.global_basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, cae * lerpf(0.5, 1.0, corre)) * (_patas[i][2] as Quaternion)
			if apoya.is_valid():  # la palma contra lo que pisa, no contra la panza
				derecha = Quaternion(piso, _apoyada(i, _huesos.to_global(_patas[i][1]))[1]) * derecha
			_mira[i] = _mira_de[i].slerp(derecha, s)
			if apoya.is_valid():  # en el rincón la levanta más, para no patear la pared
				_pisa[i] += _apoyada(i, hasta)[1] * RINCON * alto


func _parada(i: int) -> Vector3:
	var p := _huesos.to_global(_patas[i][1])
	return _apoyada(i, p)[0] if apoya.is_valid() else p


## La muñeca va un poco despegada de lo que pisa: esa altura se mantiene, sobre el piso o sobre la pared.
func _apoyada(i: int, muneca: Vector3) -> Array[Vector3]:
	var alto: float = _patas[i][1].y
	var pisa: Array[Vector3] = apoya.call(muneca - _huesos.global_basis.y.normalized() * alto)
	return [pisa[0] + pisa[1] * alto, pisa[1]]


## Qué parte de su largo está usando una pata.
func _tirante(i: int) -> float:
	return _huesos.get_bone_global_pose(_patas[i][0][1]).origin.distance_to(_huesos.to_local(_pisa[i])) / _patas[i][3]


## El hombro (o el anca) se adelanta y se levanta con su pata.
func _acompanar(i: int, hasta: Vector3) -> void:
	var h: int = _patas[i][0][0]
	var falta: Vector3 = hasta - _patas[i][1]
	var lado := signf(_patas[i][1].x)
	var giro := Quaternion(Vector3.UP, -lado * clampf(falta.z * HOMBRO, -HOMBRO_TOPE, HOMBRO_TOPE)) * Quaternion(Vector3.BACK, lado * clampf(falta.y, 0.0, 1.0) * HOMBRO_ALZA)
	var parado := _huesos.get_bone_global_rest(_huesos.get_bone_parent(h)).basis.get_rotation_quaternion()
	_huesos.set_bone_pose_rotation(h, parado.inverse() * giro * parado * _huesos.get_bone_rest(h).basis.get_rotation_quaternion())


## Dobla el codo o la rodilla para que la pata llegue justo ahí, con la mano puesta así.
func _estirar(h: Array, hasta: Vector3, puesta: Quaternion) -> void:
	var arriba := _huesos.get_bone_global_pose(h[1])
	var medio := _huesos.get_bone_global_pose(h[2])
	var punta := _huesos.get_bone_global_pose(h[3])
	var a := medio.origin - arriba.origin
	var b := punta.origin - medio.origin
	var d := hasta - arriba.origin
	var largo := clampf(d.length(), absf(a.length() - b.length()) + 0.05, (a.length() + b.length()) * 0.998)
	d = d.normalized()
	var dobla := a.slide(d)
	if dobla.length() < 0.001:
		dobla = Vector3.UP.slide(d)
	var x := (a.length_squared() + largo * largo - b.length_squared()) / (2.0 * largo)
	var codo := d * x + dobla.normalized() * sqrt(maxf(a.length_squared() - x * x, 0.0))
	var gira := Quaternion(a.normalized(), codo.normalized())
	var gira_b := Quaternion(b.normalized(), (d * largo - codo).normalized())
	var padre := _huesos.get_bone_global_pose(h[0]).basis.get_rotation_quaternion()
	var q := gira * arriba.basis.get_rotation_quaternion()
	var q_b := gira_b * medio.basis.get_rotation_quaternion()
	_huesos.set_bone_pose_rotation(h[1], padre.inverse() * q)
	_huesos.set_bone_pose_rotation(h[2], q.inverse() * q_b)
	_huesos.set_bone_pose_rotation(h[3], q_b.inverse() * puesta)


## Cuanto más alta la pata, más despegados y juntos los dedos. El del medio va primero.
func _mover_dedos(i: int, hasta: Vector3, delta: float) -> void:
	var alta := clampf((hasta.y - _patas[i][1].y) / DESPEGADO, 0.0, 1.0)
	if _va[i] < 1.0 and _va[i] > 0.65:  # por apoyar: los abre antes de llegar
		alta *= (1.0 - _va[i]) / 0.35
	_despega[i] = lerpf(_despega[i], alta, 1.0 - exp(-DEDOS_SIGUEN * delta))
	for k in 5:
		var d: Array = _dedos[i][k]
		var suyo := clampf(_despega[i] * (1.25 - 0.12 * absf(k - 2.0)), 0.0, 1.0)
		_huesos.set_bone_pose_rotation(d[0], (d[1] as Quaternion) * Quaternion(d[2], suyo * DESPEGA) * Quaternion(d[3], suyo * JUNTA))
