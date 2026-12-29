class_name Mantis
extends CharacterBody3D
## La mantis ninja: asesina callada, con honor. Se presenta desde la neblina (entrada_mantis.gd) y la espera en guardia.
## Después la mide caminando en círculo, se queda quieta, y de golpe ataca. Si le encadenan cortes los para y
## contesta con un arrebato, y a veces espera cubierta. Amaga golpes y cambia el final de sus cadenas. Un buen desvío se lo reconoce
## con la cabeza. No ruge ni se inmuta.
##
## La pelea es por turnos. Ella hace su combo y descansa: es el turno de la araña, y son tres cortes. El cuarto lo para siempre.
## Desviarle golpes la deja al borde (tiembla), pero la postura se la termina de romper solo la llave de cada fase:
##   fase 1   el contragolpe: si le pegaron tres y pararon, tira un solo tajo. Se desvía.
##   fase 2   la clavada: hay que dejar la marca del piso a último momento. Las hoces le quedan enterradas.
## A media vida pasa a la fase 2 (cambio_mantis.gd): se le caen los brazos y le salen las hoces. Ahí cada combo pide dos
## respuestas, y cada tanto cruza las hoces y roba el turno. Con un hilo de vida no cae: el último cruce (cruce_mantis.gd).
## Cada ataque lo lleva combate_mantis.gd. El origen está en el piso y mira a +Z.

const EntradaMantis := preload("res://jefes/mantis/entrada_mantis.gd")
const CambioMantis := preload("res://jefes/mantis/cambio_mantis.gd")

## Terminó de presentarse: ver terrarios/pelea.gd.
signal se_presento

## Cuánto gira por segundo, en radianes; quieta, arranca si la araña se le corre más que DESDE y frena en HASTA.
const GIRO := 5.0
const DESDE := 0.4
const HASTA := 0.06
## Después de presentarse la espera quieta, en guardia: este tiempo, o hasta que se le acerque a esa distancia.
const ESPERA := 4.0
const ESPERA_CERCA := 8.0
## Al empezar de nuevo ya se la vio: solo inclina la cabeza.
const SALUDO := 0.9
## Medirla: a qué distancia da la vuelta, a qué velocidad y cuánto tiempo, entre dos valores.
const RONDA := 6.8
const RONDA_VELOCIDAD := 2.0
const RONDA_DURA := Vector2(1.3, 2.4)
## Hasta esta distancia ataca en cuanto termina la vuelta. Si la araña se fue más lejos le da este rato más, y se le tira
## igual: en la fase 1, cruzando la arena con el desenvaine.
const RONDA_LEJOS := RONDA * 1.6
const LEJOS_ESPERA := 1.2
## Quieta y agazapada antes de lanzarse: es el aviso.
const ACECHO := 0.55
## Lanzarse: a qué distancia de ella frena, cuánto se corre al costado (en radianes) y con qué rapidez va.
const AL_LADO := 3.3
const COSTADO := 0.75
const LANZADA := 30.0
## Cuánto se queda ahí mirándola, y con qué rapidez vuelve atrás.
const ENCIMA := 0.9
const VUELVE := 15.0
## En la fase 2 espera menos y camina más rápido.
const FASE2_APURO := 1.6
## Lo más cerca de las paredes que llega.
const BORDE := 4.0
## La fase 2: desde qué parte de la vida. El cambio está en cambio_mantis.gd.
const FASE2_DESDE := 0.5

## Qué tan rápido pelea: ataques, movimientos y descansos. Los tiempos de abajo y los de ataques_mantis.gd son a rapidez 1.
## DrSaper la pidió "casi el doble, 0.75 más". No apura lo que la araña necesita: verla presentarse, el rato que está
## descubierta sin postura y el que se cubre.
const RAPIDEZ := 1.75

## Las capas de su cuerpo y de donde se le pega.
const CAPA := 8
const CAPA_ZONAS := 4
## Los ataques de cada fase. peso: qué tan seguido. desde y hasta: a qué distancia de la araña lo arranca; si está más
## lejos, primero se lanza al lado. Nunca repite el último.
const ATAQUES := [
	{
		"combo": {"peso": 4.0, "desde": 0.0, "hasta": 4.6},
		"tijera": {"peso": 3.0, "desde": 0.0, "hasta": 4.6},
		"rafaga": {"peso": 3.0, "desde": 3.0, "hasta": 8.0},
		"desenvaine": {"peso": 3.0, "desde": 4.0, "hasta": 16.0}},
	{
		"combo_largo": {"peso": 4.0, "desde": 0.0, "hasta": 6.6},
		"gancho": {"peso": 3.0, "desde": 0.0, "hasta": 6.6},
		"medialunas": {"peso": 3.0, "desde": 4.5, "hasta": 14.0},
		"clavada": {"peso": 2.5, "desde": 0.0, "hasta": 14.0},
		"empujon": {"peso": 6.0, "desde": 0.0, "hasta": PEGADA},
		"salto": {"peso": 4.0, "desde": 0.0, "hasta": PEGADA}},
]
## A menos de esto la tiene pegada: en la fase 2 la empuja o salta para atrás (si tiene lugar para SALTA).
const PEGADA := 3.2
const SALTA := 4.0
## Cuánto queda quieta después de atacar, por fase: es el turno de la araña. En la fase 2 es más
## agresiva (pedido de DrSaper): descansa menos, ataca tres veces antes de alejarse y arranca atacando.
const DESCANSO := [1.5, 1.3]
const SEGUIDOS := [1, 3]
## El turno de la araña son estos cortes, si entre uno y otro pasa menos que CADENA_RATO. Mientras los da la deja terminar: no
## ataca si el último fue hace menos de ESPERA_CORTE. Los que siguen los para siempre y contesta con un arrebato; si justo
## está pegando, le rebotan y ella sigue con lo suyo. La cuenta vuelve a cero cuando la araña deja de cortar un rato. No para
## el cargado, ni por atrás, ni sin postura.
const TURNO := 3
const CADENA_RATO := 1.3
const ESPERA_CORTE := 0.55
## La llave de la fase 1: si después del tercero la araña para este rato, tira el contragolpe. Hasta qué distancia.
const RESPONDE := 0.5
## Desviarlo sin que esté al borde la abre este rato: alcanza para tres cortes.
const ABRE_CONTRA := 1.1
const RESPONDE_CERCA := 7.0
const RESPONDE_EN := ["descanso", "ronda", "acecho", "encima", "vuelve"]
## La fase 2: cada cuántos ataques le roba el turno, entre estos dos, y cuánto más seguido hace la clavada si está al borde.
const ROBA := Vector2i(3, 4)
const LLAVE_PESA := 2.5
## Con las hoces enterradas forcejea clavada en este momento de la animación, y las arranca cuando le falta esto para reponerse.
const ENTERRADA := 1.5
const ARRANCA := 1.3
const ARRANCA_EN := 2.2
## Al borde de perder la postura, cuánto tiembla.
const TIEMBLA := 0.7
## En la fase 1, después de un descanso y con la araña cerca, a veces cruza las hojas y espera el corte: como mucho cada tantos segundos.
const CUBRE_AZAR := 0.35
const CUBRE_CADA := 4.0
const CUBRE_CERCA := 5.0
## Mientras las tiene cruzadas desvía lo que venga de frente (en grados, para cada lado). El ataque cargado la rompe.
const CUBRE_DESDE := 0.12
const CUBRE_FRENTE := 80.0
const CUBRE_AGUANTA := 2.0
## El ataque en caída no le entra nunca (pedido de DrSaper): se corre de un dash al costado, y si puede contesta. A qué
## distancia lo ve venir, cuánto antes de que llegue se corre (o a qué altura, si viene de un salto bajo), cuán lejos y
## qué tan rápido.
const ESQUIVA_CERCA := 6.0
const ESQUIVA_ANTES := 0.22
const ESQUIVA_ALTO := 2.0
const ESQUIVA_LEJOS := 6.0
const ESQUIVA := 28.0
## Cuánto queda descubierta cuando pierde la postura.
const POSTURA_ROTA := 3.0
## Dónde le entra la katana del remate (con el tamaño de la fase 1), y cuánto más lejos le llega la araña.
const LOMO := Vector3(0.0, 1.3, -0.35)
const ANCHO_REMATE := 1.0
## Más arriba que esto no la alcanza, y espera a que baje.
const ALTURA := 2.6

## Si es falso, se queda en su lugar y no ataca.
@export var se_mueve := true
## Si es falso, hace todo menos pegar.
@export var ataca := true

var fase := 1
var estado := "ronda"
var azar := RandomNumberGenerator.new()
var _t := 0.0
var _dura := 1.5
var _lado := 1.0           # para qué lado da la vuelta
var _meta := Vector3.ZERO
var _girando := false
var _entrada: EntradaMantis
var _cambio: CambioMantis
var _sigue := ""            # el ataque que hace cuando llega al lado
var _ultimo := ""
var _van := 0               # cuántos lleva sin alejarse
var _cadena := 0            # cuántos cortes seguidos le van
var _ultimo_corte := -INF
var _queda_rota := 0.0      # si esquivó estando sin postura, cuánto le faltaba
var _rematada := false          # ya le clavaron la katana en este descuido
var _clavandola := false        # se la están clavando
var _enterrada := false         # las hoces le quedaron en el piso, y si ya las arrancó
var _arranco := false
var _con_llave := false         # lo que le acaban de contestar es la llave
var _turnos := 0                # cuántos ataques lleva sin robar el turno, y en cuál lo roba
var _roba_en := ROBA.x
var _cruce: CruceMantis
var _vencida := false           # le desviaron el último tajo
var _reloj := 0.0
var _cubrio := -INF
var combate: CombateMantis
var zonas: Array[ZonaGolpeable] = []

## Jugando muere a su manera (muerte_mantis.gd); lo prende pelea.gd. En una prueba solo baja la cabeza.
var con_despedida := false
var adios: MuerteMantis

@onready var vida: Vida = $Vida
@onready var modelo: ModeloMantis = $Modelo
@onready var postura := Postura.new(vida)


func _ready() -> void:
	vida.defensa = _defender
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(_caer)
	vida.suena = "golpe_caparazon"
	zonas.assign($Zonas.get_children())
	combate = CombateMantis.new(self)
	add_child(combate)


## La pelea arranca con la presentación.
func entrar(otra_vez: bool) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	if otra_vez or not arana:
		_pasar("saludo", SALUDO)
		modelo.reverencia(0.45, SALUDO * 0.85)
		return
	_pasar("entrada", 0.0)
	_entrada = EntradaMantis.new()
	add_child(_entrada)
	_entrada.empezar(self, arana)


func _physics_process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	velocity = Vector3.ZERO
	if adios:
		modelo.con_la_fisica = false
		combate.quieta()
		adios.pasar(delta)
		return
	if vida.actual <= 0.0 or not arana:
		combate.quieta()
		return
	modelo.con_la_fisica = estado == "ataque"
	_reloj += delta
	postura.actualizar(delta)
	modelo.mirar_a = arana.global_position
	if fase == 1 and estado != "entrada" and vida.actual <= vida.maxima * FASE2_DESDE:
		_transformarse()
	elif fase == 2 and estado != "cambio" and vida.actual <= 1.0 and not _cruce and not _vencio() and not (estado == "rota" and _clavandola):
		_no_cae()
	if estado != "cambio":
		modelo.temblor = TIEMBLA if al_borde() and estado != "rota" and not _cruce else 0.0
	if estado == "cambio":
		vida.veneno = 0.0  # tampoco le baja el que ya tenía
		if not _cambio.pasar(delta, arana):
			_cambio.terminar()
			_cambio = null
			_sigue = _elegir()
			_pasar("acecho", ACECHO)
			modelo.agazapada = 1.0
	else:
		var rapidez := _rapidez()
		modelo.rapidez = rapidez
		_t += delta * rapidez
		if _le_cae(arana):
			_esquivar(arana)
		if estado == "ataque":
			_atacar(delta * rapidez, arana)
		else:
			_comportarse(delta * rapidez, arana.global_position)
		velocity *= rapidez
	if estado != "ataque":
		combate.quieta()
	modelo.velocidad = velocity


func _rapidez() -> float:
	if estado in ["entrada", "saludo", "espera", "rota", "despide", "aguanta"] or estado == "ataque" and combate.nombre.begins_with("guardia"):
		return 1.0
	return RAPIDEZ * (combate.freno() if estado == "ataque" else 1.0)


func _comportarse(delta: float, ella: Vector3) -> void:
	var de_ella := (global_position - ella) * Vector3(1, 0, 1)
	var lejos := de_ella.length()
	var afuera := de_ella / lejos if lejos > 0.01 else Vector3.BACK
	if estado not in ["saludo", "rota"]:
		_mirarla(delta, ella)
	if estado == "rota":
		if _enterrada:
			_forcejear()
		if _t >= _dura:
			modelo.vencido = 0.0
			_enterrada = false
			_alejarse(ella, afuera)
		return
	if not se_mueve and estado not in ["saludo", "entrada"]:
		return
	if _le_toca_responder(lejos):
		_empezar_ataque("contragolpe")
		return
	match estado:
		"aguanta":
			if _t >= _dura:
				create_tween().tween_property(modelo, "vencido", 0.0, 0.3)
				_al_cruce(ella, afuera)
		"retira":
			if _ir_a(_meta, VUELVE, delta) or _t >= _dura:
				modelo.inclinada = 0.0
				_empezar_ataque("cruce")
				combate.espera = _cruce.espera()
		"esquiva":
			if _ir_a(_meta, ESQUIVA, delta) or _t >= _dura:
				modelo.inclinada = 0.0
				if _cruce and not _vencio():
					_al_cruce(ella, afuera)
				elif _queda_rota > 0.0:
					_pasar("rota", _queda_rota)
				elif ataca and ella.y - global_position.y < ALTURA and not _vencio():
					_empezar_ataque(_elegir(lejos))
				else:
					_rondar()
		"entrada":
			if not _entrada.pasar(delta, ella):
				_entrada.terminar()
				_entrada = null
				se_presento.emit()
				_pasar("espera", ESPERA)
		"espera":
			if _t >= _dura or lejos < ESPERA_CERCA:
				_rondar()
		"saludo":
			if _t >= _dura:
				se_presento.emit()
				_rondar()
		"ronda":  # da la vuelta de costado, y corrige la distancia de a poco
			var paso := RONDA_VELOCIDAD * (FASE2_APURO if fase == 2 else 1.0)
			var antes := global_position
			_andar((afuera.cross(Vector3.UP) * _lado + afuera * clampf(RONDA - lejos, -1.0, 1.0)).limit_length() * paso, delta)
			if antes.distance_to(global_position) < paso * delta * 0.4:
				_lado = -_lado  # llegó a una pared
			if _t >= _dura + (0.0 if lejos < RONDA_LEJOS else LEJOS_ESPERA) and ella.y - global_position.y < ALTURA and not _vencio():
				_sigue = "desenvaine" if fase == 1 and ataca and lejos >= RONDA_LEJOS and _ultimo != "desenvaine" else _elegir()
				_pasar("acecho", ACECHO)
				modelo.agazapada = 1.0
			elif _vencio() and _t >= _dura:  # con honor: la despide con una reverencia
				modelo.reverencia(0.8, 2.6)
				_pasar("despide", INF)
		"acecho":
			if _t >= _dura and _sigue and _a_tiro(_sigue, lejos):
				modelo.agazapada = 0.0
				_empezar_ataque(_elegir(lejos) if fase == 2 and lejos < PEGADA else _sigue)
			elif _t >= _dura:
				_meta = _al_lado(ella, afuera)
				_pasar("lanzada", 0.6)
				modelo.agazapada = 0.4
				modelo.inclinada = 1.0
				Sonidos.tocar(self, "dash", 2.0, 0.75)
		"lanzada":
			if _ir_a(_meta, LANZADA, delta) or _t >= _dura:
				_pasar("encima", ENCIMA)
				modelo.agazapada = 0.0
				modelo.inclinada = 0.0
				if _sigue:
					_empezar_ataque(_sigue if _a_tiro(_sigue, lejos) else _elegir(lejos))
		"encima":
			if _t >= _dura:
				_alejarse(ella, afuera)
		"descanso":
			if _t >= _dura and not _en_su_turno():
				if ataca and fase == 1 and lejos < CUBRE_CERCA and _reloj - _cubrio > CUBRE_CADA and not _vencio() and azar.randf() < CUBRE_AZAR:
					_cubrio = _reloj
					_empezar_ataque("guardia")
				elif _van < SEGUIDOS[fase - 1] and lejos < RONDA_LEJOS and ella.y - global_position.y < ALTURA and not _vencio():
					_empezar_ataque(_elegir(lejos))
				else:
					_alejarse(ella, afuera)
		"vuelve":
			if _ir_a(_meta, VUELVE, delta) or _t >= _dura:
				modelo.inclinada = 0.0
				_rondar()


func _alejarse(ella: Vector3, afuera: Vector3) -> void:
	_van = 0
	_meta = _adentro(ella + afuera * RONDA)
	_pasar("vuelve", 0.8)
	modelo.inclinada = -0.6
	Sonidos.tocar(self, "dash", -4.0, 0.9)


# ---- atacar

func _vencio() -> bool:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	return arana and arana.vida.actual <= 0.0


## Con la distancia elige solo entre los que llegan desde ahí; sin ella, entre todos. Si no hay ninguno, el primero.
func _elegir(lejos := -1.0) -> String:
	if not ataca:
		return ""
	var lista: Dictionary = ATAQUES[fase - 1]
	var puede := lista.keys().filter(func(n: String) -> bool: return n != _ultimo and (_a_tiro(n, lejos) if lejos >= 0.0 else lista[n].hasta > PEGADA))
	var peso := func(n: String) -> float: return lista[n].peso * (LLAVE_PESA if n == "clavada" and al_borde() else 1.0)
	var suma := 0.0
	for n: String in puede:
		suma += peso.call(n)
	var toca := azar.randf() * suma
	for n: String in puede:
		toca -= peso.call(n)
		if toca <= 0.0:
			return n
	return lista.keys()[0]


func _a_tiro(nombre: String, lejos: float) -> bool:
	var a: Dictionary = ATAQUES[fase - 1][nombre]
	return lejos >= a.desde and lejos <= a.hasta and (nombre != "salto" or _tiene_lugar_atras())


func _tiene_lugar_atras() -> bool:
	return _adentro(global_position - global_basis.z * SALTA).distance_to(global_position) > SALTA * 0.8


func _empezar_ataque(nombre: String) -> void:
	if not nombre:
		_alejarse(global_position, -global_basis.z)
		return
	if ATAQUES[fase - 1].has(nombre):
		_ultimo = nombre
		_van += 1
	_sigue = ""
	modelo.agazapada = 0.0
	modelo.inclinada = 0.0
	_pasar("ataque", 0.0)
	combate.empezar(nombre)


func _atacar(delta: float, arana: Arana) -> void:
	if combate.pasar(delta, arana) or estado != "ataque":  # o le rompieron la postura recién
		return
	if combate.remate_desviado:
		modelo.reverencia(0.35, 0.8)  # buen desvío
	var ella := arana.global_position
	var de_ella := (global_position - ella) * Vector3(1, 0, 1)
	if combate.nombre == "cruce" and not _vencio():
		_al_cruce(ella, de_ella.normalized())
		return
	if combate.nombre == "contragolpe":
		_cadena = 0
	if combate.nombre == "guardia_2" and ataca and not _vencio() and de_ella.length() < RONDA_LEJOS:
		_empezar_ataque(_elegir(de_ella.length()))
		return
	if fase == 2 and ATAQUES[1].has(combate.nombre):
		_turnos += 1
		if _turnos >= _roba_en and ataca and not _vencio() and de_ella.length() < RONDA_LEJOS:
			_robar_turno()
			return
	_pasar("descanso", 0.15 if combate.nombre.begins_with("guardia") else DESCANSO[fase - 1])


# ---- los turnos

## La araña le está dando sus cortes: no la interrumpe hasta que termine.
func _en_su_turno() -> bool:
	return _cadena > 0 and _cadena <= TURNO and _reloj - _ultimo_corte < ESPERA_CORTE


## Le dieron los tres y pararon: ahora contesta ella.
func _le_toca_responder(lejos: float) -> bool:
	if fase != 1 or not ataca or _cadena != TURNO or estado not in RESPONDE_EN or lejos > RESPONDE_CERCA or _vencio():
		return false
	var hace := _reloj - _ultimo_corte
	return hace > RESPONDE and hace < CADENA_RATO


## Cruza las hoces y se queda con el turno. Pegarle ahí es darle contra las hoces.
func _robar_turno() -> void:
	_turnos = 0
	_roba_en = azar.randi_range(ROBA.x, ROBA.y)
	Sonidos.tocar(self, "guardia", 6.0, 0.7)
	_empezar_ataque("guardia_2")
	combate.chocar_hojas()


## Le desviaron un golpe: lo sigue, y a lo sumo la deja al borde. Menos el contragolpe, que es la llave, y el del último
## cruce, que termina la pelea.
func al_ser_desviado(golpe: Golpe) -> void:
	if golpe.de_lejos or estado != "ataque":
		return
	var cuanto := combate.anotar_desvio()
	if cuanto <= 0.0:
		return
	if combate.nombre == "cruce":
		vencer.call_deferred()
	elif combate.nombre == "contragolpe":
		_con_llave = true
		al_ser_esquivado()
	else:
		_gastar_sin_romper(cuanto)


## Contestó como pedía un golpe rojo que no es la llave (saltó la medialuna baja, un dash al costado del gancho): vale lo
## mismo que un desvío, y la cadena sigue.
func contestada(arana: Arana) -> void:
	_gastar_sin_romper(AtaquesMantis.POSTURA_FUERTE)
	arana.estamina.sumar(EstaminaArana.DESVIO)
	arana.esquivo_rojo.emit(self)
	Impacto.esquive(arana.get_parent(), arana.global_position + Vector3.UP * 1.2)


## Lo que no es la llave la deja al borde, y ahí se queda.
func _gastar_sin_romper(cuanto: float) -> void:
	if estado == "rota" or _cruce:
		return
	var antes := al_borde()
	postura.gastar(minf(cuanto, maxf(vida.postura() - 1.0 - postura.gastada, 0.0)))
	if al_borde() and not antes:
		Sonidos.tocar(self, "madera_cruje", 8.0, 1.3)


## La próxima llave bien contestada le rompe la postura.
func al_borde() -> bool:
	return postura.gastada >= vida.postura() - 1.001


func _romper(entera := true) -> void:
	combate.cortar()
	_enterrada = false
	_clavandola = false
	if entera:
		postura.reponer()
	collision_layer = CAPA
	_cadena = 0
	_rematada = false
	_pasar("rota", POSTURA_ROTA)
	modelo.encajar(1.5)
	create_tween().tween_property(modelo, "vencido", 0.85 if entera else 0.5, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sonidos.tocar(self, "golpe_caparazon", 4.0, 0.7)


## Le desviaron el contragolpe, le saltaron la tijera o se le fueron de la clavada a último momento: queda abierta un rato.
## Con la llave, si estaba al borde, pierde la postura entera y se le puede clavar la katana.
func al_ser_esquivado() -> bool:
	var llave := _con_llave or fase == 2  # lo que se esquiva así en la fase 2 es la clavada
	_con_llave = false
	if _cruce or estado in ["entrada", "saludo", "cambio", "esquiva", "rota", "despide"]:
		return false
	var rota := llave and al_borde()
	var contra := estado == "ataque" and combate.nombre == "contragolpe"
	if not rota:
		_gastar_sin_romper(AtaquesMantis.POSTURA_FUERTE if contra else 1.0)
	var clavadas := estado == "ataque" and combate.nombre == "clavada"
	_romper(rota)
	if clavadas:
		_enterrada = true
		modelo.vencido = 0.0
		_arranco = false
		modelo.atacar("clavada", 0.1, ENTERRADA)
	if not rota:
		_rematada = true
		_dura = ABRE_CONTRA if contra else Respuesta.ABRE
	return true


## Tira de las hoces y no salen; al final las arranca.
func _forcejear() -> void:
	modelo.vencido = 0.0
	if _dura - _t > ARRANCA:
		var tironea := maxf(sin(_t * 9.0), 0.0)
		modelo.ajustar(ENTERRADA + 0.12 * tironea)
		modelo.temblor = tironea
	elif not _arranco:
		_arranco = true
		modelo.temblor = 0.0
		modelo.ajustar(ARRANCA_EN)
		Sonidos.tocar(self, "corte_fuerte", 2.0, 0.7)


# ---- el último cruce

## Con un hilo de vida no cae: aguanta de pie, y se va a guardar las hoces.
func _no_cae() -> void:
	combate.cortar()
	collision_layer = CAPA
	vida.veneno = 0.0
	postura.reponer()
	_sigue = ""
	_enterrada = false
	_cadena = 0
	modelo.agazapada = 0.0
	modelo.inclinada = 0.0
	modelo.encajar(1.5)
	create_tween().tween_property(modelo, "vencido", 0.95, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sonidos.tocar(self, "golpe_caparazon", 4.0, 0.6)
	_cruce = CruceMantis.new()
	add_child(_cruce)
	_cruce.empezar(self)
	_pasar("aguanta", CruceMantis.AGUANTA)


## Se va a su distancia, para el lado que tenga lugar.
func _al_cruce(ella: Vector3, afuera: Vector3) -> void:
	var mejor := -1.0
	for giro: float in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:
		var lugar := _adentro(ella + afuera.rotated(Vector3.UP, giro) * CruceMantis.LEJOS)
		var lejos := Vector2(lugar.x - ella.x, lugar.z - ella.z).length()
		if lejos > mejor + 0.5:
			mejor = lejos
			_meta = lugar
	_pasar("retira", 1.6)
	modelo.inclinada = -0.6
	Sonidos.tocar(self, "dash", -4.0, 0.9)


## Le desviaron el último tajo: ahora sí cae.
func vencer() -> void:
	if vida.actual <= 0.0:
		return
	_vencida = true
	get_tree().call_group("camara_accion", "sacudir", 0.3)
	vida.recibir(Golpe.new(vida.maxima * 2.0, 2.0, get_tree().get_first_node_in_group("aranas")))


## Lo que pide el remate de la araña (arana/remate.gd). Le entra en la espalda, donde nace el abdomen.
func se_remata() -> bool:
	return estado == "rota" and not _rematada and vida.actual > 1.0


func lomo() -> Vector3:
	return to_global(LOMO * modelo.scale.x)


func ancho_remate() -> float:
	return ANCHO_REMATE


func salida_remate() -> float:
	return PI  # para atrás


func dejarse_rematar() -> void:
	_rematada = true
	_clavandola = true
	_arranco = false
	_t = 0.0
	_dura = RemateArana.TOTAL


# ---- esquivar el ataque en caída

func _le_cae(arana: Arana) -> bool:
	if not se_mueve or estado in ["entrada", "saludo", "esquiva"] or arana.agarrada or not arana.katana.cayendo():
		return false
	var d := arana.global_position - global_position
	if Vector2(d.x, d.z).length() > ESQUIVA_CERCA:
		return false
	var alto := d.y - modelo.scale.x * ESQUIVA_ALTO
	return alto < 0.0 or alto < -arana.velocity.y * ESQUIVA_ANTES


## Al costado de por donde viene, para el lado que tenga más lugar.
func _esquivar(arana: Arana) -> void:
	_queda_rota = _dura - _t if estado == "rota" else 0.0
	_enterrada = false
	if estado == "ataque":
		combate.cortar()
	collision_layer = CAPA
	_sigue = ""
	var viene := (global_position - arana.global_position) * Vector3(1, 0, 1)
	var va := arana.velocity * Vector3(1, 0, 1)
	viene = va if va.length() > 2.0 else viene
	viene = viene.normalized() if viene.length() > 0.1 else global_basis.z
	var mejor := -1.0
	for giro: float in [PI * 0.4 * _lado, -PI * 0.4 * _lado, PI * 0.75, -PI * 0.75]:
		var lugar := _adentro(global_position + viene.rotated(Vector3.UP, giro) * ESQUIVA_LEJOS)
		var libre := minf(lugar.distance_to(global_position), ESQUIVA_LEJOS - 0.5)
		if libre > mejor:
			mejor = libre
			_meta = lugar
	_lado = -_lado
	_pasar("esquiva", 0.7)
	modelo.agazapada = 0.0
	modelo.inclinada = 0.5
	Sonidos.tocar(self, "dash", 3.0, 1.1)


# ---- cubrirse

## Le tiran otro corte: si ya le dieron los tres del turno, lo para.
func _para(golpe: Golpe) -> bool:
	if estado == "rota":  # abierta le entran todos, y no cuentan
		_cadena = 0
		return false
	_cadena = _cadena + 1 if _reloj - _ultimo_corte < CADENA_RATO else 1
	_ultimo_corte = _reloj
	if _cadena == TURNO and ataca and not _ocupada():  # el tercero la harta: las hoces se le encienden, el que sigue lo para
		combate.encender_hojas()
	return ataca and golpe.fuerza < CUBRE_AGUANTA and _cadena > TURNO


## Está en medio de un golpe o del arrebato: no lo suelta para contestar.
func _ocupada() -> bool:
	return estado == "ataque" and (combate.pegando() or combate.nombre.begins_with("arrebato") or combate.nombre.begins_with("contesta"))


func _cubierta() -> bool:
	return estado == "ataque" and combate.nombre.begins_with("guardia") and combate.t > CUBRE_DESDE


## Desvía un corte: a la araña se le corta el combo, y le contesta enseguida.
func _contestar(golpe: Golpe, con: String) -> void:
	_empezar_ataque.call_deferred(con if fase == 1 else con + "_2")
	_rebotar(golpe)


func _rebotar(golpe: Golpe) -> void:
	golpe.suena_desviado = "desvio"
	var katana := (golpe.autor as Arana).katana
	katana.cancelar.call_deferred()
	katana.rebotar.call_deferred()


func _caer() -> void:
	modelo.temblor = 0.0
	if _cruce:
		_cruce.terminar()
	combate.cortar()
	modelo.vencido = 0.0
	modelo.rapidez = 1.0
	collision_layer = CAPA
	if con_despedida and get_tree().get_first_node_in_group("aranas"):
		adios = MuerteMantis.new()
		add_child(adios)
		adios.empezar(self)
		return
	modelo.caer()


func _pasar(cual: String, dura: float) -> void:
	estado = cual
	_t = 0.0
	_dura = dura / (FASE2_APURO if fase == 2 and cual in ["ronda", "encima"] else 1.0)


func _rondar() -> void:
	_lado = 1.0 if azar.randf() < 0.5 else -1.0
	_pasar("ronda", azar.randf_range(RONDA_DURA.x, RONDA_DURA.y))


func _mirarla(delta: float, ella: Vector3) -> void:
	var d := to_local(ella)
	var falta := atan2(d.x, d.z)
	if absf(falta) > DESDE or velocity != Vector3.ZERO or estado == "ronda" and se_mueve:
		_girando = true
	elif absf(falta) < HASTA:
		_girando = false
	if _girando:
		rotate_y(clampf(falta, -GIRO * delta, GIRO * delta))


func _andar(rumbo: Vector3, delta: float) -> void:
	var antes := global_position
	global_position = _adentro(antes + rumbo * delta)
	velocity = (global_position - antes) / delta


## Devuelve si ya llegó. Frena al final para no clavarse de golpe.
func _ir_a(meta: Vector3, rapidez: float, delta: float) -> bool:
	var falta := (meta - global_position) * Vector3(1, 0, 1)
	var lejos := falta.length()
	if lejos < 0.05:
		return true
	_andar(falta / lejos * minf(minf(rapidez, 3.0 + lejos * 14.0), lejos / delta), delta)
	return false


## Dónde aparece: al costado de ella, del lado que sea. Contra una pared quedaría encima, y ahí va derecho.
func _al_lado(ella: Vector3, afuera: Vector3) -> Vector3:
	for giro: float in [COSTADO * _lado, -COSTADO * _lado]:
		var lugar := _adentro(ella + afuera.rotated(Vector3.UP, giro) * AL_LADO)
		if Vector2(lugar.x - ella.x, lugar.z - ella.z).length() > AL_LADO * 0.95:
			return lugar
	return _adentro(ella + afuera * AL_LADO)


func _adentro(lugar: Vector3) -> Vector3:
	var zona := Terrario.INTERIOR.grow(-BORDE)
	return Vector3(clampf(lugar.x, zona.position.x, zona.end.x), global_position.y, clampf(lugar.z, zona.position.z, zona.end.z))


## Mientras se presenta o cambia de fase no le entra nada. De la fase 1 no se la mata: siempre llega a la 2. Y de la 2
## tampoco: queda en un hilo de vida, y falta el último cruce.
func _defender(golpe: Golpe) -> Golpe.Resultado:
	if _vencida:
		return Golpe.Resultado.RECIBIDO
	if estado in ["entrada", "cambio"]:
		return Golpe.Resultado.IGNORADO
	if _cruce:
		return _defender_en_cruce(golpe)
	if golpe.autor is Arana and not golpe.de_lejos:
		if se_mueve and (golpe.autor as Arana).katana.cayendo():  # nunca le entra
			if estado not in ["esquiva", "saludo"]:
				_esquivar.call_deferred(golpe.autor)
			return Golpe.Resultado.IGNORADO
		var para := _para(golpe)
		var d := to_local((golpe.autor as Node3D).global_position)
		if absf(atan2(d.x, d.z)) < deg_to_rad(CUBRE_FRENTE):
			if _cubierta():
				if golpe.fuerza < CUBRE_AGUANTA:
					_contestar(golpe, "contesta")
					return Golpe.Resultado.DESVIADO
				_romper()
			elif para:
				if _ocupada():
					_rebotar(golpe)
				else:
					_contestar(golpe, "arrebato")
				return Golpe.Resultado.DESVIADO
	golpe.dano = minf(golpe.dano, vida.actual - 1.0)
	return Golpe.Resultado.RECIBIDO


## En el último cruce no hay otra manera: los cortes rebotan, y lo demás no le hace nada.
func _defender_en_cruce(golpe: Golpe) -> Golpe.Resultado:
	var arana := golpe.autor as Arana
	if not arana or golpe.de_lejos:
		return Golpe.Resultado.IGNORADO
	if se_mueve and arana.katana.cayendo():
		if estado != "esquiva":
			_esquivar.call_deferred(arana)
		return Golpe.Resultado.IGNORADO
	if golpe.fuerza >= CUBRE_AGUANTA:
		return Golpe.Resultado.IGNORADO
	_rebotar(golpe)
	return Golpe.Resultado.DESVIADO


func _al_golpear(golpe: Golpe) -> void:
	modelo.encajar(golpe.fuerza)
	if golpe.postura > 0.0:
		_gastar_sin_romper(golpe.postura)
	if golpe.corta:
		_cortar_ataque()


## El Vendaval la puede correr: con las patas en el piso, y no en medio de un ataque o una esquivada.
func se_corre() -> bool:
	return estado in ["ronda", "acecho", "lanzada", "encima", "descanso", "vuelve", "rota"] and vida.actual > 0.0


## Le entró un cargado especial en medio de un ataque, o ya lanzada a hacerlo: lo suelta y queda abierta un momento.
func _cortar_ataque() -> void:
	if estado not in ["ataque", "acecho", "lanzada"] or _cruce or vida.actual <= 0.0:
		return
	_sigue = ""
	modelo.agazapada = 0.0
	modelo.inclinada = 0.0
	_romper(false)
	_rematada = true
	_dura = Golpe.CORTA_DURA
	get_tree().call_group("camara_accion", "sacudir", 0.25)


func _transformarse() -> void:
	if estado == "saludo":
		se_presento.emit()
	combate.cortar()
	collision_layer = CAPA
	postura.reponer()
	_cadena = 0
	_ultimo = ""
	_van = 0
	fase = 2
	modelo.rapidez = 1.0
	modelo.vencido = 0.0
	modelo.inclinada = 0.0
	_pasar("cambio", 0.0)
	_cambio = CambioMantis.new()
	add_child(_cambio)
	_cambio.empezar(self)


## El cuerpo crece: los choques y las zonas, igual.
func agrandar_choques() -> void:
	var formas := {}
	for nodo: CollisionShape3D in find_children("*", "CollisionShape3D", true, false):
		formas[nodo.shape] = true
		nodo.position *= ModeloMantis.TAMANO_FASE2
	for forma: CapsuleShape3D in formas:  # propias de esta escena: ver resource_local_to_scene
		forma.height *= ModeloMantis.TAMANO_FASE2
		forma.radius *= ModeloMantis.TAMANO_FASE2
	$Pecho.position *= ModeloMantis.TAMANO_FASE2


## Lo que se crea recién en medio de la pelea, para prepararlo de entrada (estilo/precarga.gd). Solo se dibuja.
func precargar(en: Node3D) -> void:
	for baja: bool in [false, true]:
		EfectoHoz.medialuna(en, Vector3.ZERO, Vector3.BACK, baja)
	EfectoHoz.del_piso(en, Vector3.ZERO)._brotar()
