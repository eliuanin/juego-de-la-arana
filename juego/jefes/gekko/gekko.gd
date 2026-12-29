class_name Gekko
extends CharacterBody3D
## Yamori, el Último Centinela: un gekko que sigue de guardia porque nadie le avisó que la guerra terminó. Camina igual por
## el piso, las paredes y el techo, siempre mirando a la que entró, con el farol colgando de la cola.
##
## La pelea es por altura. En el piso hace un ataque o dos y se lame un ojo: es el turno de la araña, y son tres cortes; con
## el cuarto se va a la pared. De ahí se le tira encima, o sube al techo y le pega con el farol colgado de la soga. Trepado,
## dos cortes lo despegan, y si le desvían la pesca o el salto se cae.
## Desviarle golpes lo deja al borde (tiembla), pero la postura se la termina de romper solo la llave: duro en la pared
## chasquea tres veces, y si una telaraña lo agarra antes del tercero, se cae y queda abierto.
## Gastados 270 de vida se le caen la armadura y el casco, y suelta la cola, que queda tirada con el farol prendido (cola_gekko.gd). Él
## queda a oscuras: chasquea, salta de la pared, muerde y se va. Se turnan, nunca atacan los dos a la vez. Ahí la llave es
## la caída desde el techo: con un dash a último momento queda panza arriba.
## Los ataques los llevan combate_gekko.gd y oscuras_gekko.gd.
## El origen está en la superficie que pisa; basis.y sale de ella y mira a +Z.

signal se_presento

## Jugando muere a su manera (muerte_gekko.gd); lo prende pelea.gd. En una prueba se desploma donde está.
var con_despedida := false
var adios: MuerteGekko

const CAPA := 8
## A qué distancia da la vuelta, a qué velocidad, y cuánto tiempo.
const RONDA := 8.5
const VELOCIDAD := 11.0
const RONDA_DURA := Vector2(0.8, 1.7)
const GIRO := 8.0
## Anda como un gekko: corridas cortas, y entre una y otra se queda duro. Cuánto dura cada cosa, y qué tan de golpe arranca.
const CORRE := Vector2(0.35, 0.75)
const FRENA := Vector2(0.14, 0.38)
const ARRANQUE := 95.0
## Quieto, gira recién cuando se le va más que DESDE, y frena en HASTA (radianes).
const DESDE := 0.5
const HASTA := 0.08
## Trepado camina más rápido. Cuánto se queda en la pared y en el techo.
const TREPADO := 13.0
## En el techo se le pone encima antes de tirar el farol; si se le escapa, en este rato se cansa y tira igual.
const TECHO_CERCA := 5.0
const TECHO_INSISTE := 1.6
const PARED_DURA := PIENSA
const TECHO_DURA := PIENSA
## De un salto a otra superficie: se encoge, sale disparado, y se planta. Qué tan rápido va, cuánto dura como poco, y cuánto
## se despega. Para abajo cae cada vez más rápido.
const ENCOGE := 0.13
const SALTO := 36.0
const SALTO_MINIMO := 0.24
const SALTO_ALTO := 0.12
const PLANTA := 0.24
## Soltándose del techo sin querer, a cuánto cae.
const GRAVEDAD := 75.0
## Lo más cerca de las otras superficies que llega.
const BORDE := 4.6
## Qué tan rápido pelea. Los tiempos de ataques_gekko.gd son a rapidez 1.
const RAPIDEZ := 1.15
## El turno de la araña son estos cortes; con el siguiente se va. Trepado, estos lo despegan.
const TURNO := 3
const DESPEGA := 2
const CADENA_RATO := 1.4
## Cuánto descansa después de atacar, en el piso y trepado, y cuántos ataques hace en el piso antes de subir.
const DESCANSO := Vector2(1.25, 0.6)
const EN_EL_PISO := Vector2i(2, 3)
## Se le acerca corriendo hasta esta distancia para lo que se hace de cerca, y como mucho este rato.
const AL_LADO := 6.2
const ACERCA := 14.0
const ACERCA_DURA := 1.6
## En la pared: cuánto se acomoda antes de decidir.
const PIENSA := Vector2(0.25, 0.6)
## Si la araña se queda colgada este rato, va a buscarla.
const LA_BUSCA := 2.6
## Contestando siempre igual estos ataques, el que sigue pide otra cosa.
const REPITE := 3
## Con la postura al borde, qué tan seguido hace la llave cuando está en la pared.
const LLAVE := 0.8
## Cuánto queda abierto: si le desvían la pesca o el salto o lo despegan, si la llave lo agarra con postura, y sin postura.
const ABRE := 1.7
## A oscuras se repone antes: entran tres o cuatro cortes, no el combo entero.
const ABRE_FASE2 := 1.1
const POSTURA_ROTA := 3.2
const TIEMBLA := 0.05
## Dónde le entra la katana del remate, y cuánto más lejos le llega la araña.
const LOMO := Vector3(0.0, 1.45, -0.2)
const ANCHO_REMATE := 2.2
## La presentación: chasquea tres veces desde la pared, y baja.
const CHASQUIDOS := [0.7, 1.15, 1.6]
const SALUDO := 2.5
## La fase 2: desde qué parte de la vida (270 son de la primera y 400 de la segunda); cuánto dura el cambio, cuándo se le cae la armadura y cuándo suelta la cola.
const FASE2_DESDE := 400.0 / 670.0
const MUDA := 2.5
const MUDA_ARMADURA := 0.45
const MUDA_COLA := 1.15
## Cuánto descansa en el piso después de morder y irse, cuánto acecha antes de volver, y cada cuánto muerde de nuevo.
const FASE2_DESCANSO := 1.15
const ACECHA := Vector2(0.25, 0.55)
## A oscuras no descansa después de cualquier ataque: a estos les sigue otro enseguida. Del rebote pasa a la lengua y ahí
## termina; de la lengua sola, al picotazo, y del picotazo a las mordidas.
const ENCADENA := {"rebote": "lengua", "lengua": "picotazo"}
const ENCADENA_PAUSA := 0.25
## A oscuras, si ella lleva este rato trepada, va a arrancarla de ahí antes que cualquier otra cosa.
const CAZA_TARDA := 0.5
## Cada tantos ataques, en vez de tirarse se camufla con la pared y se corre a otro lado. Cuánto dura, en cuánto se borra y
## en cuánto vuelve, a cuánto camina y cuánto se corre. Una telaraña o un corte ahí lo tiran.
const CAMUFLA_CADA := Vector2i(2, 4)
const CAMUFLA_DURA := Vector2(2.6, 3.6)
const CAMUFLA_ENTRA := 0.28
const CAMUFLA_SALE := 0.18
const CAMUFLA_ANDA := 12.0
const CAMUFLA_CORRE := Vector2(10.0, 18.0)
## Con la postura al borde, qué tan seguido se deja caer del techo.
const FASE2_LLAVE := 0.7
## Cuánto oscurece la arena sin la armadura, y cuánto le brillan los ojos.
const NOCHE := 0.9
const OJOS := 0.85
const FASE2 := ["picotazo", "rebote", "lengua", "caida"]

## Si es falso, se queda en su lugar.
@export var se_mueve := true
@export var ataca := true

var fase := 1
var estado := "ronda"
var azar := RandomNumberGenerator.new()
## La superficie donde está: hacia dónde mira la pared, el piso o el techo.
var cara := Vector3.UP
var _t := 0.0
var _dura := 3.0
var _lado := 1.0
var _girando := false
var _cadena := 0
var _ultimo_corte := -INF
var _reloj := 0.0
var _sale: Transform3D      # el salto: de dónde, a dónde, y qué hace al llegar
var _llega: Transform3D
var _cara_nueva := Vector3.UP
var _luego := ""
var _chasquidos := 0
var _paso := 0.0            # la velocidad que lleva
var _corre := 0.0           # cuánto le queda de esta corrida; negativo, cuánto lleva quieto
var _quieto := 0.2
var _sigue := ""            # el ataque que hace cuando la alcance
var _encadenado := false    # la lengua que viene pegada al rebote: después de esa no sigue otro
var _ultimo := ""
var _cuantos := 0  # cuántos ataques lleva
var _cuando := {}  # en cuál hizo cada uno por última vez, para que no se olvide de ninguno
var _van := 0
var _hasta := 2
var _colgada := 0.0         # cuánto lleva la araña trepada
var _iguales := 0           # cuántos ataques seguidos le contestó igual, y con qué
var _con := ""
var _con_llave := false
var _con_panza := false
var _rematada := false
var _abre := 0.0
var combate: CombateGekko
var cola: ColaGekko
var _sin_camuflar := 0      # cuántos ataques faltan para que se camufle, y hacia dónde se corre
var _para_donde := Vector3.ZERO
var _se_corre := Vector3.ZERO
var _hizo := 0              # cuánto va del cambio de fase

var zonas := ZonasGekko.new()

@onready var vida: Vida = $Vida
@onready var modelo: ModeloGekko = $Modelo
@onready var postura := Postura.new(vida)


func _ready() -> void:
	vida.defensa = _defender
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(_caer)
	vida.suena = "golpe_carne"
	add_child(zonas)
	zonas.armar(modelo.huesos(), vida)
	combate = CombateGekko.new(self)
	add_child(combate)


## Está de guardia en la pared del fondo. La ve entrar, chasquea tres veces y baja.
func entrar(_otra_vez: bool) -> void:
	var zona := Terrario.INTERIOR
	_poner(sobre(Vector3(0, zona.end.y * 0.5, zona.position.z), Vector3.BACK), Vector3.BACK, Vector3.DOWN)
	_chasquidos = 0
	_pasar("entrada", SALUDO)


func _physics_process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	velocity = Vector3.ZERO
	_reloj += delta
	if vida.actual > 0.0 and arana:
		if fase == 1 and vida.actual <= vida.maxima * FASE2_DESDE + 0.01 and estado not in ["entrada", "encoge", "salto", "tirado", "rota", "muda"]:
			_mudar()
		if not arana.telarana.pegada.is_connected(_le_pego_la_tela):
			arana.telarana.pegada.connect(_le_pego_la_tela)
		postura.actualizar(delta)
		_colgada = _colgada + delta if arana.pegada else 0.0
		_t += delta
		modelo.rapidez = 1.0
		modelo.mirar_a = arana.global_position + Vector3.UP * 0.9 if estado not in ["ataque", "tirado", "abierto", "rota", "muda"] or fase == 2 and cara != Vector3.UP else Vector3.INF
		modelo.temblor = TIEMBLA if al_borde() and estado != "rota" else 0.0
		if estado == "ataque":
			if not combate.pasar(delta * RAPIDEZ, arana) and estado == "ataque":
				_termino_ataque()
		else:
			_comportarse(delta, arana)
	else:
		combate.quieta()
		if adios:
			adios.pasar(delta)
			if adios.duro:
				modelo.ojos.pasar(delta)
				return
	modelo.camufla = move_toward(modelo.camufla, 1.0 if estado == "camufla" and vida.actual > 0.0 else 0.0, delta / (CAMUFLA_ENTRA if estado == "camufla" else CAMUFLA_SALE))
	modelo.velocidad = velocity if adios or estado in ["ronda", "acerca", "pared", "techo", "descanso", "camufla"] or combate.nombre == "pendulo" else Vector3.ZERO
	modelo.pasar(delta)
	zonas.pasar()


func _comportarse(delta: float, arana: Arana) -> void:
	var ella := arana.global_position
	match estado:
		"entrada":
			if _chasquidos < CHASQUIDOS.size() and _t >= CHASQUIDOS[_chasquidos]:
				_chasquidos += 1
				Sonidos.tocar(self, "escorpion_chasquido", 9.0, 1.25)
			if _t >= _dura:
				se_presento.emit()
				_bajar(ella)
		"encoge":
			if _t >= _dura:
				_despegar()
		"salto":
			_volar()
		"planta":
			if _t >= _dura:
				modelo.descansar(0.1)
				_pasar(_luego, _cuanto(_luego))
		"ronda":  # da la vuelta de costado, corrigiendo la distancia de a poco
			if not se_mueve:
				_mirarla(delta, ella)
				if ataca and _sigue and _t >= _dura:
					atacar(_sigue)
				return
			var afuera := (global_position - ella) * Vector3(1, 0, 1)
			var lejos := afuera.length()
			afuera = afuera / lejos if lejos > 0.01 else Vector3.BACK
			var antes := global_position
			var rumbo := (afuera.cross(Vector3.UP) * _lado + afuera * clampf((RONDA - lejos) * 0.5, -1.0, 1.0)).normalized()
			var va := _a_las_corridas(VELOCIDAD, delta)
			if _corre > 0.0:
				mirar_a(global_position + rumbo * 4.0 - afuera * 1.5, delta)
			andar(global_basis.z * va, delta)
			if va > 3.0 and antes.distance_to(global_position) < va * delta * 0.5:
				_lado = -_lado
			if _t >= _dura:
				_decidir(arana)
		"acerca":  # derecho a ella, por la superficie donde están las dos
			var d := ella - global_position
			var lejos := d.slide(cara).length()
			if absf(d.dot(cara)) > 4.0 and not arana.en_aire:
				_decidir(arana)
				return
			mirar_a(ella, delta, GIRO * 1.4)
			_paso = move_toward(_paso, ACERCA if lejos > AL_LADO else 0.0, ARRANQUE * delta)
			andar(global_basis.z * _paso, delta)
			if lejos <= AL_LADO + 0.4 and _de_frente(ella) or _t >= _dura:
				atacar(_sigue)
		"descanso":
			if cara == Vector3.UP and modelo.haciendo() != "encaja":
				modelo.lamer(_t / _dura)
			if _t >= _dura:
				modelo.lamer(1.0)
				modelo.descansar(0.12)
				_decidir(arana)
		"pared":  # se acomoda a su altura buena sin dejar de mirarla
			_ir_a(sobre(Vector3(ella.x, Terrario.INTERIOR.end.y * 0.62, ella.z), cara), TREPADO, delta, ella)
			if _t >= _dura:
				_decidir(arana)
		"techo":
			_ir_a(sobre(ella, cara), TREPADO, delta, ella)
			var lejos := ((ella - global_position) * Vector3(1, 0, 1)).length()
			if _t >= _dura and (fase == 2 or not ataca or lejos < TECHO_CERCA or _t > _dura + TECHO_INSISTE):
				_decidir(arana)
		"camufla":
			if _ir_a(_se_corre, CAMUFLA_ANDA, delta, ella):
				_a_otro_lado()
			if _t >= _dura:
				_decidir(arana)
		"muda":
			_soltar_la_cola()
		"tirado":  # se despegó: cae pataleando
			_caer_de_la_pared()
		"abierto", "rota":
			modelo.panza = move_toward(modelo.panza, 1.0 if _con_panza and _t < _dura - 0.2 else 0.0, delta * 6.0)
			if _t >= _dura:
				modelo.panza = 0.0
				_con_panza = false
				modelo.descansar(0.15)
				_van = 0
				if se_mueve and (estado == "rota" or fase == 2):
					_trepar()
				else:
					_pasar("ronda", 0.3)


# ---- elegir

## Terminó lo que estaba haciendo: qué sigue, según dónde está cada una.
func _decidir(arana: Arana) -> void:
	var ella := arana.global_position
	if not ataca or arana.vida.actual <= 0.0:  # la mira desde todos lados
		if not se_mueve:
			_pasar("ronda", 1.0)
		elif cara == Vector3.UP:
			_trepar()
		elif cara == Vector3.DOWN:
			_bajar(ella)
		else:
			_al_techo()
		return
	if fase == 2:
		if arana.pegada and _colgada > CAZA_TARDA and se_mueve:
			_sigue = ""
			_van = 1
			atacar("cazada")
		else:
			_decidir_a_oscuras()
		return
	if arana.pegada and _colgada > LA_BUSCA and se_mueve:
		var pared := _pared_de(arana.lugar_colgada().basis.y)
		if pared == cara:
			_sigue = "ronda"
			_pasar("acerca", ACERCA_DURA)
		else:
			_buscarla(ella, pared)
		return
	if cara == Vector3.UP:
		_decidir_en_el_piso(ella)
	elif cara == Vector3.DOWN:
		if _ultimo in ["pendulo", "pesca"] and _van > 0 and (_van > 1 or azar.randf() < 0.5):
			_bajar(ella)
		else:
			_van += 1
			atacar("pesca" if _ultimo == "pendulo" or _ultimo != "pesca" and azar.randf() < 0.5 else "pendulo")
	else:
		_decidir_en_la_pared()


## Desde la pared: los chasquidos (la llave, casi siempre si está por romperse), tirársele encima o seguir para el techo.
func _decidir_en_la_pared() -> void:
	if al_borde() and azar.randf() < LLAVE:
		atacar("chasquidos")
		return
	var llave := _ganas("chasquidos") * 0.6
	var salto := _ganas("salto")
	var toca := azar.randf() * (llave + salto + maxf(_ganas("pendulo"), _ganas("pesca")) * 1.3)
	if toca < llave:
		atacar("chasquidos")
	elif toca < llave + salto:
		atacar("salto")
	else:
		_al_techo()


func _decidir_en_el_piso(ella: Vector3) -> void:
	if se_mueve and (_van >= _hasta or al_borde() and _van > 0):
		_trepar()
		return
	var lejos := (ella - global_position).slide(cara).length()
	var puede := {}
	var suma := 0.0
	for n: String in AtaquesGekko.ELIGE:
		var e: Dictionary = AtaquesGekko.ELIGE[n]
		if n == _ultimo or _con == "F" and _iguales >= REPITE and n == "ronda":
			continue
		if lejos >= e.desde and (lejos <= e.hasta or e.desde == 0.0):
			puede[n] = e.peso * _ganas(n)
			suma += puede[n]
	if puede.is_empty():
		puede["barrida"] = 1.0
		suma = 1.0
	var toca := azar.randf() * suma
	var cual: String = puede.keys()[0]
	for n: String in puede:
		toca -= puede[n]
		if toca <= 0.0:
			cual = n
			break
	_van += 1
	if lejos > AtaquesGekko.ELIGE[cual].hasta or not _de_frente(ella):
		_sigue = cual
		_pasar("acerca", ACERCA_DURA if AtaquesGekko.ELIGE[cual].desde == 0.0 else 0.35)
	else:
		atacar(cual)


## La fase 2: muerde y vuelve a la pared.
func _decidir_a_oscuras() -> void:
	if cara == Vector3.UP:
		if _ultimo == "picotazo" and _van > 0:
			_van = 0
			atacar("mordida")
			return
		_sigue = ""
		if se_mueve:
			_trepar()
		else:
			_pasar("ronda", 0.5)
		return
	if not _sigue:
		if _toca_camuflarse() and estado != "camufla":
			_camuflarse()
			return
		_sigue = _elegir_a_oscuras()
		if _sigue == "caida" and estado == "camufla":  # subir al techo ahora sería mucho rato sin atacar
			_sigue = "picotazo" if _ultimo != "picotazo" else "rebote"
	if _sigue == "caida" and cara != Vector3.DOWN:
		_al_techo()
		return
	_van = 1
	atacar(_sigue)


## Al borde no: ahí lo que busca es la caída.
func _toca_camuflarse() -> bool:
	return fase == 2 and _sin_camuflar <= 0 and se_mueve and not al_borde()


## Lo pregunta la cámara: camuflado no se lo puede tener fijado.
func se_esconde() -> bool:
	return estado == "camufla"


## Se borra contra la pared, y sin ruido se corre para el lado que tiene más lugar.
func _camuflarse() -> void:
	_sin_camuflar = azar.randi_range(CAMUFLA_CADA.x, CAMUFLA_CADA.y)
	_para_donde = cara.cross(Vector3.UP) if absf(cara.y) < 0.5 else Vector3.RIGHT.rotated(Vector3.UP, azar.randf() * TAU)
	if (Terrario.INTERIOR.get_center() - global_position).dot(_para_donde) < 0.0:
		_para_donde = -_para_donde
	_a_otro_lado()
	_paso = 0.0
	Sonidos.tocar(self, "gekko_camufla")
	_pasar("camufla", azar.randf_range(CAMUFLA_DURA.x, CAMUFLA_DURA.y))


## Sigue por la misma pared para ese lado, y al llegar a la punta se da vuelta.
func _a_otro_lado() -> void:
	var largo := azar.randf_range(CAMUFLA_CORRE.x, CAMUFLA_CORRE.y)
	if sobre(global_position + _para_donde * largo, cara).distance_to(global_position) < CAMUFLA_CORRE.x * 0.6:
		_para_donde = -_para_donde
	_se_corre = sobre(global_position + _para_donde * largo + Vector3.UP * azar.randf_range(-2.5, 2.5), cara)


func _elegir_a_oscuras() -> String:
	if al_borde() and azar.randf() < FASE2_LLAVE:
		return "caida"
	var suma := 0.0
	for n: String in FASE2:
		suma += _ganas(n) if n != _ultimo else 0.0
	var toca := azar.randf() * suma
	for n: String in FASE2:
		if n != _ultimo:
			toca -= _ganas(n)
			if toca <= 0.0:
				return n
	return "picotazo"


## Cuantos más ataques pasaron desde la última vez que hizo este, más le toca.
func _ganas(cual: String) -> float:
	return 0.5 + 0.25 * (_cuantos - int(_cuando.get(cual, 0)))


func _de_frente(ella: Vector3) -> bool:
	var d := to_local(ella)
	return absf(atan2(d.x, d.z)) < 0.5


## La viene esquivando siempre antes de tiempo: que el farol tarde.
func apura_esquive() -> bool:
	return _con == "otra" and _iguales >= REPITE or azar.randf() < 0.15


func atacar(cual: String) -> void:
	_ultimo = cual
	_cuantos += 1
	_sin_camuflar -= 1
	_cuando[cual] = _cuantos
	_sigue = ""
	_paso = 0.0
	modelo.descansar(0.05)
	_pasar("ataque", 0.0)
	combate.empezar(cual)


func _termino_ataque() -> void:
	if combate.contesto:
		_iguales = _iguales + 1 if combate.contesto == _con else 1
		_con = combate.contesto
	var arriba := cara != Vector3.UP
	combate.cortar()
	if fase == 2 and _encadenar(arriba):
		return
	if fase == 2 and not arriba:
		var muerde := _ultimo == "picotazo" and _van > 0
		_pasar("descanso", 0.12 if muerde else FASE2_DESCANSO)
		_van = 1 if muerde else 0
	else:
		_pasar("descanso", DESCANSO.y if arriba else DESCANSO.x)
	if arriba:
		modelo.descansar(0.2)
	else:
		modelo.hacer("lame", 0.12)


## Arranca el que le sigue a este, si le sigue alguno. El picotazo no pasa por acá: sus mordidas salen desde el piso.
func _encadenar(arriba: bool) -> bool:
	var venia := _encadenado
	_encadenado = false
	if not se_mueve or not ataca or not ENCADENA.has(_ultimo) or venia:
		return false
	_sigue = ENCADENA[_ultimo]
	_encadenado = _ultimo == "rebote"
	if arriba:
		_pasar("descanso", ENCADENA_PAUSA)
		modelo.descansar(0.2)
	else:  # terminó en el piso: la lengua la tira desde la pared
		_trepar()
	return true


## A cuál de las seis caras de la caja mira. En un rincón ella queda en diagonal, y él necesita una sola.
func _pared_de(normal: Vector3) -> Vector3:
	var n := normal.abs()
	var eje := n.max_axis_index()
	var pared := Vector3.ZERO
	pared[eje] = signf(normal[eje])
	return pared


## Una pasada por la superficie donde está ella, a un costado, y de ahí la encara.
func _buscarla(ella: Vector3, pared: Vector3) -> void:
	var al_medio := (Terrario.INTERIOR.get_center() - ella).slide(pared)
	al_medio = al_medio.normalized() if al_medio.length() > 1.0 else (Vector3.UP if absf(pared.y) < 0.5 else Vector3.BACK)
	_sigue = "ronda"
	_saltar_a(sobre(ella + al_medio * RONDA, pared), pared, -al_medio, "acerca")


# ---- que lo tiren

## Desviado. Lo deja al borde como mucho; en algunos golpes, además lo tira.
func al_ser_desviado(golpe: Golpe) -> void:
	if golpe.de_lejos or estado != "ataque":
		return
	var g := combate.anotar_desvio()
	if not g:
		return
	gastar(g[4])
	# del rebote lo baja solo la última mordida, y de la lengua solo el segundo lengüetazo; el picotazo no lo baja
	if combate.nombre in ["pesca", "salto"] or combate.nombre == "rebote" and g[4] == AtaquesGekko.FUERTE or combate.nombre == "lengua" and g[0] == AtaquesGekko.LENGUA[-1]:
		derribar.call_deferred(ABRE)


## Contestó bien un golpe rojo: vale como un desvío, y él sigue.
func contestada(arana: Arana, cuanto: float) -> void:
	gastar(cuanto)
	arana.estamina.sumar(EstaminaArana.DESVIO)
	arana.esquivo_rojo.emit(self)
	Impacto.esquive(arana.get_parent(), arana.global_position + Vector3.UP * 1.2)


func gastar(cuanto: float) -> void:
	if estado in ["rota", "muda"]:
		return
	var antes := al_borde()
	postura.gastar(minf(cuanto, maxf(vida.postura() - 1.0 - postura.gastada, 0.0)))
	if al_borde() and not antes:
		Sonidos.tocar(self, "madera_cruje", 8.0, 1.3)


func al_borde() -> bool:
	return postura.gastada >= vida.postura() - 1.001


## Una telaraña lo agarró. Importa mientras chasquea en la pared, y camuflado.
func _le_pego_la_tela(_punto: Vector3, _normal: Vector3, contra: Node3D) -> void:
	if contra == self and estado == "camufla":
		(get_tree().get_first_node_in_group("aranas") as Arana).telarana.soltar()
		Sonidos.tocar(self, "tela_pega", 6.0, 0.7)
		derribar(ABRE)
		return
	if contra != self or estado != "ataque" or combate.nombre != "chasquidos" or combate.t >= AtaquesGekko.CHASQUIDOS_SALE:
		return
	(get_tree().get_first_node_in_group("aranas") as Arana).telarana.soltar()
	Sonidos.tocar(self, "tela_pega", 6.0, 0.7)
	_con_llave = true
	derribar(ABRE)


## Se dejó caer del techo y ella no estaba: queda patas para arriba. Con la postura al borde, además la pierde.
func caer_panza_arriba() -> void:
	combate.cortar()
	_abre = ABRE
	_con_llave = true
	_con_panza = true
	_quedar_abierto()


## Se despega y cae. Con la llave, y si estaba al borde, pierde la postura.
func derribar(abre: float) -> void:
	if vida.actual <= 0.0 or estado in ["tirado", "rota"]:
		return
	combate.cortar()
	_abre = abre
	_van = 0
	_sigue = ""
	_encadenado = false
	if cara == Vector3.UP and global_position.y < 0.5:
		_quedar_abierto()
		return
	_sale = global_transform
	var adentro := Terrario.INTERIOR.get_center() - global_position
	var p := sobre(global_position + cara * 3.0 + (adentro * Vector3(1, 0, 1)).limit_length(1.0), Vector3.UP)
	_llega = parado(p, Vector3.UP, global_basis.z * Vector3(1, 0, 1) if absf(global_basis.z.y) < 0.7 else cara)
	modelo.hacer("aire", 0.05)
	Sonidos.tocar(self, "escorpion_chillido", -7.0, 1.6)
	_pasar("tirado", maxf(sqrt(2.0 * _sale.origin.y / GRAVEDAD), 0.15))


func _caer_de_la_pared() -> void:
	var s := clampf(_t / _dura, 0.0, 1.0)
	global_position = _sale.origin.lerp(_llega.origin, s) * Vector3(1, 0, 1) + Vector3.UP * _sale.origin.y * (1.0 - s * s)
	global_basis = Basis(_sale.basis.get_rotation_quaternion().slerp(_llega.basis.get_rotation_quaternion(), smoothstep(0.0, 0.9, s)))
	if s >= 1.0:
		cara = Vector3.UP
		global_transform = _llega
		PisoRoto.golpear(get_parent(), global_position, 2.8)
		Sonidos.tocar(self, "sapo_cae", 0.0, 1.3)
		get_tree().call_group("camara_accion", "sacudir", 0.22)
		(get_tree().get_first_node_in_group("aranas") as Arana).salir_de_adentro(self)
		_quedar_abierto()


func _quedar_abierto() -> void:
	if fase == 1 and vida.actual <= vida.maxima * FASE2_DESDE + 0.01:
		_mudar()
		return
	var rota := _con_llave and al_borde()
	_con_llave = false
	_cadena = 0
	_rematada = not rota
	if rota:
		postura.reponer()
		Sonidos.tocar(self, "golpe_caparazon", 4.0, 0.7)
	modelo.hacer("aire" if _con_panza else "mareado", 0.08)
	_pasar("rota" if rota else "abierto", POSTURA_ROTA if rota else (minf(_abre, ABRE_FASE2) if fase == 2 else _abre))


# ---- el cambio de fase

## Si está trepado primero se cae. Mientras cambia no le entra nada.
func _mudar() -> void:
	if cara != Vector3.UP or global_position.y > 0.5:
		derribar(ABRE)
		return
	combate.cortar()
	_con_llave = false
	_con_panza = false
	modelo.panza = 0.0
	_cadena = 0
	_hizo = 0
	postura.reponer()
	modelo.lamer(1.0)
	modelo.hacer("mareado", 0.1)
	Sonidos.tocar(self, "escorpion_chillido", -2.0, 1.3)
	_pasar("muda", MUDA)


func _soltar_la_cola() -> void:
	if _hizo == 0 and _t >= MUDA_ARMADURA:
		_hizo = 1
		Sonidos.tocar(self, "golpe_caparazon", 6.0, 0.8)
		get_tree().call_group("camara_accion", "sacudir", 0.14)
		_tirar_pedazo(modelo.pedazo("casco", "yelmo"), 1.0)
		_tirar_pedazo(modelo.pedazo("armadura", "lomo"), -1.0)
		modelo.esconder(ModeloGekko.DE_ENCIMA)
		zonas.quitar(ZonasGekko.DE_ENCIMA)
		_oscurecer(NOCHE)
	elif _hizo == 1 and _t >= MUDA_COLA:
		_hizo = 2
		Sonidos.tocar(self, "corte_cargado", 6.0, 0.7)
		Sonidos.tocar(self, "golpe_carne", 6.0, 0.7)
		get_tree().call_group("camara_accion", "sacudir", 0.2)
		cola = ColaGekko.new(modelo)
		get_parent().add_child(cola)
		modelo.esconder(ModeloGekko.DE_LA_COLA)
		zonas.quitar(ZonasGekko.DE_LA_COLA)
		modelo.farol.prendido = false
		modelo.a_oscuras(1.2)
		modelo.hacer("encaja", 0.05)
	elif _t >= _dura:
		fase = 2
		combate.queue_free()
		combate = OscurasGekko.new(self)
		add_child(combate)
		_ultimo = ""
		_iguales = 0
		_sin_camuflar = CAMUFLA_CADA.x - 1
		modelo.descansar(0.1)
		if se_mueve:
			_trepar()
		else:
			_pasar("ronda", 0.5)


func _tirar_pedazo(que: Node3D, lado: float) -> void:
	get_parent().add_child(que)
	var de := que.position
	var hasta := de + (global_basis.x * lado * 2.6 - global_basis.z * 0.6)
	hasta = hasta.clamp(Terrario.INTERIOR.position + Vector3.ONE, Terrario.INTERIOR.end - Vector3.ONE)
	hasta.y = 0.45
	var gira := que.quaternion
	var eje := global_basis.z * -lado
	var t := create_tween()
	t.tween_method(func(s: float) -> void:
		que.position = de.lerp(hasta, s) + Vector3.UP * 7.0 * s * (1.0 - s)
		que.quaternion = Quaternion(eje, s * PI * 0.85) * gira, 0.0, 1.0, 0.6)
	t.tween_callback(Sonidos.tocar.bind(self, "madera_cruje", 8.0, 0.8))


## La arena se apaga de a poco, si sabe hacerlo.
func _oscurecer(cuanto: float) -> void:
	modelo.encender_ojos(OJOS, 1.0)
	var arena := get_tree().get_first_node_in_group("terrario")
	if arena and "noche" in arena:
		create_tween().tween_property(arena, "noche", cuanto, 1.0)


## Lo que pide el remate de la araña (arana/remate.gd).
func se_remata() -> bool:
	return estado == "rota" and not _rematada and vida.actual > 1.0


func lomo() -> Vector3:
	return to_global(LOMO)


func ancho_remate() -> float:
	return ANCHO_REMATE


func salida_remate() -> float:
	return PI * 0.5  # para el costado: atrás está la cola


func dejarse_rematar() -> void:
	_rematada = true
	_t = 0.0
	_dura = RemateArana.TOTAL + 0.2


# ---- moverse por cualquier superficie

## El punto más cercano donde entra parado en esa superficie.
func sobre(p: Vector3, normal: Vector3) -> Vector3:
	var zona := Terrario.INTERIOR
	var q := p.clamp(zona.position + Vector3.ONE * BORDE, zona.end - Vector3.ONE * BORDE)
	for i in 3:
		if absf(normal[i]) > 0.5:
			q[i] = zona.position[i] if normal[i] > 0.0 else zona.end[i]
	return q


func _poner(p: Vector3, normal: Vector3, frente: Vector3) -> void:
	cara = normal
	global_transform = parado(p, normal, frente)
	modelo.farol.plantar()


func parado(p: Vector3, normal: Vector3, frente: Vector3) -> Transform3D:
	var z := frente.slide(normal)
	if z.length() < 0.05:
		z = (Vector3.UP if absf(normal.y) < 0.5 else Vector3.BACK).slide(normal)
	z = z.normalized()
	return Transform3D(Basis(normal.cross(z), normal, z), p)


func andar(rumbo: Vector3, delta: float) -> void:
	var antes := global_position
	global_position = sobre(antes + rumbo.slide(cara) * delta, cara)
	velocity = (global_position - antes) / delta


## La velocidad de este momento, a las corridas.
func _a_las_corridas(rapidez: float, delta: float) -> float:
	_corre -= delta
	if _corre < -_quieto:
		_corre = azar.randf_range(CORRE.x, CORRE.y)
		_quieto = azar.randf_range(FRENA.x, FRENA.y)
	_paso = move_toward(_paso, rapidez if _corre > 0.0 else 0.0, ARRANQUE * delta)
	return _paso


## Camina derecho hasta ahí, mirando para donde va; cerca de llegar la mira a ella. Devuelve si llegó.
func _ir_a(meta: Vector3, rapidez: float, delta: float, ella: Vector3) -> bool:
	var falta := (meta - global_position).slide(cara)
	var lejos := falta.length()
	if lejos < 1.2:
		_paso = 0.0
		_mirarla(delta, ella)
		return true
	mirar_a(meta, delta)
	andar(global_basis.z * _a_las_corridas(rapidez, delta) * clampf(falta.normalized().dot(global_basis.z), 0.15, 1.0) * minf(lejos / 1.5, 1.0), delta)
	return false


func mirar_a(punto: Vector3, delta: float, rapidez := GIRO) -> void:
	var d := to_local(punto)
	if Vector2(d.x, d.z).length() > 0.05:
		rotate(cara, clampf(atan2(d.x, d.z), -rapidez * delta, rapidez * delta))
		orthonormalize()


func _mirarla(delta: float, ella: Vector3) -> void:
	var d := to_local(ella)
	var falta := atan2(d.x, d.z)
	if Vector2(d.x, d.z).length() < 1.0:
		return
	if absf(falta) > DESDE:
		_girando = true
	elif absf(falta) < HASTA:
		_girando = false
	if _girando:
		mirar_a(ella, delta)


## Colgado del techo acompaña ese punto caminando; si le queda lejos, se va dando vuelta para ese lado.
func seguir_en_el_techo(meta: Vector3, delta: float, apuro := 0.6) -> void:
	var falta := (sobre(meta, cara) - global_position).slide(cara)
	if falta.length() > 1.5:
		mirar_a(global_position + falta, delta, GIRO * 0.4)
	andar(falta.limit_length(1.0) * TREPADO * apuro, delta)


## Salta hasta ese punto de otra superficie, y cae mirando para ese lado.
func _saltar_a(p: Vector3, normal: Vector3, frente: Vector3, luego: String) -> void:
	_cara_nueva = normal
	_llega = parado(p, normal, frente)
	_luego = luego
	_paso = 0.0
	_pasar("encoge", ENCOGE)
	modelo.hacer("encoge", 0.05, 0.0, ENCOGE)


func _despegar() -> void:
	_sale = global_transform
	_pasar("salto", maxf(_llega.origin.distance_to(global_position) / SALTO, SALTO_MINIMO))
	modelo.hacer("vuela", 0.04, 0.0, _dura)
	Sonidos.tocar(self, "salto", 5.0, 0.7)


func _volar() -> void:
	var s := clampf(_t / _dura, 0.0, 1.0)
	var largo := _sale.origin.distance_to(_llega.origin)
	var gira := smoothstep(0.0, 0.7, s)
	# para arriba sale disparado y llega frenando; para abajo, al revés
	s = lerpf(s, s * s, 0.75) if _llega.origin.y < _sale.origin.y - 2.0 else 1.0 - pow(1.0 - s, 1.5)
	var afuera := (_sale.basis.y + _llega.basis.y).normalized() if _sale.basis.y.dot(_llega.basis.y) > -0.9 else _sale.basis.z
	var va := _sale.origin.lerp(_llega.origin, s) + afuera * largo * SALTO_ALTO * 4.0 * s * (1.0 - s)
	global_position = va.clamp(Terrario.INTERIOR.position, Terrario.INTERIOR.end)
	global_basis = Basis(_sale.basis.get_rotation_quaternion().slerp(_llega.basis.get_rotation_quaternion(), gira))
	if s >= 1.0:
		cara = _cara_nueva
		global_transform = _llega
		modelo.hacer("planta", 0.03)
		Sonidos.tocar(self, "sapo_seco" if cara == Vector3.UP else "tela_pega", -2.0, 1.2)
		get_tree().call_group("camara_accion", "sacudir", 0.10 if cara == Vector3.UP else 0.05)
		_pasar("planta", PLANTA)


func _cuanto(cual: String) -> float:
	if fase == 2 and _sigue:  # subió al techo para hacer eso: no espera de nuevo
		return ACECHA.x * 0.5
	if _toca_camuflarse() and ataca:  # se camufla apenas se planta
		return 0.0
	var entre: Vector2 = {"ronda": RONDA_DURA, "pared": ACECHA if fase == 2 else PARED_DURA, "techo": ACECHA if fase == 2 else TECHO_DURA, "acerca": Vector2.ONE * ACERCA_DURA}[cual]
	return azar.randf_range(entre.x, entre.y)


## A la pared que tenga más cerca.
func _trepar() -> void:
	_van = 0
	var mejor := Vector3.RIGHT
	var menos := INF
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var lejos := sobre(global_position, n).distance_to(global_position)
		if lejos < menos:
			menos = lejos
			mejor = n
	_saltar_a(sobre(global_position + Vector3.UP * 7.0, mejor), mejor, Vector3.UP, "pared")


func _al_techo() -> void:
	_van = 0
	_saltar_a(sobre(global_position + cara * 7.0, Vector3.DOWN), Vector3.DOWN, cara, "techo")


## Cae parado cerca de ella, del lado del medio de la arena.
func _bajar(ella: Vector3) -> void:
	var afuera := (global_position - ella) * Vector3(1, 0, 1)
	if afuera.length() < 1.0:
		afuera = -ella * Vector3(1, 0, 1) if (ella * Vector3(1, 0, 1)).length() > 1.0 else Vector3.BACK
	var lugar := sobre(ella + afuera.normalized() * RONDA, Vector3.UP)
	if Vector2(lugar.x - ella.x, lugar.z - ella.z).length() < RONDA * 0.7:
		lugar = sobre(ella - afuera.normalized() * RONDA, Vector3.UP)
	_lado = 1.0 if azar.randf() < 0.5 else -1.0
	_van = 0
	_hasta = azar.randi_range(EN_EL_PISO.x, EN_EL_PISO.y)
	_saltar_a(lugar, Vector3.UP, ella - lugar, "ronda")


# ---- que le peguen

## De la fase 1 no se lo mata, ni de un golpe muy fuerte: la segunda arranca siempre con la misma vida.
func _defender(golpe: Golpe) -> Golpe.Resultado:
	if estado in ["entrada", "muda"]:
		return Golpe.Resultado.IGNORADO
	if fase == 1:
		golpe.dano = minf(golpe.dano, maxf(vida.actual - vida.maxima * FASE2_DESDE, 0.0))
	return Golpe.Resultado.RECIBIDO


func _al_golpear(golpe: Golpe) -> void:
	if golpe.postura > 0.0 and vida.actual > 0.0:
		gastar(golpe.postura)
	if golpe.corta and vida.actual > 0.0 and estado in ["ataque", "acerca"]:
		_cortar_ataque.call_deferred()
		return
	if vida.actual <= 0.0 or estado == "rota" or golpe.de_lejos:
		return
	_cadena = _cadena + 1 if _reloj - _ultimo_corte < CADENA_RATO else 1
	_ultimo_corte = _reloj
	if cara != Vector3.UP and estado not in ["tirado", "salto"] and (_cadena >= DESPEGA or estado == "camufla") and se_mueve:
		_cadena = 0
		derribar.call_deferred(ABRE)
		return
	if estado in ["encoge", "salto", "planta", "ataque", "tirado", "abierto"]:
		return
	modelo.lamer(1.0)
	modelo.hacer("encaja", 0.04)
	create_tween().tween_callback(func() -> void:
		if modelo.haciendo() == "encaja":
			modelo.descansar(0.15)).set_delay(0.35)
	if _cadena > TURNO and se_mueve and golpe.autor is Arana:
		_cadena = 0
		_trepar.call_deferred()


## Le entró un cargado especial en medio de un ataque, o corriendo a hacerlo: lo suelta y queda mareado; trepado, además se cae.
func _cortar_ataque() -> void:
	if estado in ["ataque", "acerca"]:
		get_tree().call_group("camara_accion", "sacudir", 0.25)
		derribar(Golpe.CORTA_DURA)


func _caer() -> void:
	modelo.mirar_a = Vector3.INF
	modelo.rapidez = 1.0
	modelo.temblor = 0.0
	modelo.panza = 0.0
	modelo.lamer(1.0)
	combate.cortar()
	if not con_despedida:
		if cola:
			cola.apagarse()
		modelo.farol.prendido = false
		modelo.apagar_ojos(1.5)
	if cara != Vector3.UP or estado == "salto":  # se despega y cae
		var p := sobre(global_position, Vector3.UP)
		var dura := maxf(sqrt(2.0 * (global_position.y - p.y) / GRAVEDAD), 0.12)
		var va := create_tween().set_parallel()
		va.tween_property(self, "global_position", p, dura).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		va.tween_property(self, "quaternion", parado(p, Vector3.UP, global_basis.z + global_basis.y).basis.get_rotation_quaternion(), dura * 0.85)
		cara = Vector3.UP
		modelo.hacer("aire", 0.05)
		va.chain().tween_callback(_desplomarse)
	else:
		_desplomarse()


func _desplomarse() -> void:
	modelo.hacer("cae", 0.04)
	Sonidos.tocar(self, "sapo_cae", 2.0, 1.2)
	get_tree().call_group("camara_accion", "sacudir", 0.22)
	if con_despedida:
		adios = MuerteGekko.new()
		add_child(adios)
		adios.empezar(self)


func _pasar(cual: String, dura: float) -> void:
	estado = cual
	_t = 0.0
	_dura = dura


## Lo que se crea recién en medio de la pelea, para prepararlo de entrada (estilo/precarga.gd). Solo se dibuja.
func precargar(en: Node3D) -> void:
	FuegoPiso.prender(en, Vector3.ZERO, true)
