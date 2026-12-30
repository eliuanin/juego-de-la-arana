class_name Sapo
extends CharacterBody3D
## El sapo del tambor. Pelea con frases de cuatro golpes sobre un pulso (FRASES): cada golpe avisa con su sonido, y recién
## al final de la frase descansa. Sus ataques:
## - golpe_tambor: una ola derecha hacia donde está parada, alta y ancha (onda_recta.gd). Se desvía: no se salta.
## - golpe_doble: tres de esas en abanico, desde lejos.
## - grave y doble: una onda redonda por el piso, chica o grande. Se saltan.
## - salto: cae sobre la sombra que marca el piso y larga una onda redonda fuerte (onda_redonda.gd). Se salta.
##   En el aire no lo frena nada, pero siempre cae donde entra (_planear_salto).
## - lengua: si la agarra, la arrastra hasta él (lengua.gd). Se esquiva al costado o se desvía.
##   Cada tanto, además se la traga: hay que cortar para salir de la panza (estomago_sapo.gd). La escupe lejos y le salta encima.
## - manotazo: de cerca, la palma contra el piso al costado del tambor donde está ella. Se desvía, o se sale de abajo.
## - inflar: infla la panza y los cortes comunes rebotan contra quien pega. Un golpe fuerte (el cargado, los premios de
##   los jefes, una caída de alto) lo pincha: sale despedido para atrás y queda abierto un rato (_pinchar).
## Pierde la postura, y queda descubierto, solo con seis desvíos seguidos (combate/postura.gd): si le entra un golpe, la
## cuenta empieza de nuevo. Saltar o esquivar no suma.
## Con menos de media vida se enoja: el pulso se apura y suma el redoble, cinco golpes de tambor seguidos,
## cada uno más rápido que el anterior.
## Es un jefe de temple, no de furia: se presenta con un saludo largo, mientras la cámara lo mira a él (entrar);
## al empezar de nuevo hace solo la reverencia, durante el arranque. La sigue con la mirada sin apurarse, casi no se inmuta con los golpes y, si la vence, se
## inclina ante ella. Los movimientos son del modelo (modelo_sapo.gd) y siguen los tiempos de acá, no al revés.
## El origen está en el piso, en el centro del sapo, y mira a +Z.
## Las zonas que reciben golpes son las de la escena, con las mismas formas que el choque.

## Se presentó: ver terrarios/pelea.gd.
signal se_presento

## Los golpes de tambor: hacia dónde sale cada onda (en grados), cuándo pega la mano y cómo son.
## "ambar" es el color del agua: celeste el golpe común, ámbar los más fuertes.
const TAMBORES := {
	"golpe_tambor": {"pega": 1.0, "abanico": [0.0], "dano": 10.0, "fuerza": 0.8, "ambar": false,
		"sonido": "sapo_tambor"},
	"golpe_doble": {"pega": 1.4, "abanico": [-36.0, 0.0, 36.0], "dano": 12.0, "fuerza": 1.0, "ambar": false, "eco": true,
		"sonido": "sapo_tambor"},
	"grave": {"pega": 1.4, "redonda": {"dano": 12.0, "alto": 1.1, "velocidad": 18.0, "color": Color("e39a35")}, "fuerza": 1.0, "ambar": true,
		"sonido": "sapo_tambor_doble"},
	"doble": {"pega": 1.4, "redonda": {"dano": 18.0, "alto": 1.9, "velocidad": 18.0, "color": Color("e8622c")}, "fuerza": 1.5, "ambar": true,
		"sonido": "sapo_tambor_doble"},
}

## Pelea con frases de cuatro golpes, que caen parejos sobre un pulso: el de la música (musica.gd). Antes de cada uno avisa con
## un sonido y un color, siempre el mismo rato antes, y así se sabe qué viene sin mirarlo:
## - "seco", un toque en el borde: el manotazo si la tiene cerca, y si no una ola derecha. Celeste: no se salta.
## - "grave", un golpe hondo: la onda redonda. Ámbar. Se salta.
## - "doble", dos golpes hondos: la onda redonda más grande. Se salta.
## - "lengua": croa y se calla. Rosa. Se esquiva con un dash al costado; desviada lo deja bobo.
## Todos se desvían, y solo eso le gasta la postura.
## - "silencio" (segunda fase): levanta la mano y no pega. Siempre es el tercer golpe de la frase, y nada suena ni brilla.
const PULSO_MUSICA := 60.0 / 66.0
const PULSO := PULSO_MUSICA * 1.5
const PULSO_LLUVIA := PULSO_MUSICA
## Cuánto antes de pegar avisa, en partes del pulso. Y lo menos que deja pasar entre un golpe y empezar el que sigue, en segundos.
const AVISA := 0.5
const ENTRE_GOLPES := 0.35
## Qué frases hace según la distancia, y cuánto pesa cada una al elegir.
const CERCA := 11.0
const MEDIA := 20.0
const FRASES := {
	"cerca": [[["seco", "seco", "grave", "seco"], 2.0], [["seco", "seco", "seco", "doble"], 2.0],
		[["seco", "grave", "seco", "doble"], 2.0], [["grave", "seco", "seco", "doble"], 1.5]],
	"media": [[["seco", "seco", "grave", "lengua"], 2.5], [["seco", "seco", "seco", "doble"], 2.0],
		[["seco", "grave", "seco", "doble"], 2.0], [["seco", "seco", "grave", "seco"], 1.5]],
	"lejos": [[["seco", "seco", "seco", "doble"], 2.0], [["seco", "seco", "grave", "seco"], 2.0], [["salto"], 1.5]],
}
## Con la lluvia el pulso se apura y aparece el silencio. El redoble y los dos saltos van aparte, con su propio ritmo.
const FRASES_LLUVIA := {
	"cerca": [[["seco", "seco", "silencio", "lengua"], 2.5], [["seco", "grave", "silencio", "lengua"], 2.0],
		[["grave", "seco", "silencio", "seco"], 1.5], [["redoble"], 2.0], [["salto", "salto"], 0.75]],
	"media": [[["seco", "seco", "silencio", "lengua"], 2.5], [["grave", "seco", "silencio", "lengua"], 2.0],
		[["seco", "seco", "silencio", "grave"], 1.5], [["redoble", "lengua"], 2.0], [["salto", "salto"], 1.0]],
	"lejos": [[["seco", "seco", "silencio", "grave"], 2.0], [["grave", "seco", "silencio", "seco"], 1.5],
		[["salto", "salto"], 2.0], [["redoble", "lengua"], 1.0]],
}
## Si le desvían la lengua con F queda bobo este rato, con la lengua colgando (pedido de DrSaper). Sin
## que se le pueda clavar la katana, salvo que sea el sexto desvío.
const BOBO := 2.0
## La lengua le queda tirada sobre el tambor, con la punta colgando del borde: dónde (visto desde el sapo), cuánto se le
## hamaca, y cuánto antes de reponerse se la traga.
const BOBO_CUELGA := Vector3(0, 2.2, 8.7)
const BOBO_HAMACA := 0.9
const BOBO_TRAGA := 0.25
## En los que no van con el pulso: cuánto después de pegar arranca lo que sigue.
const ENCADENA := {"salto": 0.6, "redoble": 0.5}
## Cuánto descansa al terminar la frase.
const COMBO_DESCANSO := 1.8

## Manotazo: cuándo pega la palma, cuánto dura todo, y a quién alcanza: hasta esa distancia del centro, parada para
## ese lado (el ángulo, desde el frente) y a menos de esa altura.
const MANOTAZO_PEGA := 0.7
const MANOTAZO_DURA := 1.65
const MANOTAZO_ALCANCE := 11.0
const MANOTAZO_ANGULO := 1.35
const MANOTAZO_CRUZA := 0.35       # cuánto alcanza para el lado de la otra mano
const MANOTAZO_ALTO := OndaRecta.ALTO  # celeste, como la ola: tampoco se salta
const MANOTAZO_DANO := 14.0
## Dónde cae la palma del costado izquierdo (el derecho es el espejo).
const MANOTAZO_CAE := Vector3(6.4, 0.1, 3.4)
## Cuánto se corre del frente al apuntar, para que ella quede debajo de la mano.
const MANOTAZO_LADO := 0.65

## Cuánto antes del golpe deja de apuntar: lo que se mueva después, ya no lo sigue.
const APUNTA_HASTA := 0.25
## Dónde nace la onda, en el piso o a la altura del parche si la araña está arriba.
const TAMBOR := Vector3(0, 0, 5.9)
const PARCHE := Vector3(0, 2.4, 5.9)

## Descanso antes del primer ataque, y después de cada uno. Ahí es cuando se le puede pegar tranquilo.
const ARRANQUE := 2.0
## El saludo largo: cuándo apoya las manos en el tambor (ahí suena y sale su nombre), cuánto dura entero, y cuánto
## espera después para atacar. Mientras se presenta no ataca y los cortes le rebotan.
const SALUDO_TAMBOR := 6.0
const SALUDO := 6.8
const SALUDO_ESPERA := 1.2
const DESCANSO := {"grave": 0.9, "doble": 1.0, "silencio": 0.5, "golpe_tambor": 0.7, "golpe_doble": 1.0, "salto": 1.6, "lengua": 1.0,
	"manotazo": 0.9, "inflar": 1.4, "redoble": 1.8, "tragar": 1.0}
## El costado izquierdo (+X) es de piedra: un corte de katana ahí hace esta parte del daño. Desde dónde empieza.
const PIEDRA_DANO := 0.5
const PIEDRA_DESDE := 1.2
const PIEDRA_EMPUJA := 5.0
## Cuánto gira por segundo, en radianes: es pesado, y corriendo alrededor o con una telaraña se le gana el costado.
## Gira siempre dando pasos (modelo_sapo.gd): empuja cuando tiene una pata en el aire y casi se frena al apoyarla.
const GIRO := 0.7
## Con cuánto error se conforma para empezar una frase. En el medio no espera: si se le fue al costado, el golpe es la onda redonda.
const DE_FRENTE := 0.3
## Lo que tira sale para adelante: a lo sumo así de torcido. Parada de costado no le llega.
const TUERCE := 0.7
## Si en este rato no la puede poner de frente, porque ella le sigue ganando el costado, salta.
const PACIENCIA := 2.0
## En el aire sí gira rápido, para caer mirando a donde va; menos si salta casi en el lugar.
const GIRO_AIRE := 3.5
const GIRO_AIRE_DESDE := 3.0

## Salto: se agacha, vuela y cae.
const SALTO_AVISO := 0.75
const SALTO_VUELO := 1.3
const SALTO_ALTO := 6.0
const SALTO_LEJOS := 28.0
## A quien esté a esta distancia cuando cae lo aplasta, y lo saca para el costado.
const SALTO_APLASTA := 6.2
const SALTO_DANO := 24.0
## Dónde puede caer: lejos de los faroles, el torii y las paredes.
const ZONA_SALTO := Rect2(-32, -17, 64, 29)
## Capa de choque de lo que ocupa lugar donde cae: peñones, puentes y troncos colgados del terrario.
const CAPA_FRENA := 16
## Lugar que necesita para caer y poder girar después sin meter el tambor en nada.
const LUGAR_RADIO := 8.4
const LUGAR_ALTO := 9.6
## Volando va estirado: así de más alto.
const VUELO_ESTIRADO := 1.05

const LENGUA_AVISO := 0.7
const LENGUA_APUNTA_HASTA := 0.15
const LENGUA_ALCANCE := 21.0
const LENGUA_RADIO := 1.5
const LENGUA_DANO := 12.0
## Hasta dónde arrastra a la araña: justo delante del tambor.
const LENGUA_TRAE := 10.0
## Tragarla: como mucho una vez cada tantos segundos; las otras veces solo la arrastra.
const TRAGA_CADA := 25.0
const TRAGA_SUBE := 0.35
## Cuando le cortan la panza por dentro, le duele esto.
const TRAGA_DUELE := 60.0
## Al escupirla la tira lejos y enseguida le salta encima (pedido de DrSaper): a qué distancias prueba y para qué lados, de a
## cuál prefiere (los de atrás de todo, solo si está contra un rincón); cuánto está ella en el aire, desde qué altura sale, y cuánto espera él para agacharse a saltar.
const ESCUPE_LEJOS := [25.0, 22.0, 19.0, 16.0]
const ESCUPE_LADOS := [[0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0], [70.0, -70.0, 95.0, -95.0, 120.0, -120.0]]
const ESCUPE_SALE := Vector2(11.0, 2.5)
const ESCUPE_VUELA := 1.0
const ESCUPE_ESPERA := 0.6
## En la segunda fase da más respiro antes de saltarle encima, y a veces le erra: cae a esta distancia de ella, más
## allá de lo que aplasta (pedido de DrSaper).
const ESCUPE_ESPERA_FURIA := 1.8
const ERRA_CHANCE := 0.5
const ERRA_LEJOS := Vector2(9.0, 13.0)
const PANZA := Vector3(0, -36, 0)   # dónde está el estómago, debajo del terrario

## Inflarse: tarda en llenarse (ahí todavía se le puede pegar), aguanta y se desinfla.
const INFLAR_AVISO := 0.55
const INFLAR_AGUANTA := 2.6
const INFLAR_CADA := 11.0
## Lo que rebota: una parte de lo que pegaba el corte, con un tope.
const REBOTE_PARTE := 0.6
const REBOTE_TOPE := 18.0
## Desde esta fuerza un golpe lo pincha. Los cortes del combo no llegan. Cuánto queda abierto (no alcanza para el remate del
## lomo), y cuánto se va para atrás, en cuánto tiempo y a qué altura.
const PINCHA_DESDE := 2.0
const PINCHADO := 2.6
const PINCHADO_LEJOS := 4.0
const PINCHADO_VUELA := 0.45
const PINCHADO_ALTO := 1.3
## Si le pegan tantas veces en este rato (un combo entero y una más), se infla en cuanto puede.
const HARTO_GOLPES := 7
const HARTO_RATO := 5.0

## Cuánto queda descubierto cuando pierde la postura: mareado, con la lengua afuera, sin girar ni atacar.
const POSTURA_ROTA := 3.6
## Dónde le entra la katana del remate, y cuánto más lejos le llega la araña por lo grande que es.
const LOMO := Vector3(0.8, 6.9, -0.2)
const ANCHO_REMATE := 8.0

## Enojado: desde qué parte de la vida, y cuánto más rápido hace todo.
const FURIA_DESDE := 0.5
## Al enojarse: cuándo croa, cuándo toca el tambor y cuándo se larga a llover, desde que ruge.
const LLUVIA_CROA := 0.5
const LLUVIA_TAMBOR := 1.1
const LLUVIA_EMPIEZA := 1.4
const FURIA_RAPIDEZ := 1.25
const FURIA_DESCANSO := 0.7
const REDOBLE := [1.2, 1.45, 1.75, 2.05, 2.4]
## El rugido de cuando se enoja, una sola vez: al menos esto descansa.
const RUGIDO := 1.1

## Si es falso, no arranca ataques solo.
@export var ataca := true

var presentandose := false
var _saludo: Tween
var ataque := ""           ## vacío = descansando
var ataque_anterior := ""
var azar := RandomNumberGenerator.new()
var erra := ERRA_CHANCE  # cada cuánto le erra el salto en la segunda fase (las pruebas lo fijan)
var _t := 0.0
var _descanso := ARRANQUE
var _hecho := false        # ya largó las ondas, saltó o tiró la lengua
var _meta := Vector3.ZERO  # a dónde apunta
var _desde := Vector3.ZERO
var _cae_en := Vector3.ZERO  # dónde termina el salto
var _volando := false
var _alto := SALTO_ALTO     # hasta dónde sube en este salto
var _dura := SALTO_VUELO    # cuánto está en el aire
var _agarrada := false
var _rematado := false          # ya le clavaron la katana en este descuido
var enojado := false
var inflado := false       # los cortes le rebotan
var _despedido := false    # lo pincharon, y todavía va para atrás
var _cortado := false       # le cortaron el salto en el aire: cae sin ola
var _sin_postura := false  # la perdió, y todavía no cayó
var _espera_tragar := 0.0
var _espera_inflar := 6.0
var _hartos: Array[float] = []   # cuándo le pegaron, para saber si está harto
var _reloj := 0.0
var _ritmo := 1.0          # con qué rapidez va el golpe de tambor en curso
var _numero := 0           # por qué golpe del redoble va
var _telon := ColorRect.new()
var estomago := EstomagoSapo.new()
var _golpe_lengua: Golpe
var _combo: Array = []            # lo que falta del combo en curso
var _combo_largo := false         # era de más de un paso: al final descansa más
var _anteriores: Array = []       # los dos últimos combos, para no repetir tres veces
var _ultimo_golpe := -INF         # cuándo cayó el último golpe, en _reloj: de ahí se cuenta el que sigue
var _avisos := 0                  # cuántas veces ya sonó el aviso del golpe en curso
var _oida: Arana                  # la araña a la que ya le escucha los golpes
var _bobo := false                # le desviaron la lengua y le cuelga
var _burbuja := MeshInstance3D.new()
var _mano := "L"                  # con cuál pega
var _lengua := LenguaSapo.new()
var _sombra := MeshInstance3D.new()
var _aura := AuraSapo.new()
## La segunda fase: llueve (lluvia_sapo.gd).
var lluvia := LluviaSapo.new()
## Jugando muere a su manera (muerte_sapo.gd); lo prende pelea.gd. En una prueba solo se sienta.
var con_despedida := false
var adios: MuerteSapo
var _la_vencio := false
var _por_rugir := false    # se enojó en medio de un ataque: ruge al terminarlo

@onready var vida: Vida = $Vida
@onready var postura := Postura.new(vida)
@onready var modelo: Node3D = $Modelo


func _ready() -> void:
	vida.agotada.connect(_vencido)
	vida.golpeada.connect(_al_golpear)
	vida.defensa = _defender
	add_child(_lengua)
	_armar_sombra()
	_armar_burbuja()
	_aura.sapo = self
	add_child(_aura)
	add_child(lluvia)
	estomago.top_level = true
	estomago.position = PANZA
	add_child(estomago)
	estomago.cortada.connect(_escupir)
	_armar_telon()
	_saludar.call_deferred()


## El saludo del principio, mientras espera el primer ataque.
func _saludar() -> void:
	if not is_inside_tree() or vida.actual <= 0.0:
		return
	modelo.hacer("reverencia")
	Sonidos.tocar(self, "sapo_croa", -2.0, 0.85)


## La pelea arranca con el saludo, y la cámara lo muestra. corta: al empezar de nuevo, que ya se lo vio.
func entrar(corta := false) -> void:
	presentandose = true
	get_tree().call_group("camara_accion", "presentar", self)
	_saludo = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var pasos := _saludo
	if corta:  # la reverencia ya la empezó _saludar
		pasos.tween_callback(_listo.bind(0.0)).set_delay(ARRANQUE)
		pasos.tween_callback(se_presento.emit)
		return
	modelo.hacer("saludo")
	pasos.tween_callback(func() -> void:
		Sonidos.tocar(self, "sapo_tambor", 0.0, 0.85)
		get_tree().call_group("camara_accion", "sacudir", 0.12)
		se_presento.emit()).set_delay(SALUDO_TAMBOR)
	pasos.tween_callback(_listo.bind(SALUDO_ESPERA)).set_delay(SALUDO - SALUDO_TAMBOR)


## Terminó de saludar: la cámara vuelve con la araña y empieza la pelea.
func _listo(espera: float) -> void:
	presentandose = false
	_descanso = espera
	get_tree().call_group("camara_accion", "presentar", null)


func _physics_process(delta: float) -> void:
	if vida.actual <= 0.0 and not _volando:
		return
	_t += delta
	_reloj += delta
	modelo.gira = 0.0
	_mirarla()
	modelo.lengua_afuera = _lengua.visible
	_sacarla_de_adentro()
	_escucharla()
	if al_borde() and ataque != "descubierto":  # no da más: le tiembla la panza
		modelo.latir()
	_burbuja.visible = ataque == "inflar" and vida.actual > 0.0
	if _sin_postura and not _volando and ataque != "tragar":
		_perder_postura()
	_espera_tragar -= delta
	_espera_inflar -= delta
	match ataque:
		"":
			_descansar(delta)
		"salto":
			_saltar()
		"lengua":
			_lamer(delta)
		"inflar":
			_inflar()
		"redoble":
			_redoblar(delta)
		"tragar":
			_tragar()
		"manotazo":
			_dar_manotazo(delta)
		"silencio":
			if _toca_seguir():
				_terminar()
		"descubierto":
			if _bobo:
				_babear(delta)
			if _despedido:
				_salir_despedido()
			if _t >= POSTURA_ROTA:
				_terminar(0.4)
		_:
			_tocar(delta)


func _descansar(delta: float) -> void:
	_descanso -= delta
	var arana := _rival()
	if not ataca or not arana or presentandose:
		return
	var falta := _girar(delta, arana.global_position)
	if _descanso > 0.0:
		return
	var empieza := _combo.is_empty() or not _combo_largo
	if _combo.is_empty():
		_combo = _elegir(arana).duplicate()
	if _descanso < -PACIENCIA and _combo[0] != "inflar":  # se cansó de buscarla
		_combo.assign(["salto"])
		empieza = true
	var paso := _resolver(_combo[0], arana)
	if empieza:
		if paso not in ["salto", "inflar"] and falta > (1.0 if paso == "manotazo" else DE_FRENTE) or not _a_compas(paso):
			return
		_combo_largo = _combo.size() > 1
	elif _reloj < _arranca(paso):
		return
	_combo.pop_front()
	atacar(paso)


## Qué combo hace, según a qué distancia está. Si le pegan mucho de cerca, se infla.
func _elegir(arana: Arana) -> Array:
	var lejos := _lejos(arana)
	if lejos < 12.0 and _espera_inflar <= 0.0:
		if _hartos.filter(func(t: float) -> bool: return _reloj - t < HARTO_RATO).size() >= HARTO_GOLPES or azar.randf() < 0.25:
			return ["inflar"]
	var donde := "cerca" if lejos < CERCA else "media" if lejos < MEDIA else "lejos"
	var opciones: Array = (FRASES_LLUVIA if enojado else FRASES)[donde]
	# nunca tres veces seguidas lo mismo
	if _anteriores.size() == 2 and _anteriores[0] == _anteriores[1]:
		opciones = opciones.filter(func(o: Array) -> bool: return o[0] != _anteriores[0])
	var suma := 0.0
	for o: Array in opciones:
		suma += o[1]
	var n := azar.randf() * suma
	var elegido: Array = opciones.back()[0]
	for o: Array in opciones:
		n -= o[1]
		if n <= 0.0:
			elegido = o[0]
			break
	_anteriores.append(elegido)
	if _anteriores.size() > 2:
		_anteriores.pop_front()
	return elegido


## Con qué ataque hace ese golpe de la frase, según dónde está ella. El ritmo no cambia; solo busca que no pegue al aire.
func _resolver(paso: String, arana: Arana) -> String:
	var lejos := _lejos(arana)
	var alta := arana.global_position.y - global_position.y
	var d := _plano(arana.global_position - global_position)
	var costado := absf(angle_difference(rotation.y, atan2(d.x, d.y)))
	if paso == "lengua" and (lejos > LENGUA_ALCANCE - 0.5 or alta > 6.0 or not enojado and lejos < LENGUA_TRAE + 0.5):
		paso = "seco"
	if paso == "seco" and lejos <= MANOTAZO_ALCANCE and alta <= MANOTAZO_ALTO and costado < MANOTAZO_ANGULO - 0.1:
		return "manotazo"
	if paso in ["seco", "lengua"] and costado > TUERCE + 0.2:  # lo que tira para adelante no le llegaría
		return "grave"
	if paso == "seco":
		return "golpe_doble" if lejos > MEDIA and ataque_anterior == "golpe_tambor" else "golpe_tambor"
	return paso


# ---- el pulso

func pulso() -> float:
	return PULSO_LLUVIA if enojado else PULSO


## Cuánto tarda en pegar desde que empieza, a velocidad normal. 0: no va con el pulso.
func _toma(nombre: String) -> float:
	match nombre:
		"manotazo":
			return MANOTAZO_PEGA
		"lengua":
			return LENGUA_AVISO
	return TAMBORES[nombre].pega if TAMBORES.has(nombre) else 0.0


## En una frase va tan rápido como haga falta para llegar al golpe que sigue.
func _ritmo_de(nombre: String) -> float:
	var va := _rapidez()
	if _combo_largo and _toma(nombre) > 0.0:
		va = maxf(va, _toma(nombre) / (pulso() - ENTRE_GOLPES))
	return va


## Cuándo tiene que empezar el que sigue, para que caiga un pulso después del último.
func _arranca(nombre: String) -> float:
	if nombre == "silencio" or _toma(nombre) == 0.0 or ENCADENA.has(ataque_anterior):
		return _ultimo_golpe + ENCADENA.get(ataque_anterior, ENTRE_GOLPES)
	return _ultimo_golpe + maxf(pulso() - _toma(nombre) / _ritmo_de(nombre), ENTRE_GOLPES)


## En medio de una frase, ya es hora de empezar el golpe que sigue.
func _toca_seguir() -> bool:
	var arana := _rival()
	return not _combo.is_empty() and (not arana or _reloj >= _arranca(_resolver(_combo[0], arana)))


## Pegó. Si se corrió un poco de la música (las pausas de los impactos la atrasan), el que sigue lo corrige.
func _marcar_golpe() -> void:
	_ultimo_golpe = _reloj
	var lugar := _en_la_musica()
	if lugar >= 0.0:
		_ultimo_golpe -= clampf(wrapf(lugar, -PULSO_MUSICA / 4.0, PULSO_MUSICA / 4.0), -0.1, 0.1)


## Si empezando ahora el golpe cae en un tiempo, o en medio de dos, de la música. Sin música, siempre.
func _a_compas(nombre: String) -> bool:
	var lugar := _en_la_musica()
	if lugar < 0.0 or _toma(nombre) == 0.0:
		return true
	return fposmod(lugar + _toma(nombre) / _rapidez(), PULSO_MUSICA / 2.0) < 0.04


func _en_la_musica() -> float:
	for m in get_tree().get_nodes_in_group("ambiente"):
		if m is Musica:
			return (m as Musica).lugar()
	return -1.0


## El sonido que dice qué viene, medio pulso antes de que pegue. El doble suena dos veces.
func _avisar() -> void:
	var falta := _toma(ataque) / _ritmo - _t
	var antes := AVISA * pulso() / (1.0 + _avisos)
	if falta > antes or _avisos >= (2 if ataque == "doble" else 1) or ataque == "lengua":
		return
	_avisos += 1
	match ataque:
		"grave", "doble":
			Sonidos.tocar(self, "sapo_grave", 0.0, 1.0 if ataque == "grave" else 0.85 + 0.15 * _avisos)
		_:
			Sonidos.tocar(self, "sapo_seco")


func _lejos(arana: Arana) -> float:
	return _plano(arana.global_position - global_position).length()


## Empieza un ataque ya mismo.
func atacar(nombre: String) -> void:
	var seguido := ataque_anterior == nombre and _combo_largo
	ataque = nombre
	ataque_anterior = nombre
	_t = 0.0
	_hecho = false
	_agarrada = false
	_numero = 0
	_avisos = 0
	var arana := _rival()
	_meta = arana.global_position if arana else to_global(Vector3(0, 0, 10))
	if nombre == "lengua":  # solo croa antes de la lengua: es su aviso
		Sonidos.tocar(self, "sapo_croa", 2.0, 1.12 if enojado else 1.0)
	_ritmo = _ritmo_de(nombre)
	match nombre:
		"golpe_tambor":
			_mano = "R" if seguido and _mano == "L" else "L"  # en un combo, una mano y la otra
			modelo.hacer(_con_mano(nombre), modelo.REPOSO, 0.15, _ritmo)
		"golpe_doble", "grave", "doble":
			modelo.hacer("golpe_doble", modelo.REPOSO, 0.15, _ritmo)
		"silencio":  # el golpe que falta: cuenta igual en el pulso
			_ultimo_golpe += pulso()
			_mano = "R" if _mano == "L" else "L"
			modelo.hacer(_con_mano("golpe_tambor"), "", 0.15, 1.6)
			modelo.congelar(0.80)
		"manotazo":
			_mano = "L" if to_local(_meta).x > 0.0 else "R"  # del lado donde está ella
			modelo.hacer(_con_mano(nombre), modelo.REPOSO, 0.15, _ritmo)
		"salto":
			modelo.hacer("salto_carga", "", 0.15, _ritmo)
		"lengua":
			modelo.hacer("lengua", "lengua_tira", 0.15, _ritmo)
		"inflar":
			modelo.hacer("inflar", "inflado")


## Termina el ataque y descansa. Con "descanso" (la escupió, perdió la postura) el combo se corta ahí.
func _terminar(descanso := -1.0) -> void:
	if descanso >= 0.0 or _por_rugir:
		_combo.clear()
	if descanso >= 0.0:
		_descanso = descanso
	elif _combo.is_empty():
		_descanso = maxf(DESCANSO[ataque], COMBO_DESCANSO if _combo_largo else 0.0) * (FURIA_DESCANSO if enojado else 1.0)
	else:
		_descanso = 0.0
	if _combo.is_empty():
		_combo_largo = false
	ataque = ""
	modelo.estirado = 1.0
	if _por_rugir:
		_rugir()


# ---- el tambor

func _tocar(delta: float) -> void:
	var a: Dictionary = TAMBORES[ataque]
	_avisar()
	if _t < a.pega / _ritmo - APUNTA_HASTA:
		_apuntar(delta)
	if not _hecho and _t >= a.pega / _ritmo:
		_hecho = true
		_marcar_golpe()
		if a.has("redonda"):
			_largar_redonda(a.redonda)
		for grados: float in a.get("abanico", []):
			_largar(a, deg_to_rad(grados))
		_aura.golpear(a.fuerza, a.ambar)
		Sonidos.tocar(self, a.sonido)
		get_tree().call_group("camara_accion", "sacudir", 0.10 * a.fuerza)
	if _hecho and (_toca_seguir() or _t >= modelo.duracion("golpe_tambor" if ataque == "golpe_tambor" else "golpe_doble") / _ritmo):
		_terminar()


func _largar_redonda(a: Dictionary) -> void:
	var onda := OndaRedonda.new()
	onda.autor = self
	onda.dano = a.dano
	onda.alto = a.alto
	onda.velocidad = a.velocidad
	onda.color = a.color
	onda.position = global_position
	get_parent().add_child(onda)


func _con_mano(animacion: String) -> String:
	return animacion if _mano == "L" else animacion + "_R"


## La palma contra el piso, del lado donde estaba ella.
func _dar_manotazo(delta: float) -> void:
	var lado := 1.0 if _mano == "L" else -1.0
	_avisar()
	var arana := _rival()
	if arana and _t < MANOTAZO_PEGA / _ritmo - APUNTA_HASTA:  # no la deja de frente: la deja del lado de la mano
		var d := _plano(arana.global_position - global_position)
		if d.length() > 1.0:
			_rotar(delta, atan2(d.x, d.y) - lado * MANOTAZO_LADO)
	if not _hecho and _t >= MANOTAZO_PEGA / _ritmo:
		_hecho = true
		_marcar_golpe()
		var cae := to_global(MANOTAZO_CAE * Vector3(lado, 1.0, 1.0))
		Salpicadura.corona(get_parent(), cae, 2.4, 2.4)
		PisoRoto.golpear(get_parent(), cae, 4.0, false)
		_aura.soltar()
		Sonidos.tocar(self, "sapo_aplasta", -3.0, 1.25)
		get_tree().call_group("camara_accion", "sacudir", 0.2)
		_alcanzar_con_la_mano()
	if _hecho and (_toca_seguir() or _t >= MANOTAZO_DURA / _ritmo):
		_terminar()


func _alcanzar_con_la_mano() -> void:
	var arana := _rival()
	if not arana or _lejos(arana) > MANOTAZO_ALCANCE or arana.global_position.y - global_position.y > MANOTAZO_ALTO:
		return
	var l := to_local(arana.global_position)
	var lado := 1.0 if _mano == "L" else -1.0
	var angulo := atan2(l.x * lado, l.z)  # positivo, para el lado de la mano; del otro lado llega apenas
	if angulo > MANOTAZO_ANGULO or angulo < -MANOTAZO_CRUZA:
		return
	var golpe := Golpe.new(MANOTAZO_DANO, 1.4, self)
	golpe.direccion = (arana.global_position - global_position).normalized()
	golpe.punto = arana.global_position + Vector3.UP * 0.8
	arana.vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)


## Un tamborazo atrás del otro, cada vez más rápido. En cada uno vuelve a apuntar.
func _redoblar(delta: float) -> void:
	var a: Dictionary = TAMBORES.golpe_tambor
	var ritmo: float = REDOBLE[mini(_numero, REDOBLE.size() - 1)]
	if _numero >= REDOBLE.size():
		if _t >= (0.9 if _combo.is_empty() else ENCADENA.redoble):
			_terminar()
		return
	if not _hecho:
		_hecho = true
		# una mano y la otra; después del primero, el golpe ya viene empezado (_t no arranca de cero)
		modelo.hacer("golpe_tambor_R" if _numero % 2 else "golpe_tambor", modelo.REPOSO, 0.12, ritmo, _t * ritmo)
	if _t < (a.pega - APUNTA_HASTA) / ritmo:
		_apuntar(delta)
	if _t >= a.pega / ritmo:
		_largar(a, 0.0)
		_aura.golpear(a.fuerza, a.ambar)
		Sonidos.tocar(self, a.sonido, 0.0, 1.0 + 0.06 * _numero)
		get_tree().call_group("camara_accion", "sacudir", 0.08)
		_ultimo_golpe = _reloj
		_numero += 1
		_hecho = false
		_t = 0.0 if _numero >= REDOBLE.size() else 0.25 / ritmo


## Cuánto lleva cargado del golpe que viene, de 0 a 1. 0 si no está por pegar con el tambor ni por saltar.
func carga() -> float:
	if ataque == "salto":
		return 0.0 if _hecho else clampf(_t * _ritmo / SALTO_AVISO, 0.0, 1.0)
	if ataque == "redoble":
		return 0.0 if _numero >= REDOBLE.size() else clampf(_t * REDOBLE[_numero] / TAMBORES.golpe_tambor.pega, 0.0, 1.0)
	if _toma(ataque) > 0.0 and not _hecho:
		return clampf(_t * _ritmo / _toma(ataque), 0.0, 1.0)
	return 0.0


## Con qué manos va a pegar en el tambor.
func manos() -> Array[String]:
	match ataque:
		"golpe_tambor", "manotazo":
			return [_mano]
		"golpe_doble", "grave", "doble":
			return ["L", "R"]
		"redoble":
			return ["R" if _numero % 2 else "L"]
	return []


func _largar(a: Dictionary, desvio: float) -> void:
	var arriba := _meta.y > 1.0
	var desde := to_global(PARCHE if arriba else TAMBOR)
	var hacia := _meta - desde
	if not arriba:
		hacia.y = 0.0
	if _plano(hacia).length() < 0.5:  # justo encima del tambor
		hacia = global_basis.z
	hacia = _para_adelante(hacia)
	var onda := OndaRecta.new()
	onda.dano = a.dano
	onda.fuerza = a.fuerza
	onda.ambar = a.ambar
	onda.eco = a.get("eco", false)  # las del golpe doble rebotan en el vidrio
	onda.autor = self
	onda.direccion = hacia.normalized().rotated(Vector3.UP, desvio)
	onda.position = desde
	get_parent().add_child(onda)


# ---- el salto

func _saltar() -> void:
	if not _hecho:
		modelo.estirado = 0.94
		var arana := _rival()  # agachado no gira: se da vuelta en el aire
		if arana:
			_meta = arana.global_position
		if _t >= SALTO_AVISO / _ritmo:
			_despegar()
		return
	var t := _t - SALTO_AVISO / _ritmo
	var s := clampf(t / _dura, 0.0, 1.0)
	if _volando:
		global_position = _en_vuelo(t)
		var va := _plano(_meta - _desde)
		if va.length() > GIRO_AIRE_DESDE:
			rotation.y = rotate_toward(rotation.y, atan2(va.x, va.y), GIRO_AIRE * get_physics_process_delta_time())
		modelo.estirado = VUELO_ESTIRADO if s < 0.8 else 1.0
		(_sombra.material_override as ShaderMaterial).set_shader_parameter("lleno", s)
		if s >= 1.0:
			_caer()
	elif t > _dura + (0.14 if _combo.is_empty() else ENCADENA.salto):
		_terminar()


func _despegar() -> void:
	_hecho = true
	_volando = true
	_desde = global_position
	if enojado and azar.randf() < erra:
		_meta = _errarle(_meta)
	_meta = _al_alcance(_meta)
	_planear_salto()
	_chocar(false)
	_sombra.global_position = _cae_en + Vector3.UP * 0.07
	_sombra.show()
	modelo.hacer("salto_vuelo", "", 0.05, _ritmo)
	Sonidos.tocar(self, "sapo_salta")


## Hasta donde llega de un salto, sin salirse de la zona donde puede caer.
func _al_alcance(lugar: Vector3) -> Vector3:
	var paso := _plano(lugar - _desde).limit_length(SALTO_LEJOS)
	var cae := _desde + Vector3(paso.x, 0, paso.y)
	cae.x = clampf(cae.x, ZONA_SALTO.position.x, ZONA_SALTO.end.x)
	cae.z = clampf(cae.z, ZONA_SALTO.position.y, ZONA_SALTO.end.y)
	return cae


## Un lugar al lado de ella donde, cayendo de verdad, no la aplasta. Si no encuentra ninguno, va derecho.
func _errarle(ella: Vector3) -> Vector3:
	var desde_angulo := azar.randf() * TAU
	var lejos := azar.randf_range(ERRA_LEJOS.x, ERRA_LEJOS.y)
	for i in 8:
		var lugar := ella + Vector3.RIGHT.rotated(Vector3.UP, desde_angulo + TAU * i / 8.0) * lejos
		var cae := _mas_cerca_donde_entra(_al_alcance(lugar))
		if _plano(cae - ella).length() > SALTO_APLASTA + 1.5:
			return lugar
	return ella


## Decide el salto entero antes de despegar, así la sombra marca desde el principio dónde cae de verdad.
## En el aire no lo frena nada: pasa por los troncos colgados, los puentes y las piedras sin caerse de golpe.
## Lo único que mira es caer donde entra: si ahí no entra, cae más corto.
func _planear_salto() -> void:
	_alto = SALTO_ALTO
	_apuntar_vuelo(_mas_cerca_donde_entra(_meta))


func _apuntar_vuelo(cae_en: Vector3) -> void:
	_cae_en = cae_en
	_meta = cae_en
	_dura = SALTO_VUELO / _ritmo


func _altura(s: float) -> float:
	return _alto * 4.0 * s * (1.0 - s)


## Dónde está a los "t" segundos de despegar: el arco entero, de donde salió a donde cae.
func _en_vuelo(t: float) -> Vector3:
	var s := clampf(t / _dura, 0.0, 1.0)
	return _desde.lerp(_meta, s) + Vector3.UP * _altura(s)


## Volviendo de a poco hacia donde despegó, el primer lugar del piso donde entra.
func _mas_cerca_donde_entra(lugar: Vector3) -> Vector3:
	lugar.y = _desde.y
	var forma := CylinderShape3D.new()
	forma.radius = LUGAR_RADIO
	forma.height = LUGAR_ALTO
	var pasos := ceili(lugar.distance_to(_desde) / 0.5)
	for i in pasos:
		var p := lugar.lerp(_desde, float(i) / pasos)
		if not _ocupado(forma, Transform3D(Basis.IDENTITY, p + Vector3.UP * LUGAR_ALTO / 2.0)):
			return p
	return _desde


func _ocupado(forma: Shape3D, donde: Transform3D, margen := 0.0, capas := CAPA_FRENA) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = donde
	q.margin = margen
	q.collision_mask = capas
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## A esa distancia del sapo y para ese lado, o girando lo menos posible, donde la araña no quede metida en una piedra.
func _lugar_para_ella(lado: Vector2, lejos: float) -> Vector2:
	var forma := CylinderShape3D.new()
	forma.radius = Arana.RADIO + 0.1
	forma.height = Arana.ALTO
	for grados: float in [0.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0, 90.0, -90.0, 180.0]:
		var d := lado.rotated(deg_to_rad(grados)) * lejos
		if not _ocupado(forma, Transform3D(Basis.IDENTITY, global_position + Vector3(d.x, 0.2 + Arana.ALTO / 2.0, d.y))):
			return d
	return lado * lejos


func _caer() -> void:
	_volando = false
	_ultimo_golpe = _reloj
	global_position = _cae_en
	_chocar(true)
	_sombra.hide()
	modelo.estirado = 0.86
	modelo.hacer("salto_cae", modelo.REPOSO, 0.03)
	Sonidos.tocar(self, "sapo_aplasta")
	get_tree().call_group("camara_accion", "sacudir", 0.45)
	_aura.caer()
	PisoRoto.golpear(get_parent(), global_position, 11.0, false)  # más ancho que él: si no, lo tapa el cuerpo
	var desviado := _hacer_lugar()
	if vida.actual <= 0.0:  # lo vencieron en el aire
		_vencido()
		return
	if _cortado:
		_cortar_ataque()
		return
	var onda := OndaRedonda.new()
	onda.autor = self
	onda.position = global_position
	onda.perdona = desviado
	get_parent().add_child(onda)


## Aplasta a la araña si quedó abajo, y la saca a donde no quede adentro del cuerpo. Devuelve si ella lo desvió.
func _hacer_lugar() -> bool:
	var arana := _rival()
	if not arana:
		return false
	var d := _plano(arana.global_position - global_position)
	# al costado que tenga más cerca; el tambor sobresale por delante
	var lado := d.normalized() if d.length() > 0.3 else _plano(global_basis.x)
	var libre := 10.0 if lado.dot(_plano(global_basis.z)) > 0.5 else 8.0
	if d.length() > libre or arana.global_position.y > 4.0:
		return false
	var desviado := false
	if vida.actual > 0.0 and not _cortado and d.length() <= SALTO_APLASTA:
		var golpe := Golpe.new(SALTO_DANO, 1.6, self)
		golpe.direccion = Vector3.DOWN
		golpe.punto = arana.global_position + Vector3.UP * 0.6
		arana.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)
		desviado = golpe.resultado == Golpe.Resultado.DESVIADO
	var sale := _lugar_para_ella(lado, libre)
	arana.global_position = global_position + Vector3(sale.x, arana.global_position.y - global_position.y, sale.y)
	return desviado


## Si la araña quedó metida adentro del cuerpo o abajo de la panza (se tiró con un dash, cayó entre las patas,
## la trajo la telaraña), la escupe enseguida para afuera, como cuando él le cae encima. Así nunca queda atrapada.
func _sacarla_de_adentro() -> void:
	var arana := _rival()
	if not arana or arana.agarrada or _volando or _agarrada or estomago.adentro or ataque == "tragar":
		return
	if not adentro_del_cuerpo(arana.global_position):
		return
	var d := _plano(arana.global_position - global_position)
	var lado := d.normalized() if d.length() > 0.3 else -_plano(global_basis.z)
	var libre := 10.0 if lado.dot(_plano(global_basis.z)) > 0.5 else 8.0  # el tambor sobresale por delante
	var sale := _lugar_para_ella(lado, libre)
	var lugar := global_position + Vector3(sale.x, 0.0, sale.y)
	lugar.y = arana.global_position.y
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	if terrario:  # adentro del vidrio
		var zona := Terrario.INTERIOR.grow(-Arana.RADIO - 0.1)
		var local := lugar - terrario.global_position
		local.x = clampf(local.x, zona.position.x, zona.end.x)
		local.z = clampf(local.z, zona.position.z, zona.end.z)
		lugar = terrario.global_position + local
	arana.telarana.cortar()
	arana.global_position = lugar
	arana.velocity = Vector3.ZERO
	Sonidos.tocar(self, "sapo_escupe", -6.0, 1.2)


## Si alguien parado ahí (los pies) queda con el cuerpo metido adentro del sapo.
func adentro_del_cuerpo(pies: Vector3) -> bool:
	var bola := SphereShape3D.new()
	bola.radius = 0.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.transform = Transform3D(Basis.IDENTITY, pies + Vector3.UP * 1.2)
	q.collision_mask = collision_layer
	for r in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if r.collider == self:
			return true
	return false


func _chocar(si: bool) -> void:
	for forma in find_children("Choque*", "CollisionShape3D", false):
		(forma as CollisionShape3D).disabled = not si


# ---- la lengua

func _lamer(delta: float) -> void:
	if not _hecho:
		if _t < LENGUA_AVISO / _ritmo - LENGUA_APUNTA_HASTA:
			_apuntar(delta)
		if _t >= LENGUA_AVISO / _ritmo:
			_hecho = true
			_marcar_golpe()
			_golpe_lengua = null
			_tirar_lengua()
		return
	_lengua.actualizar(delta, modelo.lugar_boca())
	var arana := _rival()
	if arana and _agarrada:
		_traer(arana)
	elif arana and _lengua.paso == LenguaSapo.Paso.SALIENDO:
		_probar_agarrar(arana)
	if ataque == "lengua" and _lengua.paso == LenguaSapo.Paso.GUARDADA:  # si la desviaron, ya terminó
		modelo.hacer("lengua_fin", modelo.REPOSO, 0.08)
		_terminar()


func _tirar_lengua() -> void:
	var boca: Vector3 = modelo.lugar_boca()
	var hacia := _para_adelante(_meta + Vector3.UP * 0.8 - boca)
	var hasta := boca + hacia.normalized() * minf(hacia.length() + 1.5, LENGUA_ALCANCE)
	hasta.y = maxf(hasta.y, 0.5)
	# un farol o una piedra en el medio la frena
	var q := PhysicsRayQueryParameters3D.create(boca, hasta, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	_lengua.tirar(boca, r.position if r else hasta)
	Sonidos.tocar(self, "sapo_lengua")


func _probar_agarrar(arana: Arana) -> void:
	var cuerpo := arana.global_position + Vector3.UP * 0.8
	var cerca := Geometry3D.get_closest_point_to_segment(cuerpo, _lengua.antes, _lengua.punta)
	if cuerpo.distance_to(cerca) > LENGUA_RADIO:
		return
	_golpe_lengua = Golpe.new(LENGUA_DANO, 0.8, self)
	_golpe_lengua.direccion = (cuerpo - modelo.lugar_boca()).normalized()
	_golpe_lengua.punto = cuerpo
	arana.vida.recibir(_golpe_lengua)
	Impacto.mostrar(get_parent(), _golpe_lengua)
	if _golpe_lengua.resultado == Golpe.Resultado.RECIBIDO:
		_agarrada = true
		Sonidos.tocar(self, "sapo_agarra")
	if _golpe_lengua.resultado != Golpe.Resultado.IGNORADO:
		_lengua.volver()


func _traer(arana: Arana) -> void:
	var d := _plano(_lengua.punta - global_position)
	if d.length() < LENGUA_TRAE:
		d = d.normalized() * LENGUA_TRAE
		_agarrada = false
		if _espera_tragar <= 0.0:
			_empezar_a_tragar(arana)
			return
	arana.global_position.x = global_position.x + d.x
	arana.global_position.z = global_position.z + d.y
	arana.velocity = Vector3.ZERO


## Le desviaron un golpe: no lo frena, pero con el sexto seguido pierde la postura. La lengua, además, lo deja bobo.
func al_ser_desviado(golpe: Golpe) -> void:
	if ataque == "descubierto" or _sin_postura:
		return
	var antes := al_borde()
	if postura.gastar():
		_sin_postura = true
	elif golpe == _golpe_lengua and ataque == "lengua":
		_quedar_bobo()
	if al_borde() and not antes:
		Sonidos.tocar(self, "sapo_rebota", 0.0, 0.8)


## Le entró un golpe de él, o lo frenó a medias: se cortó la seguidilla.
func _le_entro(golpe: Golpe) -> void:
	if golpe.autor == self:
		postura.reponer()


func _escucharla() -> void:
	var arana := _rival()
	if arana and arana != _oida:
		_oida = arana
		arana.vida.golpeada.connect(_le_entro)


## La lengua le rebota: cabezazo atrás, y queda mareado con la lengua colgando.
func _quedar_bobo() -> void:
	var punta := _lengua.punta
	_perder_postura()
	_rematado = true
	_t = POSTURA_ROTA - BOBO
	_bobo = true
	_lengua.colgar(punta)


func _babear(delta: float) -> void:
	var boca: Vector3 = modelo.lugar_boca()
	if _t > POSTURA_ROTA - BOBO_TRAGA:
		_lengua.despegar()
	else:
		_lengua.colgar(_lengua.punta, to_global(BOBO_CUELGA + Vector3.RIGHT * sin((_t - POSTURA_ROTA) * 5.0) * BOBO_HAMACA))
	_lengua.actualizar(delta, boca)
	if _t >= POSTURA_ROTA:
		_bobo = false
		_lengua.guardar()
		modelo.hacer("lengua_fin", modelo.REPOSO, 0.08)


## El próximo desvío le rompe la postura.
func al_borde() -> bool:
	return postura.gastada >= vida.postura() - 1.0


func _perder_postura() -> void:
	_rematado = false
	_sin_postura = false
	_cortado = false
	_bobo = false
	_lengua.guardar()
	_agarrada = false
	inflado = false
	modelo.descansar()
	modelo.hacer("postura_rota", "mareado", 0.08)
	_enderezarse(POSTURA_ROTA)
	ataque = "descubierto"
	_combo.clear()
	_t = 0.0
	Sonidos.tocar(self, "sapo_croa", 3.0, 0.8)
	get_tree().call_group("camara_accion", "sacudir", 0.25)


## Lo que pide el remate de la araña (arana/remate.gd). El lomo queda atrás de la cabeza.
func se_remata() -> bool:
	return ataque == "descubierto" and not _rematado and vida.actual > 1.0


func lomo() -> Vector3:
	return to_global(LOMO)


func ancho_remate() -> float:
	return ANCHO_REMATE


func salida_remate() -> float:
	return PI  # para atrás


func dejarse_rematar() -> void:
	_rematado = true
	_t = POSTURA_ROTA - RemateArana.TOTAL
	_enderezarse(RemateArana.TOTAL)


func _enderezarse(espera: float) -> void:
	get_tree().create_timer(espera, false).timeout.connect(func() -> void:
		if vida.actual > 0.0 and (ataque == "" or ataque == "descubierto" and _t >= POSTURA_ROTA - 0.1) and modelo.animacion.current_animation in ["mareado", "lengua_tira"]:
			modelo.descansar())


# ---- tragársela

func _empezar_a_tragar(arana: Arana) -> void:
	_lengua.guardar()
	ataque = "tragar"
	_t = 0.0
	_espera_tragar = TRAGA_CADA
	_desde = arana.global_position
	modelo.hacer("traga", modelo.REPOSO, 0.05)


## La levanta hasta la boca, y adentro. De ahí en más espera: sale cuando ella corta (_escupir).
func _tragar() -> void:
	var arana := _rival()
	if estomago.adentro:
		modelo.estirado = 1.0 + 0.05 * sin(_t * 9.0)
		return
	if not arana:
		_terminar()
		return
	var s := clampf(_t / TRAGA_SUBE, 0.0, 1.0)
	arana.global_position = _desde.lerp(modelo.lugar_boca() - global_basis.z * 0.6, s * s)
	arana.velocity = Vector3.ZERO
	if s >= 1.0:
		_quitar_ondas()
		_tapar()
		Sonidos.tocar(self, "sapo_traga")
		estomago.entrar(arana)


func _escupir() -> void:
	if not estomago.adentro:
		return
	var cae := _donde_escupirla()
	var hacia := Vector3(cae.x - global_position.x, 0, cae.z - global_position.z)
	var vuela := hacia.length() - ESCUPE_SALE.x
	hacia = hacia.normalized()
	_tapar()
	estomago.salir(global_position + hacia * ESCUPE_SALE.x + Vector3.UP * ESCUPE_SALE.y, atan2(-hacia.x, -hacia.z), self)
	var arana := _rival()
	if arana:  # en el aire se va frenando sola: sale con eso de más
		arana.agarrar()
		arana.lanzar(hacia * (vuela / ESCUPE_VUELA + Arana.FRENO_AIRE * ESCUPE_VUELA / 2.0)
			+ Vector3.UP * (Arana.GRAVEDAD * ESCUPE_VUELA / 2.0 - ESCUPE_SALE.y / ESCUPE_VUELA), self)
	Sonidos.tocar(self, "sapo_escupe")
	get_tree().call_group("camara_accion", "sacudir", 0.35)
	modelo.hacer("escupe", modelo.REPOSO, 0.05)
	_terminar(ESCUPE_ESPERA_FURIA if enojado else ESCUPE_ESPERA)
	_combo.assign(["salto"])
	var golpe := Golpe.new(TRAGA_DUELE, 2.0)
	golpe.punto = to_global(Vector3(0, 3.9, 3.6))
	vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)


## Dónde va a caer: lo más lejos y lo más de frente que se pueda, sin nada en el camino. Mejor si él puede caerle encima.
func _donde_escupirla() -> Vector3:
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	var todo := estomago.afuera()
	var piso := Rect2(todo.position.x, todo.position.z, todo.size.x, todo.size.z).grow(-3.0)
	piso.position += _plano(terrario.global_position)
	var forma := CylinderShape3D.new()
	forma.radius = Arana.RADIO + 0.3
	forma.height = Arana.ALTO
	for lados: Array in ESCUPE_LADOS:
		for zona: Rect2 in [ZONA_SALTO.grow(5.0).intersection(piso), piso]:
			for lejos: float in ESCUPE_LEJOS:
				for grados: float in lados:
					var hacia := (global_basis.z * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, deg_to_rad(grados))
					var cae := global_position + hacia * lejos
					if zona.has_point(_plano(cae)) and _vuela_libre(forma, hacia, cae):
						return cae
	var sale := _lugar_para_ella(_plano(global_basis.z), ESCUPE_SALE.x + 1.0)
	return global_position + Vector3(sale.x, 0, sale.y)


## Si por todo el arco, y donde cae, no se choca con nada.
func _vuela_libre(forma: Shape3D, hacia: Vector3, cae: Vector3) -> bool:
	var sale := global_position + hacia * ESCUPE_SALE.x + Vector3.UP * ESCUPE_SALE.y
	for i in 9:
		var t := i / 8.0 * ESCUPE_VUELA
		var p := sale.lerp(cae, i / 8.0) + Vector3.UP * Arana.GRAVEDAD * t * (ESCUPE_VUELA - t) / 2.0
		if _ocupado(forma, Transform3D(Basis.IDENTITY, p + Vector3.UP * (0.2 + Arana.ALTO / 2.0)), 0.0, 1 | 8 | CAPA_FRENA):
			return false
	return true


## Un pantallazo oscuro que se va enseguida: disimula el cambio de lugar.
func _tapar() -> void:
	_telon.modulate.a = 1.0
	create_tween().tween_property(_telon, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)


func _armar_telon() -> void:
	var capa := CanvasLayer.new()
	capa.layer = -1
	_telon.color = Color("2a0d18")
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telon.modulate.a = 0.0
	capa.add_child(_telon)
	add_child(capa)


# ---- inflarse

func _inflar() -> void:
	modelo.inflado = 1.0
	inflado = _t >= INFLAR_AVISO and _t < INFLAR_AVISO + INFLAR_AGUANTA
	# la burbuja crece mientras se llena, aguanta, y se va aclarando: cuando ya no está, se le puede pegar
	var b := _burbuja.material_override as ShaderMaterial
	b.set_shader_parameter("fuerza", clampf(_t / INFLAR_AVISO, 0.0, 1.0) * smoothstep(0.0, 0.5, INFLAR_AVISO + INFLAR_AGUANTA - _t))
	modelo.alarma = float(_t < INFLAR_AVISO + INFLAR_AGUANTA)
	if not _hecho:
		_hecho = true
		_espera_inflar = INFLAR_CADA
		_hartos.clear()
		Sonidos.tocar(self, "sapo_infla", 4.0)
	if _t >= INFLAR_AVISO + INFLAR_AGUANTA:
		modelo.inflado = 0.0
		modelo.hacer("desinflar")
		Sonidos.tocar(self, "sapo_desinfla")
		_terminar()


## Inflado, el corte rebota: a él no le hace nada y le vuelve a quien pegó.
func _defender(golpe: Golpe) -> Golpe.Resultado:
	if not golpe.autor is Arana:
		return Golpe.Resultado.RECIBIDO
	if presentandose:
		golpe.suena_desviado = "sapo_rebota"
		return Golpe.Resultado.DESVIADO
	if inflado and golpe.fuerza >= PINCHA_DESDE:
		_pinchar.call_deferred()
		golpe.debil = true
	elif inflado:
		golpe.suena_desviado = "sapo_rebota"
		_rebotar.call_deferred(golpe.autor, minf(golpe.dano * REBOTE_PARTE, REBOTE_TOPE))
		return Golpe.Resultado.DESVIADO
	if not golpe.de_lejos and en_la_piedra(golpe.punto):  # la katana contra la piedra entra poco
		golpe.dano *= PIEDRA_DANO
		golpe.suena = "sapo_piedra"
		golpe.duro = true
		_frenar_katana.call_deferred(golpe.autor)
	return Golpe.Resultado.RECIBIDO


## La katana pica en la piedra, y el envión le vuelve a ella.
func _frenar_katana(arana: Arana) -> void:
	var d := arana.global_position - global_position
	arana.velocity += Vector3(d.x, 0, d.z).normalized() * PIEDRA_EMPUJA


## Le reventaron la panza inflada: larga todo el aire, sale para atrás y queda mareado.
func _pinchar() -> void:
	if ataque != "inflar" or vida.actual <= 0.0:
		return
	_perder_postura()
	_rematado = true
	_t = POSTURA_ROTA - PINCHADO
	_enderezarse(PINCHADO)
	_desde = global_position
	var hasta := _desde - global_basis.z * PINCHADO_LEJOS
	hasta.x = clampf(hasta.x, ZONA_SALTO.position.x, ZONA_SALTO.end.x)
	hasta.z = clampf(hasta.z, ZONA_SALTO.position.y, ZONA_SALTO.end.y)
	_meta = _mas_cerca_donde_entra(hasta)
	_despedido = true
	Salpicadura.corona(get_parent(), to_global(TAMBOR), 3.0, 3.0)
	Sonidos.tocar(self, "sapo_desinfla", 4.0, 1.5)


func _salir_despedido() -> void:
	var s := clampf((_t - (POSTURA_ROTA - PINCHADO)) / PINCHADO_VUELA, 0.0, 1.0)
	global_position = _desde.lerp(_meta, ease(s, 0.5)) + Vector3.UP * PINCHADO_ALTO * 4.0 * s * (1.0 - s)
	if s >= 1.0:
		_despedido = false
		Sonidos.tocar(self, "sapo_aplasta", -4.0, 1.2)
		get_tree().call_group("camara_accion", "sacudir", 0.2)


## Si ese punto (en el mundo) cae en el costado de piedra: el izquierdo, del hombro a la pata.
## Un golpe sin punto (en cero) no dice dónde pegó: cuenta como que no.
func en_la_piedra(punto: Vector3) -> bool:
	return punto != Vector3.ZERO and to_local(punto).x > PIEDRA_DESDE


func _rebotar(arana: Arana, dano: float) -> void:
	modelo.temblar()
	var golpe := Golpe.new(dano, 1.6, self)
	golpe.desviable = false
	golpe.direccion = (arana.global_position - global_position).normalized()
	golpe.punto = arana.global_position + Vector3.UP * 0.8
	arana.vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)


# ---- enojarse

func _al_golpear(golpe: Golpe) -> void:
	if not golpe.duro:  # la piedra ni se mueve
		modelo.encajar()
	if golpe.clava:
		modelo.temblar()
		Sonidos.tocar(self, "sapo_croa", 4.0, 0.65)
	_hartos.append(_reloj)
	if _hartos.size() > HARTO_GOLPES:
		_hartos.pop_front()
	if not enojado and vida.actual > 0.0 and vida.actual <= vida.maxima * FURIA_DESDE:
		enojado = true
		modelo.enojarse()
		get_tree().call_group("camara_accion", "sacudir", 0.3)
		if ataque == "":
			_rugir()
		else:
			_por_rugir = true
			Sonidos.tocar(self, "sapo_croa", 3.0, 1.2)
	if golpe.postura > 0.0 and ataque != "descubierto" and not _sin_postura and postura.apurar(golpe.postura):
		Sonidos.tocar(self, "sapo_rebota", 0.0, 0.8)
	if golpe.corta:
		_cortar_ataque()


## El Vendaval lo puede correr: en el piso, y sin tenerla en la boca.
func se_corre() -> bool:
	return ataque in ["", "descubierto"] and not _volando and not _despedido and vida.actual > 0.0


## Le entró un cargado especial en medio de un ataque: lo suelta y queda mareado un momento. Si estaba saltando, cae sin
## aplastar ni largar la ola. Con ella ya en la boca no hay nada que cortar.
func _cortar_ataque() -> void:
	if ataque in ["", "descubierto", "tragar"] or _sin_postura or vida.actual <= 0.0:
		return
	if _volando:
		_cortado = true
		Sonidos.tocar(self, "sapo_croa", 3.0, 0.8)
		return
	_perder_postura()
	modelo.estirado = 1.0
	_rematado = true
	_t = POSTURA_ROTA - Golpe.CORTA_DURA
	_enderezarse(Golpe.CORTA_DURA)


func _rugir() -> void:
	_por_rugir = false
	_descanso = maxf(_descanso, RUGIDO)
	modelo.hacer("furia")
	Sonidos.tocar(self, "sapo_furia")  # con la boca abierta, no antes
	_llamar_lluvia()


## La segunda fase: croa, toca el tambor y se larga a llover.
func _llamar_lluvia() -> void:
	if lluvia.activa:
		return
	var pasos := create_tween()
	pasos.tween_callback(Sonidos.tocar.bind(self, "sapo_croa", 4.0, 0.8)).set_delay(LLUVIA_CROA)
	pasos.tween_callback(func() -> void:
		if vida.actual <= 0.0:
			return
		Sonidos.tocar(self, "sapo_tambor_doble", 2.0, 0.85)
		_aura.golpear(1.2, true)
		get_tree().call_group("camara_accion", "sacudir", 0.25)).set_delay(LLUVIA_TAMBOR - LLUVIA_CROA)
	pasos.tween_callback(func() -> void:
		if vida.actual > 0.0:
			lluvia.empezar()).set_delay(LLUVIA_EMPIEZA - LLUVIA_TAMBOR)


func _rapidez() -> float:
	return FURIA_RAPIDEZ if enojado else 1.0


# ---- lo demás

## Mientras descansa la sigue con la cabeza. Si ella cae, le hace una reverencia.
func _mirarla() -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if arana and arana.vida.actual <= 0.0 and ataque == "" and not _la_vencio:
		_la_vencio = true
		modelo.mirar_a = Vector3.INF
		modelo.hacer("reverencia", modelo.REPOSO, 0.4, 0.7)
		return
	if _la_vencio:
		return
	modelo.mirar_a = arana.global_position + Vector3.UP if arana and ataque == "" and not estomago.adentro else Vector3.INF


func _rival() -> Arana:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	return arana if arana and arana.vida.actual > 0.0 else null


func _quitar_ondas() -> void:
	for onda in get_parent().get_children():
		if onda is OndaRecta or onda is OndaRedonda:
			onda.queue_free()


func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _apuntar(delta: float) -> void:
	var arana := _rival()
	if arana:
		_meta = arana.global_position
		_girar(delta, _meta)


## Gira hacia un lugar y devuelve cuánto le falta. Con la araña encima no gira.
func _girar(delta: float, hacia: Vector3) -> float:
	var d := _plano(hacia - global_position)
	if d.length() < 1.0:
		return 0.0
	return _rotar(delta, atan2(d.x, d.y))


## Gira de a pasos hasta quedar mirando a ese ángulo. Devuelve cuánto le falta.
func _rotar(delta: float, angulo: float) -> float:
	var falta := angle_difference(rotation.y, angulo)
	if absf(falta) > (0.02 if modelo.pisando() else 0.12):  # por tan poco no levanta una pata
		modelo.gira = signf(falta)
		rotation.y = rotate_toward(rotation.y, angulo, GIRO * modelo.empuje() * delta)
	return absf(angle_difference(rotation.y, angulo))


## Esa dirección, pero torcida como mucho TUERCE respecto de para dónde está parado.
func _para_adelante(hacia: Vector3) -> Vector3:
	var torcido := angle_difference(rotation.y, atan2(hacia.x, hacia.z))
	return hacia.rotated(Vector3.UP, clampf(torcido, -TUERCE, TUERCE) - torcido)


## La burbuja colorada de cuando está inflado: mientras se ve, los cortes rebotan.
func _armar_burbuja() -> void:
	var bola := SphereMesh.new()
	bola.radius = 7.4
	bola.height = 14.0
	_burbuja.mesh = bola
	_burbuja.position = Vector3(0, 4.2, 1.2)
	var m := ShaderMaterial.new()
	m.shader = preload("res://jefes/sapo/burbuja.gdshader")
	_burbuja.material_override = m
	_burbuja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burbuja.hide()
	add_child(_burbuja)


func _armar_sombra() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * SALTO_APLASTA * 2.0
	_sombra.mesh = plano
	var m := ShaderMaterial.new()
	m.shader = preload("res://jefes/sapo/sombra_salto.gdshader")
	_sombra.material_override = m
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra.top_level = true
	_sombra.hide()
	add_child(_sombra)


## Vencido no ataca más, no recibe golpes ni atrae los cortes, y sus ondas desaparecen.
## Si lo vencen en el aire, primero termina de caer.
func _vencido() -> void:
	if presentandose:
		_saludo.kill()
		_listo(0.0)
	_quitar_ondas()
	lluvia.parar()
	inflado = false
	if _despedido:
		_despedido = false
		global_position.y = _desde.y
	for zona: ZonaGolpeable in $Zonas.get_children():
		zona.collision_layer = 0
		zona.remove_from_group("objetivos")
	if _volando:
		return
	ataque = ""
	Sonidos.tocar(self, "sapo_muerte")
	_lengua.guardar()
	modelo.meditar()
	if con_despedida and not adios:
		modelo.lengua_afuera = false
		adios = MuerteSapo.new()
		add_child(adios)
		adios.empezar(self)


## Lo que se crea recién en medio de la pelea, para prepararlo de entrada (estilo/precarga.gd). Solo se dibuja.
func precargar(en: Node3D) -> void:
	var redonda := OndaRedonda.new()
	redonda.autor = self
	en.add_child(redonda)
	for ambar: bool in [false, true]:
		var recta := OndaRecta.new()
		recta.ambar = ambar
		recta.autor = self
		en.add_child(recta)
		Salpicadura.corona(en, Vector3.ZERO, 2.0, 2.0, ambar)
		Salpicadura.ola(en, Transform3D.IDENTITY, ambar)
