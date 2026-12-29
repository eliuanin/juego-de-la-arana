class_name CuerpoSerpiente
## Por dónde pasa el cuerpo de Kiyohime. La guía va por el piso dejando una huella, y cada tramo del cuerpo pasa por el mismo
## lugar que el de adelante: así se desliza de verdad y nunca patina de costado. Donde se cruza a sí misma, se apoya encima
## (así se arma y se desarma sola la pila cuando se enrosca). Los metros de adelante van en el aire: hacen una S entre el
## piso y la cabeza, siempre del mismo largo, y se estira o se junta según qué tan lejos esté la cabeza (ver _levantar).
## Trabaja en los ejes de su dueño, con el piso en y = 0. No sabe nada de mallas ni de pelear.

const LARGO := 80.0
## La primera vértebra, y cada cuánto hay otra (piezas_kiyohime.py). La cabeza gira en CABEZA.
const VERTEBRA := 3.8
const CABEZA := 3.2
const CUANTAS := 77
## Hasta qué distancia del hocico va en el aire. AIRE: cuántas vértebras son.
const CUELLO := 14.8
const AIRE := 11
## Cada cuánto guarda un punto de la huella.
const HUELLA := 0.25
## Lo más cerrado que dobla, y la onda con la que avanza: cuánto se va a cada lado y cada cuántos metros se repite.
const GIRO := 4.6
const ONDA := 1.25
const ONDA_SUELTA := 1.6
const ONDA_LARGO := 13.0
## Suelta: lo que frena por segundo si nadie la lleva (cuanto más rápido venía, más), y cuánto se apura y se afloja en cada curva de la onda.
const FRENA := 14.0
const ENVION := 0.16
## Enroscada: del borde de la primera vuelta al de la última, y cuántas vueltas da.
const ROSCA := Vector2(4.3, 3.5)
const VUELTAS := 2.6
## Lo que tiene en el medio: radio y alto. El cuello lo rodea o le pasa por arriba.
const TESORO := Vector2(2.1, 7.6)
## Apoyada sobre sí misma se aplasta un poco. RAMPA: qué tan empinado sube el lomo para pasar por encima.
const APLASTA := 0.93
const RAMPA := 0.5
## A los que están más cerca que esto por el cuerpo no se les sube encima.
const VECINAS := 6
## Aunque venga apurada, nunca se mete más que esto en sí misma. APARTA: qué tan rápido se corre el cuello de encima del cuerpo.
const DURO := 0.86
const TREPA := 22.0
const APARTA := 16.0
const BAJA := 7.0
## El cuello: lo más que dobla en cada vértebra, y la cabeza contra el cuello (radianes).
const DOBLA := 0.42
const DOBLA_CABEZA := 0.55
## Lo de más abajo de la cabeza, en sus ejes (z para adelante), para que no se meta en el piso: la cabeza, la mandíbula (que gira
## en GOZNE) y la máscara. MUERDE: cuánto se clavan los dientes con la boca abierta.
const APOYOS: Array[Vector3] = [Vector3(0, -0.77, -0.4), Vector3(0, -0.75, 0.4), Vector3(1.5, -0.23, 0.9), Vector3(-1.5, -0.23, 0.9), Vector3(0.7, -0.25, 2.1), Vector3(-0.7, -0.25, 2.1), Vector3(0.5, -0.27, 2.75), Vector3(-0.5, -0.27, 2.75), Vector3(0, -0.06, 3.2)]
const APOYOS_BOCA: Array[Vector3] = [Vector3(0, -0.74, 0.6), Vector3(0, -0.62, 1.6), Vector3(0, -0.46, 2.4), Vector3(0, -0.31, 3.2), Vector3(0.9, -0.4, 1.9), Vector3(-0.9, -0.4, 1.9)]
const APOYOS_MASCARA: Array[Vector3] = [Vector3(1.9, -0.7, 0.5), Vector3(1.5, -0.4, 1.3), Vector3(1.6, -0.4, -0.1), Vector3(2.2, 0.3, 0.6)]
const GOZNE := Vector3(0, -0.25, 0.65)
const MUERDE := 0.2
## Alzada como cobra, o apoyada en el piso, la cabeza va a escuadra con el cuello.
const DOBLA_COBRA := 1.1
## Cuánto puede girar cada tramo por segundo, por cada metro por segundo que se mueve la cabeza.
const GIRA_CUELLO := 0.35
## Tirando un mordisco puede doblar más, y estirarse hasta estos metros.
const DOBLA_APURO := 0.65
const ESTIRON := 6.0
## Qué tan duro es, cuánto se arquea para arriba, y cuántas veces por cuadro se acomoda. ASIENTA: al ponerla de golpe.
const DURA := 0.45
const ARCO := 0.05
const VUELTAS_VARA := 9
const ASIENTA := 40
## Qué tan rápido se destuerce, por segundo, y desde cuánto le conviene darse vuelta para el otro lado.
const TUERCE_VA := 4.0
const TUERCE_TOPE := 4.2
## Cuántas vértebras del final son la cola que pega, y qué tan empinado cuelga el cuerpo al salir de la rosca.
const COLA := 13
const CUELGA := 0.9

## Dónde quedó cada vértebra, mirando hacia la cabeza (+Z), y la cabeza.
var vertebras: Array[Transform3D] = []
var cabeza := Transform3D.IDENTITY
## A dónde va la cabeza, y hacia dónde mira.
var cabeza_en := Vector3(0, 3, 6)
var cabeza_mira := Vector3.BACK
## De 0 a 1: cuánto culebrea al avanzar.
var ondula := 1.0
## Cuánto se echa para atrás el cuello al levantarse.
var arquea := 0.45
## Lo más rápido que se mueve cada parte del cuello, por segundo. Un ataque lo puede subir.
var rapidez_cuello := 18.0
var radios := PackedFloat32Array()
## La guía, sin la onda, y para dónde va.
var guia := Vector2.ZERO
var rumbo := Vector2(0, 1)
## Lo que lleva recorrido, y cuántos radianes lleva enroscados.
var recorrido := 0.0
var enroscado := 0.0
## Alrededor de qué se enrosca: el cuello lo esquiva. INF: nada.
var tesoro := Vector2.INF
## Peleando. Cuánto se le estira el cuello, para llegar al techo.
var estira := 1.0
## Dónde va la cola: recibe de 0 (donde sale del cuerpo) a 1 (la punta) y devuelve el lugar. cola_peso, de 0 a 1.
var cola := Callable()
var cola_peso := 0.0
## El anillo con el que abraza: dónde está el centro, y cuánto se cerró (1: abierto).
var anillo := Vector2.INF
var aprieta := 1.0
## Un tramo del cuerpo que pega de costado: cuál (el que pasa por ahí) y cuánto se corre.
var latigo_en := Vector2.INF
var latigo_va := Vector2.ZERO
## Cuánto tiene abierta la boca, en radianes, y si lleva puesta la máscara: es lo que apoya en el piso.
var mandibula := 0.0
var con_mascara := true
## Sin rosca que cuidar, va con envión: acelera de a poco, frena resbalando y dobla suave.
var suelta := false
var acelera := 20.0
## Hasta dónde puede ir la guía: el vidrio.
var limite := Rect2(-1000, -1000, 2000, 2000)
## Si el lugar no es un rectángulo, el punto más cercano por donde entra.
var encaja := Callable()
## Hasta dónde pueden ir el cuello y la cabeza.
var vidrio := Rect2(-1000, -1000, 2000, 2000)

var _huella := PackedVector2Array()
var _alto := PackedFloat32Array()
## De 0 a 1: la capucha abierta, que no se puede retorcer.
var capucha := 0.0
## La vara del cuello: la cabeza, las AIRE vértebras y la base. Y lo que recuerda de un cuadro al otro.
var _vara: Array[Vector3] = []
var _iba: Array[Vector3] = []
var _aparta: Array[Vector3] = []
var _base := Vector3.ZERO
var _cabeza_real := Vector3.ZERO
var _tuerce := 0.0
var _apuro := 0.0
var _angulo := INF
var _recorria := 0.0
var _va := 0.0                         # a cuánto va, y si este cuadro alguien la llevó
var _llevada := false
var _casa := {}                        # cómo estaba enroscada antes de salir, para volver igual


func _init() -> void:
	for i in CUANTAS:
		radios.append(radio(VERTEBRA + i))
		vertebras.append(Transform3D.IDENTITY)
	_alto.resize(CUANTAS)


## El alto de la panza al centro, a esa distancia del hocico. Tiene que ser el de medidas() en piezas_kiyohime.py.
static func radio(m: float) -> float:
	const DONDE := [3.2, 4.2, 6.0, 9.0, 14.0, 22.0, 50.0, 60.0, 68.0, 74.0, 78.2, 80.0]
	const CUANTO := [0.98, 0.86, 0.82, 0.90, 1.04, 1.15, 1.15, 1.09, 0.92, 0.56, 0.22, 0.04]
	for i in range(1, DONDE.size()):
		if m <= DONDE[i]:
			return lerpf(CUANTO[i - 1], CUANTO[i], clampf((m - DONDE[i - 1]) / (DONDE[i] - DONDE[i - 1]), 0.0, 1.0)) * 0.92
	return 0.04


## La pone entera, de golpe, estirada detrás de este punto.
func estirar(donde: Vector2, hacia: Vector2) -> void:
	_casa = {}
	suelta = false
	_va = 0.0
	_recorria = 0.0
	guia = donde
	rumbo = hacia.normalized()
	recorrido = 0.0
	enroscado = 0.0
	_angulo = INF
	_huella.clear()
	for i in range(int(LARGO / HUELLA) + 8, -1, -1):
		_huella.append(donde - rumbo * i * HUELLA)
	_asentar()


## La pone entera, de golpe, a lo largo de un camino, con la guía a esos metros del principio. Si el camino es más corto
## que ella, la cola sigue derecho.
func tender(ruta: Curve2D, hasta: float) -> void:
	var estaba := suelta
	var venia := (ruta.sample_baked(0.5) - ruta.sample_baked(0.0)).normalized()
	var va := ruta.sample_baked(hasta)
	estirar(va, va - ruta.sample_baked(hasta - 0.5))
	suelta = estaba
	for i in _huella.size():
		var s := hasta - (_huella.size() - 1 - i) * HUELLA
		_huella[i] = ruta.sample_baked(maxf(s, 0.0)) + venia * minf(s, 0.0)
	_asentar()


## La pone entera, de golpe, enroscada alrededor de este punto, con la cabeza saliendo hacia ese ángulo.
func enroscada(centro: Vector2, sale: float) -> void:
	var desde := sale - VUELTAS * TAU
	estirar(centro + Vector2(cos(desde), sin(desde)) * ROSCA.x, Vector2(-sin(desde), cos(desde)))
	ondula = 0.0
	while enroscar(0.02, centro, 6.0):
		pass
	_casa = {"huella": _huella.size(), "guia": guia, "rumbo": rumbo, "recorrido": recorrido, "enroscado": enroscado}
	_asentar()


## Avanza hacia un punto, doblando lo que puede.
func avanzar(delta: float, destino: Vector2, rapidez: float) -> void:
	_angulo = INF
	enroscado = 0.0
	_ir(delta, destino, rapidez, GIRO)


## Sale de la rosca sin desarmarla: el cuerpo se va desenrollando atrás de la cabeza.
func salir(delta: float, destino: Vector2, rapidez: float) -> void:
	_ir(delta, destino, rapidez, GIRO)


## Da la vuelta alrededor de alguien, del lado que le queda más a mano.
func rodear(delta: float, centro: Vector2, r: float, rapidez: float) -> void:
	var d := guia - centro
	var lado := 1.0 if d.cross(rumbo) >= 0.0 else -1.0
	var ve := d.angle() + lado * clampf(1.6 / r, 0.0, 0.6)
	if d.length() > r + 2.0:
		ve = d.angle() + lado * acos(clampf(r / d.length(), -1.0, 1.0))
	_ir(delta, centro + Vector2.from_angle(ve) * r, rapidez, r * 0.6)


## Corre los últimos metros de la huella: el anillo sigue al que está adentro.
func correr(metros: float, cuanto: Vector2) -> void:
	guia += cuanto
	var n := _huella.size()
	for i in range(maxi(n - int((metros + 10.0) / HUELLA), int(_casa.get("huella", 0))), n):
		_huella[i] += cuanto * smoothstep(metros + 10.0, metros, (n - i) * HUELLA)


## Deja la rosca para siempre: ya no tiene a dónde volver.
func soltar() -> void:
	_casa = {}
	suelta = true


## Va para atrás por su propia huella, mientras le quede.
func retroceder(delta: float, rapidez: float) -> void:
	_llevada = true
	_va = move_toward(_va, 0.0 if _va > 0.5 else -rapidez, acelera * delta)
	if suelta and _va > 0.0:  # primero frena
		_seguir(delta, _va)
		return
	recorrido -= _recular((-_va if suelta else rapidez) * delta, int(LARGO / HUELLA) + 24)


## Desanda estos metros de huella, de a poco y no de a puntos: si no, el cuerpo va a los tirones. Devuelve cuánto pudo.
func _recular(metros: float, hasta: int) -> float:
	guia += _onda()  # la onda ya está dibujada en la huella
	ondula = 0.0
	var falta := metros
	while falta > 0.0 and _huella.size() > hasta:
		var d := guia.distance_to(_huella[-1])
		if d > falta:
			guia = guia.move_toward(_huella[-1], falta)
			falta = 0.0
		else:
			falta -= d
			guia = _huella[-1]
			_huella.resize(_huella.size() - 1)
	rumbo = (guia - _huella[-3]).normalized()
	return metros - falta


## Cuánto cuerpo tiene afuera de la rosca.
func afuera() -> float:
	return maxf(recorrido - _casa.recorrido, 0.0) if _casa else 0.0


## Vuelve para atrás por donde salió. Devuelve si todavía le falta.
func volver(delta: float, rapidez: float) -> bool:
	var queda := afuera()
	var va := minf(rapidez, 3.0 + 10.0 * queda) * delta  # llega frenando
	recorrido -= va
	if recorrido <= _casa.recorrido or _huella.size() <= _casa.huella:
		_huella.resize(_casa.huella)
		guia = _casa.guia
		rumbo = _casa.rumbo
		recorrido = _casa.recorrido
		return false
	_recular((_huella.size() - _casa.huella) * HUELLA * va / queda, _casa.huella)
	return true


## Da vueltas alrededor de un punto, cada vez más cerrado. Devuelve si todavía le falta.
func enroscar(delta: float, centro: Vector2, rapidez: float) -> bool:
	if enroscado >= VUELTAS * TAU:
		return false
	var d := guia - centro
	var a := d.angle()
	var r := lerpf(ROSCA.x, ROSCA.y, enroscado / (VUELTAS * TAU))
	if d.length() < r + 1.2:  # ya está en la rosca: cuenta lo que gira
		if _angulo != INF:
			enroscado += maxf(wrapf(a - _angulo, -PI, PI), 0.0)
		_angulo = a
	var ve := a + clampf(1.6 / r, 0.0, 0.6)
	if d.length() > r + 2.5:  # de lejos, apunta a donde el círculo le queda de costado
		ve = a + acos(clampf(r / d.length(), -1.0, 1.0))
	_ir(delta, centro + Vector2.from_angle(ve) * r, rapidez, ROSCA.y * 0.7)
	return true


func _ir(delta: float, destino: Vector2, rapidez: float, cerrado: float) -> void:
	if suelta:
		_llevada = true
		_va = move_toward(maxf(_va, 0.0), rapidez, acelera * delta)
		rapidez = _va * (1.0 + ENVION * ondula * sin(recorrido * TAU / ONDA_LARGO * 2.0))
	var falta := wrapf((destino - guia).angle() - rumbo.angle(), -PI, PI)
	var gira := rapidez * delta / cerrado
	if suelta:
		falta *= minf(rapidez * delta * 0.9, 1.0) if absf(falta) < 0.4 else 1.0
	rumbo = rumbo.rotated(clampf(falta, -gira, gira))
	_seguir(delta, rapidez)


func _seguir(delta: float, rapidez: float) -> void:
	var era := guia
	var quiere := guia + rumbo * rapidez * delta
	guia = quiere.clamp(limite.position, limite.end)
	if encaja.is_valid():
		guia = encaja.call(guia)
	if guia.is_equal_approx(quiere):
		recorrido += rapidez * delta
	else:  # contra el borde: resbala a lo largo, y no cuenta como andado lo que no anduvo
		var paso := guia - era
		recorrido += minf(paso.length(), absf(rapidez * delta)) * signf(rapidez)
		if paso.length() > 0.1 * rapidez * delta:
			rumbo = rumbo.slerp(paso.normalized(), minf(8.0 * delta, 1.0))
	var va := guia + _onda()
	var ultimo := _huella[-1]
	while ultimo.distance_to(va) >= HUELLA:
		ultimo = ultimo.move_toward(va, HUELLA)
		_huella.append(ultimo)
	if _huella.size() > 1200:
		_huella = _huella.slice(_huella.size() - int(LARGO / HUELLA) - 16)


## Cuánto se corre para el costado, culebreando.
func _onda() -> Vector2:
	return rumbo.orthogonal() * (ONDA_SUELTA if suelta else ONDA) * ondula * sin(recorrido * TAU / ONDA_LARGO)


## Un punto de la huella, a esta distancia de la guía para atrás.
func _en_huella(atras: float) -> Vector2:
	var va := guia + _onda()
	var resto := _huella[-1].distance_to(va)
	if atras <= resto:
		return va.lerp(_huella[-1], atras / maxf(resto, 0.0001))
	var i := (atras - resto) / HUELLA
	var n := maxi(_huella.size() - 1 - int(i), 1)
	return _huella[n].lerp(_huella[n - 1], i - floorf(i))


func _asentar() -> void:
	_vara.clear()
	for i in CUANTAS:
		_alto[i] = -1.0
	acomodar(0.0)


## Pone cada vértebra en su lugar. Va después de avanzar y de decir dónde va la cabeza.
func acomodar(delta: float) -> void:
	if suelta and not _llevada:  # nadie la lleva: frena resbalando
		_va = move_toward(_va, 0.0, (FRENA + 14.0 * absf(_va)) * delta)  # también yendo para atrás: si no, se dispara
		if _va > 0.0:
			_seguir(delta, _va)
	_llevada = false
	var plano := PackedVector2Array()
	plano.resize(CUANTAS)
	for i in range(AIRE, CUANTAS):
		plano[i] = _en_huella(i - AIRE)
		if aprieta < 1.0:
			var d := plano[i] - anillo
			plano[i] = anillo + d * lerpf(1.0, aprieta, smoothstep(9.0, 6.0, d.length()))
		if latigo_va != Vector2.ZERO:
			plano[i] += latigo_va * smoothstep(10.0, 1.5, plano[i].distance_to(latigo_en))
		if suelta:  # ni el coletazo ni la onda la meten en el vidrio
			var sobra := Vector2.ONE * maxf(1.8 - radios[i], 0.0)
			plano[i] = plano[i].clamp(vidrio.position - sobra, vidrio.end + sobra)
	_apoyar(delta, plano)
	var puntos := PackedVector3Array()
	puntos.resize(CUANTAS)
	for i in range(AIRE, CUANTAS):
		puntos[i] = Vector3(plano[i].x, _alto[i], plano[i].y)
		if cola_peso > 0.0 and i >= CUANTAS - COLA:
			var u := float(i - CUANTAS + COLA + 1) / COLA
			puntos[i] = puntos[i].lerp(cola.call(u), cola_peso * smoothstep(0.0, 0.3, u))
	if cola_peso > 0.0:
		_cola_por_arriba(puntos)
	for i in range(AIRE, CUANTAS):
		var hacia := puntos[maxi(i - 1, AIRE)] - puntos[mini(i + 1, CUANTAS - 1)]
		if i == AIRE:
			var frente := _en_huella(0.0) - _en_huella(0.4)
			hacia = Vector3(frente.x, (puntos[i].y - puntos[i + 1].y) * frente.length(), frente.y)
		elif i == CUANTAS - 1:
			var frente := _en_huella(i - AIRE - 0.4) - _en_huella(i - AIRE + 0.4)
			hacia = Vector3(frente.x, 0, frente.y) if cola_peso == 0.0 else puntos[i - 1] - puntos[i]
		vertebras[i] = Transform3D(_mirando(hacia, Vector3.UP), puntos[i])
	_levantar(delta)


## La altura de cada tramo: en el piso, o arriba de lo que ya estaba ahí. De la cola a la cabeza, que es como fue llegando.
func _apoyar(delta: float, plano: PackedVector2Array) -> void:
	var alto := PackedFloat32Array()
	alto.resize(CUANTAS)
	var cruces := PackedVector3Array()  # quién pasa por encima de quién, y a qué distancia de costado
	for i in range(CUANTAS - 1, AIRE - 1, -1):
		var y := radios[i]
		for j in range(i + VECINAS, CUANTAS):
			var junto := (radios[i] + radios[j]) * APLASTA
			var lejos := plano[i].distance_squared_to(plano[j])
			if lejos < junto * junto:
				cruces.append(Vector3(i, j, lejos))
				y = maxf(y, alto[j] + sqrt(junto * junto - lejos))
		alto[i] = y
		# lo de atrás ya tiene que venir subiendo
		var k := i + 1
		while k < CUANTAS and alto[k] < alto[k - 1] - RAMPA:
			alto[k] = alto[k - 1] - RAMPA
			k += 1
	for i in range(AIRE + 1, CUANTAS):
		alto[i] = maxf(alto[i], alto[i - 1] - RAMPA)
	if afuera() > 0.0 or not _casa:  # y lo que sale de la rosca cuelga: no cae a pique
		for i in range(CUANTAS - 2, AIRE - 1, -1):
			alto[i] = maxf(alto[i], alto[i + 1] - CUELGA)
	for vez in 2:
		var antes := alto.duplicate()
		for i in range(AIRE + 1, CUANTAS - 1):
			alto[i] = maxf(radios[i], (antes[i - 1] + antes[i] * 2.0 + antes[i + 1]) / 4.0)
	var va := clampf(absf(recorrido - _recorria) / maxf(delta, 0.0001), 0.0, 60.0)
	_recorria = recorrido
	var sigue := 1.0 - exp(-(BAJA + va * 1.2) * delta)
	var era := _alto.duplicate()
	for i in range(AIRE, CUANTAS):
		_alto[i] = alto[i] if _alto[i] < 0.0 else lerpf(_alto[i], alto[i], sigue)
	for x in cruces:  # van de la cola a la cabeza: el de abajo ya está en su lugar
		var i := int(x.x)
		var j := int(x.y)
		var junto := (radios[i] + radios[j]) * DURO
		if x.z < junto * junto:
			var sube := _alto[j] + sqrt(junto * junto - x.z)
			if era[i] >= 0.0 and delta > 0.0:  # trepa rápido, pero no de un salto
				sube = minf(sube, era[i] + TREPA * delta)
			_alto[i] = maxf(_alto[i], sube)


## La cola que pega salta por encima del cuerpo que tenga en el camino.
func _cola_por_arriba(puntos: PackedVector3Array) -> void:
	for i in range(CUANTAS - COLA, CUANTAS):
		for j in range(AIRE, CUANTAS - COLA - VECINAS):
			var junto := (radios[i] + radios[j]) * DURO
			var lejos := Vector2(puntos[i].x - puntos[j].x, puntos[i].z - puntos[j].z).length_squared()
			if lejos < junto * junto:
				puntos[i].y = maxf(puntos[i].y, puntos[j].y + sqrt(junto * junto - lejos))
	for vez in 2:
		for i in range(CUANTAS - COLA + 1, CUANTAS - 1):
			puntos[i].y = maxf(puntos[i].y, (puntos[i - 1].y + puntos[i + 1].y) * 0.5)


## La parte que va en el aire es una vara elástica: la sostiene el piso de un lado y la cabeza del otro, siempre mide lo
## mismo y reparte la curva entre todas las vértebras. Arranca de cómo estaba en el cuadro anterior, así nunca cambia de
## forma de golpe. Al final se arma de la base a la cabeza con el doblez de cada junta limitado: si no llega, no llega la
## cabeza, pero el cuello no se quiebra.
func _levantar(delta: float) -> void:
	var base := vertebras[AIRE].origin
	var abajo := (base - vertebras[AIRE + 1].origin).normalized()
	var mira := cabeza_mira.normalized()
	var de_golpe := delta <= 0.0 or _vara.is_empty()
	_apuro = maxf(smoothstep(30.0, 80.0, rapidez_cuello), 0.0 if de_golpe else _apuro - 2.5 * delta)  # tirando un mordisco
	var apuro := smoothstep(0.0, 1.0, _apuro)
	if de_golpe:
		_vara.clear()
		_aparta.clear()
		for i in AIRE + 1:  # sube derecho y después va para donde mira
			var sube := smoothstep(0.0, 1.0, float(AIRE - i) / AIRE)
			_vara.append(base + abajo * (AIRE - i) * 0.25 + (Vector3.UP * sube * 6.0) + mira * sube * 2.0)
		_vara.append(base)
		_base = base
		_cabeza_real = cabeza_en
	var lleva := base - _base
	_base = base
	for i in AIRE + 1:
		_vara[i] += lleva
	_vara[AIRE + 1] = base
	_cabeza_real = _cabeza_real.move_toward(_esquivar(cabeza_en, 1.5), INF if de_golpe else rapidez_cuello * delta)
	var h := base + (_cabeza_real - base).limit_length((CUELLO - CABEZA) * estira * 0.97)
	h.y = maxf(h.y, _apoya(_mirando(mira, Vector3.UP)))
	h = _sin_vidrio(h)

	# para dónde se arquea lo que le sobra: para arriba, para atrás y para afuera de lo que tiene en el medio
	var arco := Vector3.UP * 0.9 - Vector3(mira.x, 0, mira.z).normalized() * arquea
	if tesoro != Vector2.INF:
		var del_centro := Vector3(base.x - tesoro.x, 0, base.z - tesoro.y)
		arco += del_centro.normalized() * 0.7 * smoothstep(9.0, 4.0, del_centro.length())
	var cerca := PackedInt32Array()  # los tramos apoyados con los que se puede chocar
	for j in range(AIRE + VECINAS, CUANTAS):
		if vertebras[j].origin.distance_squared_to(base) < 196.0:
			cerca.append(j)
	for paso in ASIENTA if de_golpe else 1:
		for i in range(1, AIRE + 1):
			var q := float(i) / (AIRE + 1)
			_vara[i] += arco * ARCO * 4.0 * q * (1.0 - q)
		for vez in VUELTAS_VARA * (1 + roundi(apuro)):
			_vara[0] = h
			_vara[1] = _vara[1].lerp(h - mira * (VERTEBRA - CABEZA) * estira, 0.5)
			_vara[2] = _vara[2].lerp(h - mira * (VERTEBRA - CABEZA + 1.0) * estira, 0.3)
			_vara[AIRE] = _vara[AIRE].lerp(base + abajo, 0.5)
			for i in range(1, AIRE + 1):  # que se enderece: la curva se reparte
				var falta := ((_vara[i - 1] + _vara[i + 1]) * 0.5 - _vara[i]) * DURA
				_vara[i] += falta
				if i > 1:
					_vara[i - 1] -= falta * 0.5
				if i < AIRE:
					_vara[i + 1] -= falta * 0.5
			for i in range(AIRE, -1, -1):  # y que cada tramo mida lo que mide
				var d := _vara[i] - _vara[i + 1]
				var sobra := d * (1.0 - _mide(i) * estira / maxf(d.length(), 0.001))
				if i == AIRE:
					_vara[i] -= sobra
				else:
					_vara[i] -= sobra * 0.5
					_vara[i + 1] += sobra * 0.5
			if vez % 3 == 2:
				_apartar(cerca)

	# la arma de la base a la cabeza
	var gira := (rapidez_cuello * GIRA_CUELLO + 40.0 * apuro) * delta
	var dobla := lerpf(DOBLA, DOBLA_APURO, apuro) * estira
	_iba.resize(AIRE + 1)
	var va := abajo
	var punto := base
	for i in range(AIRE, -1, -1):
		var quiere := (_vara[i] - punto).normalized()
		if not de_golpe:
			quiere = _hasta(_iba[i], quiere, gira)
		va = _hasta(va, quiere, dobla)
		_iba[i] = va
		punto += va * _mide(i) * estira
		punto.y = maxf(punto.y, radios[maxi(i - 1, 0)])
		_vara[i] = punto
	if apuro > 0.0:  # el mordisco tiene que llegar justo: lo que falta lo pone el cuello, estirándose apenas
		var falta := (h - punto).limit_length(ESTIRON) * apuro
		for i in AIRE + 1:
			_vara[i] += falta * smoothstep(0.0, 1.0, float(AIRE + 1 - i) / (AIRE + 1))
	_correr_de_si_misma(cerca, mira, delta)
	var arriba := vertebras[AIRE + 1].basis.y
	var antes := vertebras[AIRE + 1].basis.z
	for i in range(AIRE, -1, -1):
		var d := (_vara[i] - (_vara[i + 2] if i < AIRE else vertebras[AIRE + 1].origin)).normalized()
		arriba = Quaternion(antes, d) * arriba  # lleva el lomo sin retorcerlo
		antes = d
		vertebras[i] = Transform3D(_mirando(d, arriba), _vara[i + 1])
	var escuadra := maxf(capucha, smoothstep(4.0, 2.0, h.y))
	cabeza = Transform3D(_mirando(_hasta(antes, mira, lerpf(DOBLA_CABEZA, DOBLA_COBRA, escuadra)), Vector3.UP), _vara[0])
	arriba = Quaternion(antes, cabeza.basis.z) * arriba
	var sube := _apoya(cabeza.basis) - cabeza.origin.y
	if sube > 0.0:  # la cabeza choca con el piso, y el cuello la acompaña
		cabeza.origin.y += sube
		for i in AIRE:
			var cuanto := sube * smoothstep(0.0, 1.0, float(AIRE - i) / AIRE)
			vertebras[i].origin.y += cuanto
	for i in AIRE:
		vertebras[i].origin.y = maxf(vertebras[i].origin.y, radios[i])
		if suelta:  # al correrse de sí misma, el cuello tampoco se pasa del vidrio
			var sobra := maxf(1.8 - radios[i], 0.0)
			vertebras[i].origin.x = clampf(vertebras[i].origin.x, vidrio.position.x - sobra, vidrio.end.x + sobra)
			vertebras[i].origin.z = clampf(vertebras[i].origin.z, vidrio.position.y - sobra, vidrio.end.y + sobra)
	for i in AIRE + 1:
		_vara[i].y = cabeza.origin.y if i == 0 else vertebras[i - 1].origin.y
	# lo que quedó torcido contra la cabeza se reparte antes de llegar al moño, que queda derecho. Sigue contando pasada la
	# media vuelta, para no dar un latigazo.
	var tuerce := arriba.signed_angle_to(cabeza.basis.y, cabeza.basis.z)
	var cambia := wrapf(tuerce - _tuerce, -PI, PI)
	_tuerce += cambia if de_golpe else clampf(cambia, -TUERCE_VA * delta * (1.0 + 4.0 * capucha), TUERCE_VA * delta * (1.0 + 4.0 * capucha))
	if absf(_tuerce) > TUERCE_TOPE:
		_tuerce = wrapf(_tuerce, -PI, PI)
	# con la capucha abierta se tuerce más abajo, para que la capucha quede de frente entera
	var desde := lerpf(3.0, 7.0, capucha)
	var hasta := lerpf(AIRE, AIRE + 5.0, capucha)
	var tarde := wrapf(tuerce - _tuerce, -PI, PI) * capucha  # y no puede llegar tarde: le quedaría de costado
	for i in ceili(hasta):
		var b := vertebras[i].basis
		vertebras[i].basis = b.rotated(b.z, (_tuerce + tarde) * smoothstep(hasta, desde, i))


## Lo más bajo que puede estar la cabeza girada así, con la boca como la tiene, sin meterse en el piso.
func _apoya(gira: Basis) -> float:
	var baja := 0.0
	for p in APOYOS:
		baja = minf(baja, (gira * p).y)
	var abre := gira * Basis(Vector3.RIGHT, mandibula)
	var gozne := gira * GOZNE
	for p in APOYOS_BOCA:
		baja = minf(baja, (gozne + abre * (p - GOZNE)).y)
	baja += MUERDE * smoothstep(0.2, 0.7, mandibula)
	if con_mascara:
		for p in APOYOS_MASCARA:
			baja = minf(baja, (gira * p).y)
	return 0.04 - baja


## Lo que del cuello y de la cabeza quedó metido en el resto del cuerpo se corre afuera, sobre todo para arriba: se apoya en sí
## misma. Lo hace seguido y no de golpe, y los vecinos lo acompañan.
func _correr_de_si_misma(cerca: PackedInt32Array, mira: Vector3, delta: float) -> void:
	_aparta.resize(AIRE + 1)
	var quiere: Array[Vector3] = []
	for i in AIRE + 1:
		var sale := _saca(_vara[i] + _aparta[i], 1.05 if i == 0 else radios[i - 1], cerca)
		if i == 0:
			for adelante: float in [1.5, 2.8]:
				sale += _saca(_vara[0] + _aparta[0] + sale + mira * adelante, 0.8, cerca)
		quiere.append(_aparta[i] + sale)
	for vez in 2:
		for i in range(1, AIRE):
			var medio := (quiere[i - 1] + quiere[i + 1]) * 0.5
			if medio.length() > quiere[i].length():
				quiere[i] = medio
	var va := 1.0 if delta <= 0.0 else 1.0 - exp(-APARTA * delta)
	for i in AIRE + 1:
		if quiere[i].is_equal_approx(_aparta[i]):  # ya no toca: vuelve
			quiere[i] = _aparta[i] * 0.55
		_aparta[i] = _aparta[i].lerp(quiere[i], va).limit_length(3.5)
		_vara[i] += _aparta[i] * smoothstep(0.0, 3.0, AIRE + 1 - i)


func _saca(x: Vector3, gordo: float, cerca: PackedInt32Array) -> Vector3:
	var era := x
	for j in cerca:
		var d := x - vertebras[j].origin
		var junto := (gordo + radios[j]) * APLASTA
		if d.length_squared() < junto * junto:
			d.y = maxf(d.y, 0.15) + 0.25 * d.length()
			x = vertebras[j].origin + d.normalized() * junto
	return x - era


## Cuánto mide el tramo de la vara que sale de ese punto para atrás.
static func _mide(i: int) -> float:
	return VERTEBRA - CABEZA if i == 0 else 1.0


## Gira de una dirección a la otra, sin pasarse de ese ángulo.
static func _hasta(de: Vector3, a: Vector3, tope: float) -> Vector3:
	var cuanto := de.angle_to(a)
	if cuanto <= tope:
		return a
	var eje := de.cross(a)
	if eje.length() < 0.001:
		eje = Vector3.UP if absf(de.y) < 0.9 else Vector3.RIGHT
	return de.rotated(eje.normalized(), tope)


## Saca el cuello del piso, de la campana y del resto del cuerpo.
func _apartar(cerca: PackedInt32Array) -> void:
	for i in range(1, AIRE + 1):
		var gordo := radios[i - 1]
		var x := _esquivar(_vara[i], gordo)
		for j in cerca:
			var d := x - vertebras[j].origin
			var junto := (gordo + radios[j]) * APLASTA
			var lejos := d.length_squared()
			if lejos < junto * junto and lejos > 0.0001:
				x += d * (junto / sqrt(lejos) - 1.0)
		x.y = maxf(x.y, gordo)
		_vara[i] = _sin_vidrio(x)


func _sin_vidrio(x: Vector3) -> Vector3:
	return Vector3(clampf(x.x, vidrio.position.x, vidrio.end.x), x.y, clampf(x.z, vidrio.position.y, vidrio.end.y))


## Lo saca de adentro de lo que está abrazando.
func _esquivar(x: Vector3, gordo: float) -> Vector3:
	if tesoro == Vector2.INF:
		return x
	var d := Vector2(x.x, x.z) - tesoro
	var falta := (TESORO.x + gordo - d.length()) * smoothstep(TESORO.y + gordo, TESORO.y, x.y)
	if falta <= 0.0:
		return x
	d = d.normalized() * falta
	return x + Vector3(d.x, 0, d.y)


static func _mirando(z: Vector3, arriba: Vector3) -> Basis:
	z = z.normalized()
	var x := arriba.cross(z).normalized()
	return Basis(x, z.cross(x), z)
