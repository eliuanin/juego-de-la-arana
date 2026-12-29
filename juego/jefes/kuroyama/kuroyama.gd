class_name Kuroyama
extends CharacterBody3D
## Kuroyama, el escarabajo luchador de sumo. En la primera fase pelea parado en dos patas, con las manos y el abanico. A media
## vida se cae de verdad, se ríe, clava el abanico en el borde y saca las alas: la segunda es en seis patas, con el cuerno, y vuela.
##
## La pelea es por el terreno. Cada golpe que le desvían lo hace retroceder un paso; si pisa la paja del borde pierde pie y cae
## panza arriba, y ahí se le pega. En el medio del ring hacen falta unos siete desvíos; con el borde atrás, dos o tres. Entre
## combo y combo va volviendo al centro. Si le pega él, la empuja a ella: afuera del ring cae del tronco, pierde un poco de vida,
## y él la espera arriba.
##
## Colgada del techo o de una pared no está a salvo: le tira una onda de viento. Abajo del
## tronco tampoco: le tira sal, y con el viento al revés la chupa para adentro del ring. El ataque en caída lo corre dos pasos y le corta lo que esté haciendo.
## Cada combo lo lleva combate_kuroyama.gd. El origen está en el piso y mira a +Z.

## Terminó de presentarse: ver terrarios/pelea.gd.
signal se_presento
signal cayo

const CAPA := 8
## Más arriba que esto no la alcanza con las manos.
const ALTURA := 5.0
const GIRO := 3.6
const CAMINA := 3.0
## Qué tan rápido arranca y frena, caminando y girando: es pesado, nada le sale de golpe.
const ARRANCA := 9.0
const ARRANCA_GIRO := 16.0
## Entre combo y combo vuelve para el centro a esta velocidad, y se queda quieto descansando este rato.
const VUELVE := 1.3
const DESCANSO := 1.0
const RONDA := Vector2(0.5, 1.1)
## Con menos de esta parte de la vida a veces encadena dos combos, con este respiro en el medio, y va un poco más rápido.
const APURA := 0.5
const APURA_AZAR := 0.4
const APURA_DESCANSO := 0.35
const APURA_RAPIDEZ := 1.1
## Hasta dónde camina, y hasta dónde lo tienen que correr para que pise la paja (distancia que le falta para llegar a ella).
const BORDE := 1.7
const PIERDE_PIE := 1.2
## Cuánto lo corren: el ataque en caída, un cargado especial y un rojo bien contestado. Y en cuánto tiempo se desliza.
const PASO_CAIDA := 4.0
const PASO_CARGADO := 2.0
const PASO_ROJO := 3.0
const DESLIZA := 9.0
## Panza arriba: cuánto tarda en caer, cuánto queda, y dónde le entra la katana del remate.
const CAE := 0.88
const PANZA_ARRIBA := 3.5
const PANZA := Vector3(0.0, 4.7, 0.0)
const ANCHO_REMATE := 2.4
const SE_LEVANTA := 1.2
## Afuera del ring: cuánto le saca si la tiró él, y cuánto la deja acomodarse cuando vuelve a subir.
const DANO_AFUERA := 8.0
const SUBIO := 0.7
## Cuánto la deja estar trepada antes de cada onda de viento, desde dónde arranca la carga, y cuántas van. Bajar un rato
## (OLVIDA) hace que empiece de nuevo por la primera.
const ESPERA_TREPADA := [2.0, 1.0, 0.5]
const CARGA_DESDE := [0.0, 0.45, 0.65]
const OLVIDA := 9.0
const TREPADA_ALTO := 3.0
## Afuera del ring: cuánto la deja antes de cada cosa que le tira (sal, viento, sal...), y a qué distancia del centro la espera.
const ESPERA_ABAJO := [2.2, 0.9, 0.7]
const ESPERA_A := 5.0
## Un hilo de frente se lo deja pasar; el segundo, si es antes de esto, lo agarra.
const HILOS := 2
const HILO_OLVIDA := 9.0
const HILO_FRENTE := 60.0
## Detrás o al costado desde este ángulo, el molinete.
const A_LA_ESPALDA := 75.0
const ATRAS_CERCA := 8.0

## A qué parte de la vida cambia de fase, y cuándo pasa cada cosa del cambio, en segundos desde que quedó panza arriba.
const CAMBIA_A := 0.5
const SE_DA_VUELTA := 1.66
const RISAS := [3.45, 3.71, 3.97, 4.23]
const REVOLEA := 4.96
const ALAS := 6.24
const PLANTA := 7.15
const BRAMA := 7.75
const SOPLA_LEJOS := 11.0
## La fase 2: camina más rápido, descansa menos, y con menos de esta vida encadena.
const CAMINA_2 := 4.6
const VUELVE_2 := 2.6
const DESCANSO_2 := 0.6
const APURA_2 := 0.3
const APURA_AZAR_2 := 0.5
## Cuánto más lejos se para, porque es más largo; y cuánto queda servido si le saltan la palanca, con el lomo a tiro del remate.
const MAS_LARGO := 1.8
const SERVIDO := 2.4
const LOMO_2 := Vector3(0.0, 4.5, -0.5)
const CAZA_DESDE := [0.0, 0.2, 0.35]
## El choque del cuerpo acostado en las seis patas: largo, alto y corrimiento para adelante.
const LARGO_2 := 7.4
const ALTO_2 := 2.4

## Si es falso, se queda en su lugar y no ataca.
@export var se_mueve := true
@export var ataca := true

var fase := 1
var estado := "ronda"
var azar := RandomNumberGenerator.new()
## Para qué lado camina en ronda y se corre en la salida falsa.
var lado := 1.0
var combate: CombateKuroyama
var entrada: EntradaKuroyama       # mientras se presenta
var _t := 0.0
var _dura := 0.6
var _ultimo := ""
var _seguidos := 0
var _desliza := Vector3.ZERO     # lo que le falta correrse para atrás
var _con_ella := false           # la araña lo sigue
var _rematada := false
var _ejes_remate := Transform3D.IDENTITY
var _la_empujo := false          # si ahora cae del ring, fue él
var _trepada := 0.0
var _ondas := 0
var _abajo := INF
var _fuera := 0.0                # cuánto hace que está afuera, cuánto que volvió, y cuántas le tiró
var _adentro := INF
var _tiradas := 0
var _hilos := 0
var _ultimo_hilo := INF
var _enganchada := false
var _marca := 0.0
var _anda := Vector3.ZERO        # a qué velocidad viene caminando, y a cuál quiere ir
var _quiere := Vector3.ZERO
var _girando := 0.0

var _clavable := false           # le saltaron la palanca
var _abanico: AbanicoClavado
var _zumbido: AudioStreamPlayer

@onready var vida: Vida = $Vida
@onready var modelo: ModeloKuroyama = $Modelo


func _ready() -> void:
	vida.defensa = _defender
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(_caer)
	vida.suena = "golpe_caparazon"
	combate = CombateKuroyama.new(self)
	add_child(combate)
	_zumbido = Sonidos.repetido(self, "zumbido")


func arena() -> ArenaKuroyama:
	return get_tree().get_first_node_in_group("terrario") as ArenaKuroyama


## La pelea arranca con su entrada larga (entrada_kuroyama.gd); al empezar de nuevo, solo una reverencia.
func entrar(otra_vez: bool) -> void:
	if otra_vez:
		modelo.hacer("venia")
		_pasar("saludo", modelo.dura("venia"))
		return
	_pasar("saludo")
	entrada = EntradaKuroyama.new()
	add_child(entrada)
	entrada.empezar(self, get_tree().get_first_node_in_group("aranas") as Arana)


func _physics_process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	velocity = Vector3.ZERO
	var antes := global_position
	if vida.actual <= 0.0 or not arana:
		_deslizar(delta, arana)
		_zumbar()
		if global_position.y > 0.0:
			_desplomarse(delta)
		return
	if fase == 1 and _toca_cambiar(arana):
		_empezar_cambio()
	var rapidez := APURA_RAPIDEZ if vida.actual < vida.maxima * _apura() and estado in ["ataque", "ronda", "descanso"] else 1.0
	modelo.rapidez = rapidez
	delta *= rapidez
	_t += delta
	_mirar_que_hace(delta, arana)
	_deslizar(delta, arana)
	_zumbar()
	if global_position.y > 0.0 and not combate.volando():  # lo bajaron del aire
		_desplomarse(delta)
	_quiere = Vector3.ZERO
	if estado == "ataque":
		if not combate.pasar(delta, arana) and estado == "ataque":
			_termino(arana)
	else:
		_comportarse(delta, arana)
	_andar(delta)
	velocity = (global_position - antes) / delta
	modelo.velocidad = velocity if _desliza == Vector3.ZERO else Vector3.ZERO


func _pasar(cual: String, dura := INF) -> void:
	estado = cual
	_t = 0.0
	_dura = dura


## Todavía no se lo puede sacar de lo que está haciendo.
func _ocupado() -> bool:
	return estado in ["saludo", "cambia", "cae", "panza_arriba", "se_levanta", "abierto"]


# ---- caminar

func _comportarse(delta: float, arana: Arana) -> void:
	var ella := arana.global_position
	var d := (ella - global_position) * Vector3(1, 0, 1)
	var lejos := d.length()
	if _ocupado():
		_girando = 0.0
	else:
		_mirarla(delta, ella)
	match estado:
		"saludo":
			if entrada:
				if not entrada.pasar(delta):
					entrada = null
					_pasar("ronda", EntradaKuroyama.ESPERA)
			elif _t >= _dura:
				se_presento.emit()
				_pasar("ronda", 0.4)
		"cambia":
			_cambiar(delta, arana)
		"cae":
			if _t >= CAE * 0.7 and _t - delta < CAE * 0.7:
				PisoRoto.golpear(get_parent(), global_position, 3.2)
				Sonidos.tocar(self, "sapo_aplasta", 3.0, 0.75)
				get_tree().call_group("camara_accion", "sacudir", 0.35)
			if _t >= CAE:
				modelo.hacer("patalea", 0.1)
				_pasar("panza_arriba", PANZA_ARRIBA)
		"panza_arriba":
			if _t >= _dura:
				modelo.hacer(_con_fase("se_levanta"), 0.15)
				_pasar("se_levanta", SE_LEVANTA)
		"se_levanta":
			correrse(-global_position * Vector3(1, 0, 1) * delta * 0.5)
			if _t >= _dura:
				_agrandar_choque(true)
				_pasar("ronda", 0.3)
		"abierto":
			if _t >= _dura:
				_clavable = false
				modelo.en_guardia()
				_pasar("ronda", 0.3)
		"aguarda":  # la tiró, o se bajó sola: la espera arriba, y vuelve al centro
			_acercarse_al_borde(ella)
			if not afuera(arana):
				_pasar("ronda", SUBIO)
		"descanso":
			if lejos > 5.5 + _mas_largo():
				_volver(VUELVE if fase == 1 else VUELVE_2, delta)
			if _t >= _dura:
				_pasar("ronda", azar.randf_range(RONDA.x, RONDA.y))
				lado = 1.0 if azar.randf() < 0.5 else -1.0
		"ronda":
			if se_mueve:
				var al_centro := -global_position * Vector3(1, 0, 1)
				var rumbo := d.normalized().cross(Vector3.UP) * lado * 0.8 + al_centro.limit_length(6.0) / 6.0
				if lejos < 5.6 + _mas_largo():
					rumbo -= d.normalized() * 0.8
				_quiere = rumbo.limit_length() * _camina() * 0.8
			if _t >= _dura and ataca and arana.vida.actual > 0.0 and not _esta_arriba(arana) and not afuera(arana):
				_atacar(_elegir(lejos, absf(rad_to_deg(atan2(to_local(ella).x, to_local(ella).z)))))


func _mirarla(delta: float, ella: Vector3) -> void:
	var d := to_local(ella)
	girar(atan2(d.x, d.z), GIRO, delta)


## Gira hacia ahí: arranca de a poco y afloja antes de llegar.
func girar(falta: float, rapidez: float, delta: float, arranca := ARRANCA_GIRO) -> void:
	var meta := 0.0 if absf(falta) < 0.03 else clampf(falta * 7.0, -rapidez, rapidez)
	_girando = move_toward(_girando, meta, arranca * delta)
	rotate_y(_girando * delta)


func _volver(rapidez: float, delta: float) -> void:
	var al_centro := -global_position * Vector3(1, 0, 1)
	if se_mueve and al_centro.length() > 0.5:
		_quiere = al_centro.normalized() * minf(rapidez, al_centro.length())


## Lleva la velocidad hacia la que quiere. Si le pegan o se cae, se le corta.
func _andar(delta: float) -> void:
	if _ocupado() or not se_mueve:
		_anda = Vector3.ZERO
	_anda = _anda.move_toward(_quiere, ARRANCA * delta)
	if _anda != Vector3.ZERO and not correrse(_anda * delta):
		_anda = _anda.slide(global_position.normalized())


## Sale con ese envión, y lo va perdiendo.
func envion(hacia: Vector3) -> void:
	_anda = hacia


## Se mueve sin salirse de la arcilla. Devuelve si pudo hacer todo el paso.
func correrse(paso: Vector3) -> bool:
	var va := global_position + paso * Vector3(1, 0, 1)
	var plano := Vector2(va.x, va.z)
	var tope := maxf(ArenaKuroyama.RING - BORDE, Vector2(global_position.x, global_position.z).length() if paso.dot(global_position) < 0.0 else 0.0)
	var entra := plano.length() <= tope
	plano = plano.limit_length(tope)
	global_position = Vector3(plano.x, global_position.y, plano.y)
	return entra


# ---- perder terreno

## Lo hacen retroceder. Con ella detrás, lo sigue: el lugar que él pierde lo gana ella.
func retroceder(cuanto: float, arana: Arana, con_ella: bool) -> void:
	var afuera := (global_position - arana.global_position) * Vector3(1, 0, 1)
	afuera = afuera.normalized() if afuera.length() > 0.1 else -global_basis.z
	_desliza = _desliza.limit_length(1.0) + afuera * cuanto
	_con_ella = con_ella and not arana.pegada and not arana.en_aire
	Sonidos.tocar(self, "escorpion_escarba", 4.0, 0.6)


func _deslizar(delta: float, arana: Arana) -> void:
	if _desliza == Vector3.ZERO:
		return
	var falta := _desliza.length()
	var paso := _desliza.limit_length(minf(falta, (3.0 + falta * DESLIZA) * delta))
	_desliza = Vector3.ZERO if falta - paso.length() < 0.01 else _desliza - paso
	global_position += paso
	if _con_ella and arana and not arana.agarrada and not arana.salto.esquivando():
		arana.move_and_collide(paso)
	_marca += paso.length()
	if _marca > 1.3:  # los pies van rayando la arcilla
		_marca = 0.0
		PisoRoto.golpear(get_parent(), global_position + global_basis.z * 0.6, 1.1, false)
	if estado in ["cae", "panza_arriba", "se_levanta"] or vida.actual <= 0.0:
		var plano := Vector2(global_position.x, global_position.z).limit_length(ArenaKuroyama.RING - PIERDE_PIE)
		global_position = Vector3(plano.x, global_position.y, plano.y)
	elif arena().hasta_la_paja(global_position) < PIERDE_PIE:
		_perder_pie()


## Pisó la paja: se tropieza con el borde y cae panza arriba.
func _perder_pie() -> void:
	combate.cortar()
	_desliza = Vector3.ZERO
	_rematada = false
	_seguidos = 0
	_agrandar_choque(false)
	_clavable = false
	modelo.hacer(_con_fase("cae"), 0.08)
	_pasar("cae", CAE)
	Sonidos.tocar(self, "sapo_croa", 2.0, 0.6)
	cayo.emit()


## Acostado ocupa menos alto.
func _agrandar_choque(parado: bool) -> void:
	var en_seis := parado and fase == 2
	for nodo: CollisionShape3D in [$Choque, $Zonas/Cuerpo/Forma]:
		nodo.rotation.x = PI * 0.5 if en_seis else 0.0
		nodo.position.z = 0.0 if nodo == $Choque else 0.8 if en_seis else 0.2
		if en_seis:
			(nodo.shape as CapsuleShape3D).height = LARGO_2
			nodo.position.y = ALTO_2
			continue
		(nodo.shape as CapsuleShape3D).height = 6.4 if parado else 4.9
		nodo.position.y = 3.2 if parado else 2.45


## Queda trastabillando, abierto: le cortaron el ataque o le contestaron bien un rojo.
func _abrirse(cuanto: float) -> void:
	combate.cortar()
	modelo.hacer(_con_fase("tambalea"), 0.1)
	_pasar("abierto", cuanto)


# ---- mirar qué hace ella

## Afuera no está a salvo: primero la sal, y si no sube, el viento que la mete de nuevo. Después, cada vez más seguido.
func _mirar_abajo(delta: float, arana: Arana) -> void:
	if not afuera(arana) or arana.agarrada:
		_fuera = 0.0
		_adentro += delta
		if _adentro > OLVIDA:
			_tiradas = 0
		return
	_adentro = 0.0
	_fuera += delta
	if estado in ["ronda", "descanso"] and (arana.global_position.y < -1.5 or _fuera > 0.8):
		_pasar("aguarda")
	if estado != "aguarda" or not ataca or arana.en_aire and not arana.pegada or _fuera < ESPERA_ABAJO[mini(_tiradas, 2)]:
		return
	_tiradas += 1
	_fuera = 0.0
	if fase == 2:
		_atacar("caza")
		return
	_atacar("sal" if _tiradas % 2 == 1 else "chupa")


## La espera un poco corrido para su lado.
func _acercarse_al_borde(ella: Vector3) -> void:
	var va := (ella * Vector3(1, 0, 1)).normalized() * ESPERA_A - global_position * Vector3(1, 0, 1)
	if se_mueve and va.length() > 0.5:
		_quiere = va.normalized() * minf(_camina(), va.length() * 2.0)


## Está colgada de algo o parada en alto: no la alcanza con las manos.
func _esta_arriba(arana: Arana) -> bool:
	return arana.global_position.y > TREPADA_ALTO and (arana.pegada or not arana.en_aire)


## Está abajo del tronco, o trepándolo de vuelta.
func afuera(arana: Arana) -> bool:
	return not arena().en_el_ring(arana.global_position) and arana.global_position.y < TREPADA_ALTO


## La empujó: si ahora termina afuera del ring, cuenta como sacada.
func la_empujo() -> void:
	_la_empujo = true


func _mirar_que_hace(delta: float, arana: Arana) -> void:
	if arana.vida.actual <= 0.0:
		return
	# afuera del ring
	if _la_empujo and not arana.agarrada:
		if arana.global_position.y < -1.5:
			_la_empujo = false
			if arana.vida.inmortal or arana.vida.actual <= 0.0:
				pass
			else:
				arana.vida.actual = maxf(arana.vida.actual - DANO_AFUERA, minf(arana.vida.actual, 1.0))
			Sonidos.tocar(arana, "herida")
			get_tree().call_group("camara_accion", "sacudir", 0.2)
		elif not arana.en_aire or arana.pegada:
			_la_empujo = false
	_mirar_abajo(delta, arana)
	if fase == 2 and estado == "ataque":
		combate.viento_antes(delta, arana)
	# un hilo tirado a él, de frente
	_ultimo_hilo += delta
	var viene := arana._enganchada and arana._contra == self
	if viene and fase == 2 and modelo.zumba > 0.4:  # el viento de las alas le saca el hilo de encima
		var sale := (arana.global_position - global_position) * Vector3(1, 0, 1)
		arana.agarrar()
		arana.lanzar(sale.normalized() * 7.0 + Vector3.UP * 3.0, self, false)
		arana._aturdida = 0.15
		Sonidos.tocar(self, "rafaga", 10.0, 1.2)
		viene = false
	if viene and not _enganchada and not _ocupado():
		var d := to_local(arana.global_position)
		if absf(rad_to_deg(atan2(d.x, d.z))) < HILO_FRENTE:
			_hilos = _hilos + 1 if _ultimo_hilo < HILO_OLVIDA else 1
			_ultimo_hilo = 0.0
			if _hilos >= HILOS and ataca and not (estado == "ataque" and combate.pegando()):
				_hilos = 0
				_atacar("tiron" if fase == 1 else "revuelo")
	_enganchada = viene
	# trepada
	if not _esta_arriba(arana):
		_trepada = 0.0
		_abajo += delta
		if _abajo > OLVIDA:
			_ondas = 0
		return
	_abajo = 0.0
	_trepada += delta
	if not ataca or _ocupado() or estado not in ["ronda", "descanso", "aguarda"]:
		return
	if _trepada > ESPERA_TREPADA[mini(_ondas, 2)]:
		_trepada = 0.0
		_ondas += 1
		if fase == 2:
			_atacar("caza", CAZA_DESDE[mini(_ondas - 1, 2)])
			return
		_atacar("onda", CARGA_DESDE[mini(_ondas - 1, 2)])


# ---- atacar

func _elegir(lejos: float, angulo: float) -> String:
	if angulo > A_LA_ESPALDA and lejos < ATRAS_CERCA + _mas_largo():
		return "molinete" if fase == 1 else "revuelo"
	var cuando: Dictionary = AtaquesKuroyama.CUANDO if fase == 1 else AtaquesKuroyama.CUANDO_2
	var parte := vida.actual / vida.maxima
	var puede := cuando.keys().filter(func(n: String) -> bool:
		var c: Dictionary = cuando[n]
		return n != _ultimo and lejos >= c.desde and lejos <= c.hasta and parte <= c.vida)
	if puede.is_empty() and fase == 2:
		return "tren1" if lejos > 11.0 else "arado"
	if puede.is_empty():
		return "salida" if lejos > 9.0 else "saludo"
	var suma := 0.0
	for n: String in puede:
		suma += cuando[n].peso
	var toca := azar.randf() * suma
	for n: String in puede:
		toca -= cuando[n].peso
		if toca <= 0.0:
			return n
	return puede[0]


func _atacar(cual: String, desde := 0.0) -> void:
	if AtaquesKuroyama.CUANDO.has(cual) or AtaquesKuroyama.CUANDO_2.has(cual):
		_ultimo = cual
	lado = 1.0 if azar.randf() < 0.5 else -1.0
	_pasar("ataque")
	combate.empezar(cual, desde)


func _termino(arana: Arana) -> void:
	var cual := combate.nombre
	var lejos := ((arana.global_position - global_position) * Vector3(1, 0, 1)).length()
	var sigue := arana.vida.actual > 0.0 and not _esta_arriba(arana) and not afuera(arana)
	var de_largo := combate.paso_de_largo()
	combate.cortar()
	if cual == "salida" and de_largo and sigue and lejos < 13.0:
		_atacar("media_vuelta")
		return
	if cual in ["tren1", "tren2"] and sigue:  # cruza el ring tres veces
		_atacar("tren2" if cual == "tren1" else "tren3")
		return
	if cual == "sal" and sigue and lejos > 7.0:
		_atacar("salida")
		return
	if cual == "onda" and _ondas >= 3 and _ondas % 2 == 1 and _esta_arriba(arana):  # la tercera viene de a dos
		_ondas += 1
		_atacar("onda", CARGA_DESDE[2])
		return
	modelo.en_guardia()
	_seguidos += 1
	if sigue and _seguidos < 2 and vida.actual < vida.maxima * _apura() and azar.randf() < (APURA_AZAR if fase == 1 else APURA_AZAR_2):
		_pasar("ronda", APURA_DESCANSO)
		return
	_seguidos = 0
	_pasar("descanso", DESCANSO if fase == 1 else DESCANSO_2)


## El pie contra el piso: raja la arcilla, y si llega lejos se ve la onda que hay que saltar.
func pisoton(donde: Vector3, llega: float) -> void:
	PisoRoto.golpear(get_parent(), donde, 3.0)
	Sonidos.tocar(self, "sapo_aplasta", 2.0, 0.85)
	get_tree().call_group("camara_accion", "sacudir", 0.3)
	if llega <= 0.0:
		return
	var aro := MeshInstance3D.new()
	var forma := TorusMesh.new()
	forma.inner_radius = 0.90
	forma.outer_radius = 1.0
	forma.rings = 48
	forma.ring_segments = 6
	aro.mesh = forma
	var polvo := StandardMaterial3D.new()
	polvo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	polvo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	polvo.albedo_color = Color(1.0, 0.93, 0.74, 0.9)
	aro.material_override = polvo
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(aro)
	aro.global_position = Vector3(global_position.x, global_position.y + 0.15, global_position.z)
	aro.scale = Vector3(1.5, 4.0, 1.5)
	var crece := aro.create_tween().set_parallel()
	crece.tween_property(aro, "scale", Vector3(llega, 4.0, llega), 0.16).set_ease(Tween.EASE_OUT)
	crece.tween_property(polvo, "albedo_color:a", 0.0, 0.18).set_delay(0.14)
	crece.chain().tween_callback(aro.queue_free)


## Lo que se crea recién en medio de la pelea, para que no trabe la primera vez (estilo/precarga.gd).
func precargar(en: Node3D) -> void:
	VientoChupa.soplar(en, null, 1.0)
	AbanicoClavado.precargar(en, modelo)
	en.add_child(OlaPiso.new())
	for viento: bool in [false, true]:
		TiroKuroyama.tirar(en, Vector3.UP, Vector3(0, 1, 5), Golpe.new(0.0, 1.0, self), viento)
	EntradaKuroyama.precargar(en, modelo)


func pisar() -> void:
	Sonidos.tocar(self, "escorpion_paso", 6.0, 0.5)


# ---- lo que le hacen

func al_ser_desviado(golpe: Golpe) -> void:
	modelo.encajar(0.6)
	if golpe.de_lejos or estado != "ataque" or combate.cual < 0:
		return
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	modelo.encajar(0.7)
	retroceder(AtaquesKuroyama.CON[combate._con].paso, arana, true)


## Agarró el aire con el levante: trastabilla, y pierde terreno.
func al_ser_esquivado() -> bool:
	if estado != "ataque":
		return false
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if fase == 2:  # la palanca pasó de largo: queda con el cuerno clavado y el lomo servido
		_abrirse(SERVIDO)
		modelo.hacer("clavado6", 0.12)
		_clavable = true
		_rematada = false
	else:
		_abrirse(Respuesta.ABRE)
	retroceder(PASO_ROJO, arana, false)
	return true


func _defender(_golpe: Golpe) -> Golpe.Resultado:
	return Golpe.Resultado.IGNORADO if estado in ["saludo", "cambia"] else Golpe.Resultado.RECIBIDO


func _al_golpear(golpe: Golpe) -> void:
	if estado not in ["cae", "panza_arriba", "se_levanta"]:
		modelo.encajar(0.25 * golpe.fuerza)
	var arana := golpe.autor as Arana
	if not arana or vida.actual <= 0.0 or combate.volando() or estado in ["cae", "panza_arriba", "se_levanta"]:
		return
	var cayendole := not golpe.de_lejos and arana.katana.cayendo() and not arana.pegada
	if golpe.corta or cayendole:
		var peleaba := estado == "ataque"
		if peleaba and (golpe.corta or combate.nombre == "onda" or not combate.pegando()):
			_abrirse(Golpe.CORTA_DURA if golpe.corta else 0.7)
		retroceder(PASO_CARGADO * maxf(golpe.empuja, 1.0) if golpe.corta else PASO_CAIDA, arana, false)


# ---- el remate (arana/remate.gd): panza arriba se le puede ir de cualquier lado

func se_remata() -> bool:
	return (estado == "panza_arriba" or estado == "abierto" and _clavable) and not _rematada and vida.actual > 1.0


func lomo() -> Vector3:
	return to_global(LOMO_2 if estado == "abierto" else PANZA)


func ancho_remate() -> float:
	return ANCHO_REMATE + (MAS_LARGO * 1.7 if estado == "abierto" else 0.0)


## Se mide desde donde está ella: nunca la tiene "de frente", y vuelve por donde vino.
func ejes_remate() -> Transform3D:
	if _rematada:
		return _ejes_remate
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	var hacia := (global_position - arana.global_position) * Vector3(1, 0, 1)
	hacia = hacia.normalized() if hacia.length() > 0.1 else global_basis.z
	return Transform3D(Basis(Vector3.UP, atan2(hacia.x, hacia.z)), global_position)


func salida_remate() -> float:
	return PI


func dejarse_rematar() -> void:
	_ejes_remate = ejes_remate()
	_rematada = true
	_t = 0.0
	_dura = RemateArana.TOTAL
	if estado == "abierto":
		modelo.hacer("clavado6", 0.15)


## Por ahora cae acá: el final de los tres empujones viene después.
func _caer() -> void:
	var echado := estado in ["cae", "panza_arriba"]
	combate.cortar()
	_desliza = Vector3.ZERO
	modelo.rapidez = 1.0
	_pasar("vencido")
	if echado:
		modelo.hacer("vencido", 0.2)
		return
	_agrandar_choque(false)
	modelo.hacer(_con_fase("cae"), 0.1)
	create_tween().tween_callback(func() -> void: modelo.hacer("vencido", 0.15)).set_delay(CAE)


# ---- la fase 2

func _con_fase(movimiento: String) -> String:
	return movimiento + ("6" if fase == 2 else "")


func _camina() -> float:
	return CAMINA if fase == 1 else CAMINA_2


func _apura() -> float:
	return APURA if fase == 1 else APURA_2


func _mas_largo() -> float:
	return 0.0 if fase == 1 else MAS_LARGO


func _toca_cambiar(arana: Arana) -> bool:
	return vida.actual <= vida.maxima * CAMBIA_A and not arana.remate.activo() and estado not in ["saludo", "cambia", "cae", "se_levanta"]


## La primera vez que se cae de verdad. Si ya estaba panza arriba, sigue desde ahí.
func _empezar_cambio() -> void:
	var echado := estado == "panza_arriba"
	combate.cortar()
	_desliza = Vector3.ZERO
	_agrandar_choque(false)
	_pasar("cambia")
	get_tree().call_group("ambiente", "tapar", true)
	if echado:
		_t = CAE
	else:
		modelo.hacer("cae", 0.08)
		Sonidos.tocar(self, "sapo_croa", 2.0, 0.6)


## Queda tirado en silencio, se da vuelta solo, se mira la mano y se ríe: por fin alguien que pelea en serio. Ya no hace falta
## un juez: revolea el abanico al borde, saca las alas y se planta en las seis patas. Mientras tanto no le entra nada.
func _cambiar(delta: float, arana: Arana) -> void:
	if _pasa(CAE * 0.7, delta):
		PisoRoto.golpear(get_parent(), global_position, 3.6)
		Sonidos.tocar(self, "sapo_aplasta", 4.0, 0.7)
		get_tree().call_group("camara_accion", "sacudir", 0.4)
	if modelo.animador.current_animation != "cambio" and _t >= CAE:
		modelo.hacer("cambio", 0.1)
	if _pasa(CAE + SE_DA_VUELTA, delta):
		PisoRoto.golpear(get_parent(), global_position, 2.0)
		Sonidos.tocar(self, "sapo_aplasta", -4.0, 0.9)
	for cuando: float in RISAS:
		if _pasa(CAE + cuando, delta):
			Sonidos.tocar(self, "sapo_croa", 3.0, 0.72)
	if _pasa(CAE + REVOLEA, delta):
		modelo.sin_abanico = true
		_abanico = AbanicoClavado.tirar(self)
		Sonidos.tocar(self, "rafaga", 14.0, 1.2)
	if _t > CAE + REVOLEA + 0.3 and _t < CAE + PLANTA:
		correrse(-global_position * Vector3(1, 0, 1) * delta * 0.8)
		_mirarla(delta, arana.global_position)
	if _pasa(CAE + ALAS, delta):
		fase = 2
		modelo.bicho = true
		get_tree().call_group("ambiente", "tapar", false)
		Sonidos.tocar(self, "aletazo", 2.0)
		Sonidos.tocar(self, "sapo_furia", 0.0, 0.8)
		get_tree().call_group("camara_accion", "sacudir", 0.3)
	if _pasa(CAE + PLANTA, delta):
		_agrandar_choque(true)
		pisoton(global_position, SOPLA_LEJOS)
		var d := (arana.global_position - global_position) * Vector3(1, 0, 1)
		if d.length() < SOPLA_LEJOS and not arana.pegada and not arana.agarrada:  # el golpe de aire la corre, no la lastima
			arana.velocity = d.normalized() * 12.0
	if _pasa(CAE + BRAMA, delta):
		Sonidos.tocar(self, "sapo_furia", 3.0, 0.65)
		get_tree().call_group("camara_accion", "sacudir", 0.35)
	if _t >= CAE + modelo.dura("cambio"):
		modelo.en_guardia()
		_ultimo = ""
		_trepada = 0.0
		_pasar("ronda", 0.3)


## En este paso pasó por ese momento.
func _pasa(cuando: float, delta: float) -> bool:
	return _t >= cuando and _t - delta < cuando


## El zumbido sube de tono con las alas.
func _zumbar() -> void:
	var z := modelo.zumba
	if z < 0.06:
		if _zumbido.playing:
			_zumbido.stop()
		return
	_zumbido.volume_db = lerpf(-24.0, -7.0, z)
	_zumbido.pitch_scale = lerpf(0.75, 1.45, z)
	if not _zumbido.playing and not Sonidos.mudo:
		_zumbido.play()


func _desplomarse(delta: float) -> void:
	var plano := Vector2(global_position.x, global_position.z)
	plano = plano.move_toward(plano.limit_length(ArenaKuroyama.RING - BORDE), 60.0 * delta)
	global_position = Vector3(plano.x, maxf(global_position.y - 34.0 * delta, 0.0), plano.y)
	if global_position.y == 0.0:
		pisoton(global_position, 0.0)


## Para las pruebas: ya transformado.
func a_la_fase_2() -> void:
	combate.cortar()
	fase = 2
	modelo.sin_abanico = true
	modelo.bicho = true
	vida.actual = minf(vida.actual, vida.maxima * CAMBIA_A)
	_agrandar_choque(true)
	modelo.en_guardia(0.0)
	_pasar("ronda", 0.6)
