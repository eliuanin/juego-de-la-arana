extends CharacterBody3D
## Comportamiento del escorpión: sigue a la araña, elige ataques, recibe golpes y muere.
## Lo que se ve está en modelo_escorpion.gd; los números de los ataques, en ataques_escorpion.gd.

signal murio

## Jugando muere a su manera (muerte_escorpion.gd); lo prende pelea.gd. En una prueba cae donde está.
var con_despedida := false
var adios: MuerteEscorpion
var _ultima_cria := Vector3.INF     # dónde cayó la última que le mataron
signal ataco(nombre: String)
signal empezo_patron(nombre: String)
## Salió de la cueva y se alza: acá va su nombre.
signal se_presento

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")
const Destello := preload("res://jefes/escorpion/destello.gd")
const FuerzaAtaque := preload("res://jefes/escorpion/fuerza_ataque.gd")
const Veneno := preload("res://jefes/escorpion/veneno_escorpion.gd")
const ColasLatigo := preload("res://jefes/escorpion/colas_latigo.gd")
const Cria := preload("res://jefes/escorpion/cria_escorpion.gd")
const Entrada := preload("res://jefes/escorpion/entrada_escorpion.gd")
## Qué suena cuando sale cada golpe (ver sonido/sonidos.gd).
const DE_COLA := ["coletazo", "barrida", "vuelta"]
const SUENA := {"pinzazo": "escorpion_pinza", "zurdazo": "escorpion_pinza", "codazo_L": "escorpion_pinza", "codazo_R": "escorpion_pinza", "tenaza": "escorpion_tenaza", "aguijonazo": "escorpion_cola", "coletazo": "escorpion_cola"}

const TAMANO := Ataques.TAMANO
## Cuánto más abajo que las puntas de las pinzas queda el centro de la araña agarrada.
const AGARRE_BAJO := 0.9

enum Estado { REPOSO, SIGUIENDO, GOLPEADO, ATACANDO, DESVIADO, MUERTO, ENTERRANDO, ESCUPIENDO, LATIGANDO, AMENAZANDO, AIRE, CUBIERTO, AGARRANDO, ENTRANDO, EMPUJANDO }
## Dónde le entra la katana del remate, y cuánto más lejos le llega la araña por lo grande que es.
const LOMO := Vector3(0.0, 1.35, 0.1)
const ANCHO_REMATE := 2.0
## Hasta qué distancia de su centro alcanza la tenaza, para saber si el dash la pasó de verdad.
const TENAZA_LLEGA := 6.5
const AGUIJON_LLEGA := 11.5

@export var objetivo: Node3D
@export var velocidad := 3.4
## Si la araña está más lejos que "lejos", corre.
@export var velocidad_correr := 5.0
@export var lejos_para_correr := Ataques.ARANA + 5.0 * TAMANO
## Cuánto gira por segundo, en radianes.
@export var giro := 3.4
## Distancias entre centros: a la primera frena, pasada la segunda vuelve a seguir.
@export var distancia_frenar := Ataques.ARANA + 3.8 * TAMANO
@export var distancia_seguir := Ataques.ARANA + 4.2 * TAMANO
@export var ataca := true
## Los ataques que usa. Una fase nueva puede cambiar esta lista.
@export var ataques: Array[String] = ["pinzazo", "zurdazo", "aguijonazo", "tenaza", "coletazo", "barrida", "vuelta", "embestida", "codazo_L", "codazo_R"]

## Contorno del modelo visto de arriba (x, z), en su tamaño original, para no meter pinzas ni cola en el vidrio.
const CONTORNO: Array[Vector2] = [
	Vector2(-1.3, 3.85), Vector2(-1.7, 2.9), Vector2(1.3, 3.6), Vector2(1.6, 2.7), Vector2(-1.9, 2.2), Vector2(1.9, 2.2),
	Vector2(-2.3, 0.0), Vector2(2.3, 0.0), Vector2(-2.1, -1.5), Vector2(2.1, -1.5), Vector2(-0.6, -4.4), Vector2(0.6, -4.4)]  # atrás: la cola larga
const MARGEN := 0.1
## A la araña y a otros bichos los empuja; lo del escenario lo rodea (Arena.CAPA_JEFE).
const CAPAS_ESTORBO := 2 | 8 | CAPA_ESCENARIO
const CAPA_ESCENARIO := 32
## Todo lo que le corta el paso menos la araña.
const SIN_ARANA := CAPAS_ESTORBO & ~2
## Más arriba que esto la araña está fuera de alcance. Saltando desde el piso no llega.
const ALTO_FUERA := 2.8
## Qué tan rápido recula mientras avisa, si tiene a la araña demasiado cerca para ese ataque.
const RECULA := 4.0
## Cuánto se le vencen las patas cuando le desvían un golpe: baja a donde llega la katana de la araña.
const SE_VENCE := 0.6 * TAMANO
## Las pausas que le dejaban un hueco gratis a la araña: alzarse a amenazar (al verla, cuando ella
## trepa y al rugir después de cambiar de fase) y quedarse quieto tomando aire. DrSaper las sacó porque
## lo hacían muy fácil; con esto en true vuelven.
const CON_PAUSAS := false
## Tomando aire, la animación de reposo va así de lenta.
const AIRE_RITMO := 0.55
## Cuando baja, le da este respiro antes de atacar.
const AL_BAJAR := 0.5
## Si la araña está trepada justo encima, se aleja hasta que su aguijón quede así de lejos de ella
## (de costado), para poder escupirle en globo.
const ALEJARSE_DE_ARRIBA := 6.5

var estado := Estado.REPOSO

## Tres fases. A dos tercios de la vida pasa a la segunda: se le cae el sombrero, la araña le corta la
## pinza derecha (que le vuelve a crecer más grande), se apura y suma la cola enterrada. El aguijón sale
## del piso debajo de la araña, con una grieta de aviso que dura siempre lo mismo. Pegada a una pared o al
## techo no la alcanza. A un tercio pasa a la tercera: la cola se le parte, del muñón le brotan dos colas
## finas que pegan como látigos, y le bajan crías del lomo.
## La araña se puede adelantar: si le pega bastante a la pinza derecha en la primera, o a la cola en la segunda, se la corta
## ella (_lastimar_parte). Pasa de fase en ese momento y queda abierto un rato, cosa que no pasa si se le caen por la vida.
const FASE2_DESDE := 0.66
const FASE3_DESDE := 0.33
const FASE2_RAPIDEZ := 1.15        # camina y gira un 15% más rápido
const FASE3_RAPIDEZ := 1.12        # y en la tercera, otro 12%
## Por fase: cada cuánto se deja encoger por un corte (por ENTRE_REACCIONES). En la tercera ya no se encoge.
const REACCION_FASE := [1.0, 2.0, 1000.0]
## Cuánto daño aguanta cada parte antes de que se la corten, por fase, y qué zonas cuentan. A la mitad chorrea y cruje.
const PARTE_AGUANTA := [90.0, 80.0]
const PARTE_ZONAS := [["zona_pinza_R", "zona_antebrazo_R"], ["zona_cola1", "zona_cola2", "zona_cola3", "zona_cola4", "zona_cola5", "zona_aguijon"]]
## Cuánto queda abierto cuando se la cortan. No alcanza para el remate del lomo.
const PARTE_ABRE := 2.8
## Al cambiar de fase se queda sacudido este tiempo (y se le puede pegar).
const CAMBIO_FASE := 1.3

## Veneno: escupe chorros en arco (como los escorpiones escupidores de verdad). Es lo que la baja de las
## paredes: si la araña se queda trepada, le escupe. También a veces si está lejos. Son
## siempre tres, en abanico; en la tercera fase salen de las dos colas.
const VENENO_DANO := 12.0
const VENENO_AVISO := 0.55
const VENENO_ENTRE := 0.14
const VENENO_POSE := 21.0          # en este cuadro de la animación "escupir" se queda apuntando
const VENENO_ARRIBA := 0.9         # la araña trepada este tiempo: le escupe
const VENENO_CADA := 4.0
const VENENO_LEJOS := Ataques.ARANA + 7.0 * TAMANO
const VENENO_PROBABILIDAD := 0.35
const VENENO_CUANTOS := 3
const VENENO_VELOCIDAD := 22.0
## La pinza nueva tarda esto en crecer entera, y queda así de grande.
const PINZA_CRECE := 7.0
const PINZA_NUEVA := 1.3
## Latigazos de la tercera fase: aviso (la cola se alza), y el tiempo entre un latigazo y el siguiente.
const LATIGO_AVISO := 0.5
const LATIGO_ENTRE := 0.32
const LATIGO_DANO := 16.0
## El último va al ras del piso y no se desvía: se salta. Avisa más, con la cola tendida a un costado.
const LATIGO_RAS_ESPERA := 0.45
const LATIGO_RAS_DANO := 20.0
const LATIGO_RAS_ALTO := 1.0  # saltando más arriba que esto, le pasa por abajo
const LATIGO_ALCANCE := Ataques.ARANA + 7.5 * TAMANO
## Personalidad. La amenaza: se alza sobre las patas de atrás, levanta las pinzas y las hace chasquear,
## y la cola tiembla. La hace al verla por primera vez, después de cada cambio de fase, a veces cuando
## le acaba de pegar, y mientras ella se queda trepada. Mientras amenaza no ataca: es un respiro.
## Además, quieto o caminando respira, chasquea las pinzas de vez en cuando y el aguijón tiembla.
const AMENAZA_DURA := 1.7
const AMENAZA_VE := 14.0 * TAMANO  # a esta distancia la ve por primera vez
const AMENAZA_ARRIBA := 5.0        # trepada, la amenaza cada tanto entre escupida y escupida
const CHASQUIDO_CADA := Vector2(2.5, 5.0)
## Crías: bajan de a tantas. Cuando mueren todas se enfurece, y las que siguen bajan recién a este rato.
const CRIAS_AL_EMPEZAR := 3
const CRIAS_CADA := 25.0
const ENTERRAR_PROBABILIDAD := 0.3
const ENTERRAR_CADA := 7.0         # como mucho una vez cada tantos segundos
const ENTERRAR_DESDE := Ataques.ARANA + 2.0 * TAMANO        # la araña tiene que estar al menos así de lejos
## Tiempos de la cola enterrada, desde que empieza: baja la cola, aviso (grieta), sale el aguijón,
## se queda clavado y queda trabado (ahí se le puede pegar), y vuelve.
const ENTERRAR_BAJA := 0.35
const ENTERRAR_AVISO := 0.65
const ENTERRAR_SALE := 0.12
const ENTERRAR_ARRIBA := 0.35
const ENTERRAR_TRABADO := 1.1
const ENTERRAR_VUELVE := 0.35
const ENTERRAR_DANO := 24.0
## Si se la esquivan a último momento, este rato más que lo de siempre: la araña está lejos y tiene que llegar.
const ENTERRAR_ABRE := 0.6
const ENTERRAR_RADIO := 1.8
const ENTERRAR_ATRAS := 8.0 * TAMANO  # lo que ocupa la cola estirada atrás
const ENTERRAR_ALTO := 3.2 * TAMANO
## Cuánto espera sin poder avanzar antes de salir del rincón, y cuánto camina hacia el centro.
const ATASCADO := 0.8
const SALE_DURA := 1.0
var fase := 1
var _dano_parte := 0.0         # lo que lleva recibido la parte que se le puede cortar en esta fase
var _t_enterrar := 0.0
var _espera_enterrar := 0.0
var _donde_sale := Vector3.ZERO
var _pego_enterrado := false
var _grieta: MeshInstance3D
var _pua: MeshInstance3D
var _t_arriba := 0.0
var _espera_veneno := 2.0
var _t_accion := 0.0
var _hechos := 0               # chorros o latigazos ya largados
var _alzados := 0
var _cuantos := 0
var _t_pinza := -1.0
var _espera_crias := 0.0
var colas: Node3D
var _t_amenaza := 0.0
var _entrada: Entrada
var _presentandose := false    # recién salido, alzándose: todavía no se le puede pegar
var _vio := false
var _rugir := false
var _espera_amenaza := 0.0
var _pego := false             # el último ataque le pegó
var _t_vida := 0.0
var _proximo_chasquido := 2.0
var _chasquido := -1.0
var crias: Array[Node3D] = []

@onready var vida: Vida = $Vida
@onready var postura := Postura.new(vida)
@onready var modelo := $Modelo
@onready var _formas: Array[CollisionShape3D] = [$ChoqueCuerpo, $ChoquePinzas]

## Un choque por cada tramo de abajo de la cola, para que no se la pueda atravesar. No están en _formas: a la
## hora de caminar o girar no lo traban, la cola empuja a la araña. La punta, bien arriba, recibe cortes pero
## no frena: si no, no se le podría pasar por encima ni caerle clavando.
const TRAMOS_SOLIDOS := 3
var _rodeo := 1.0  # para qué lado le está dando la vuelta a algo
var _cola_solida: Array[CollisionShape3D] = []
var _cola_honda: Array[CapsuleShape3D] = []  # lo mismo, más finito: ver _mover_cola_solida()
var _terrario: Terrario
var _arana: Node3D            # la que tira las telas, aunque deje de ser el objetivo
var _rapidez := 0.0
var _ancla := Transform3D.IDENTITY  # dónde estaba la última vez que avanzó o giró
var _t_atascado := 0.0
var _t_salir := 0.0
var _t_golpe := 0.0
var _sin_reaccion := 0.0      # cuánto falta para que un corte lo vuelva a encoger

var ataque := ""              # el que está haciendo
var cuadro := 0.0             # por dónde va la animación del ataque
var azar := RandomNumberGenerator.new()
var _pausa := 1.2
var patron := ""              # el que está haciendo; vacío si es un golpe suelto
var _pasos: Array = []        # los golpes del patrón, en orden
var _paso := 0                # por cuál va
var _ultimo := ""
var _recientes: Array[String] = []  # los últimos patrones distintos, para no repetirlos
var _repetidos := 0
var _toca_aire := false       # cambió de fase: después de rugir toma aire
var _t_aire := 0.0            # cuánto le falta quieto
var _cortes_aire := 0         # cuántos cortes recibió mientras tomaba aire
var _arriba := false          # la araña está trepada: la espera cerca
var _pegando := false
var _giro_total := 0.0        # lo que tiene que girar con "vuelta", y lo que lleva
var _giro_hecho := 0.0
var _giro_lado := 1.0
var _perdido := false         # el golpe dio contra algo que la tapaba
var _hartos: Array[float] = []  # cuándo le entraron los últimos cortes
var _se_cubre := false          # está harto: se cubre en cuanto puede
var _espera_cubrir := 0.0
var _t_cubierto := 0.0          # cuánto le queda cubierto
var _t_agarre := 0.0
var _levanta := 0.0             # de 0 a 1: los gestos de levantar a la araña y de cruzar las pinzas
var _cruza := 0.0
var _rematado := false           # ya le clavaron la katana en este descuido
var _agarrada: Arana            # a quién tiene en las pinzas
var _agarrada_de := Vector3.ZERO
var _t_empuje := 0.0
var _espera_empuje := 0.0
var _embiste := false           # el empujón es la embestida: viene corriendo de lejos
var _t_embiste := 0.0           # cuánto le queda de carrera
var _espera_embestida := 3.0
var _empujo := false            # ya largó el empujón, le haya pegado o no
var _empuje_entro := false
var _sacude := false            # es el de darse vuelta: pega para todos lados
var _t_trabado := 0.0           # cuánto hace que quiere atacar y ella no lo deja girar
var _t_desviado := 0.0
var _clavada := false           # quedó abierto porque la cola se le clavó en la arena: tironea en vez de tambalear
var _solo_f := 0                # cuántos golpes seguidos le contestaron desviándolos
var _codo := 0.0                # el gesto del codazo: 1 abre el brazo izquierdo, -1 el derecho
var _toco_giro := false         # al costado la última vez giró con la cola: ahora toca el codazo
var _amaga := false             # este segundo coletazo es de los que amagan
var _amagado := 0.0
var _colas_hechas := 0
var _dolida := -1.0             # le tocaron la pinza tierna: cuánto falta para que conteste
var _espera_dolida := 0.0
var _dano_tierna := 0.0
var _furia := false
var _enfurece := false          # le mataron la última cría: en cuanto puede, arranca
var _furia_contestados := 0
var _filos: Array[Filo] = []
var _destellos: Array[MeshInstance3D] = []
var _fuerza: MeshInstance3D    # el dibujo de la carga y del golpe contra la arena


func _ready() -> void:
	modelo.crear_zonas(vida)
	vida.golpeada.connect(_al_golpear)
	vida.defensa = _defender
	vida.agotada.connect(_morir)
	for i in 5:
		var filo := Filo.new()
		filo.no_toca = &"crias_escorpion"
		add_child(filo)
		filo.impacto.connect(_al_tocar)
		_filos.append(filo)
	for i in 2:
		_destellos.append(Destello.new())
		add_child(_destellos[i])
	_fuerza = FuerzaAtaque.new()
	add_child(_fuerza)
	for i in TRAMOS_SOLIDOS:
		var medida: Vector2 = modelo.medida_cola(i)
		var tramo := CapsuleShape3D.new()
		tramo.radius = medida.x
		tramo.height = maxf(medida.y + medida.x, medida.x * 2.0)
		var choque := CollisionShape3D.new()
		choque.name = "Choque_" + modelo.COLA[i]
		choque.shape = tramo
		choque.disabled = true
		add_child(choque)
		_cola_solida.append(choque)
		var honda := tramo.duplicate() as CapsuleShape3D
		honda.radius *= 0.8
		_cola_honda.append(honda)
	vida.suena = "golpe_caparazon"
	_preparar.call_deferred()


func _preparar() -> void:
	_terrario = get_tree().get_first_node_in_group("terrario") as Terrario
	if _terrario:
		var dentro := Terrario.INTERIOR
		dentro.position += _terrario.global_position
		modelo.limites = dentro.grow(-0.2)
	if objetivo and objetivo.get("telarana") is TelaranaArana:
		_arana = objetivo
		_arana.telarana.pegada.connect(_al_pegar_tela)
	modelo.apoyar()


## Lo pone en un lugar, parado, mirando hacia un ángulo.
func colocar(lugar: Vector3, angulo := 0.0) -> void:
	_cortar_entrada()
	rotation.y = angulo
	global_position = _adentro(lugar, angulo)
	modelo.apoyar()
	if estado != Estado.MUERTO:
		_soltar_ataque()
		postura.reponer()
		_soltar_agarrada(Vector3.ZERO)
		_se_cubre = false
		_hartos.clear()
		estado = Estado.REPOSO
		_pausa = Ataques.DESCANSO[fase - 1]


func _physics_process(delta: float) -> void:
	if adios:
		_crecer_pinza(delta)
		adios.pasar(delta)
		return
	var ritmo := 1.0
	_sin_reaccion -= delta
	postura.actualizar(delta)
	_espera_enterrar -= delta
	_espera_veneno -= delta
	_espera_amenaza -= delta
	_espera_cubrir -= delta
	_espera_empuje -= delta
	_espera_embestida -= delta
	_espera_dolida -= delta
	_dolida = maxf(_dolida - delta, 0.0) if _dolida >= 0.0 else -1.0
	modelo.tierna_late = move_toward(modelo.tierna_late, float(_tiene_tierna()), delta)
	_crecer_pinza(delta)
	_cuidar_crias(delta)
	match estado:
		Estado.REPOSO, Estado.SIGUIENDO:
			_pausa -= delta
			_arriba = _esta_arriba()
			_t_arriba = _t_arriba + delta if _arriba else 0.0
			if _arriba:
				_pausa = maxf(_pausa, AL_BAJAR)
			_acomodar_pinzas(delta)
			if _arriba:  # esperándola abajo no se arrima tanto a las paredes
				global_position = _adentro(global_position, rotation.y)
			if _enfurece and _hay_a_quien() and not _arriba:
				_empezar_furia()
			elif _dolida == 0.0 and _contestar_dolido():
				ritmo = _atacar(delta)
			elif _se_cubre and _empezar_cubierto():
				pass
			elif _quiere_amenazar():
				_empezar_amenaza()
			elif _quiere_escupir():
				_empezar_escupir()
			elif _pausa <= 0.0 and _quiere_enterrar():
				_empezar_enterrar()
			elif _pausa <= 0.0 and _la_tiene_pegada(delta):
				if _sacude:
					_empezar_sacudida()
				else:
					_empezar_empujon()
			elif _contesta_con_la_cola():
				ritmo = _atacar(delta)
			elif _pausa <= 0.0 and _elegir():
				ritmo = _atacar(delta) if ataque else 1.0  # los látigos arrancan solos
			else:
				ritmo = _seguir(delta)
		Estado.GOLPEADO:
			_rapidez = 0.0
			_pausa -= delta
			_t_golpe -= delta
			if _t_golpe <= 0.0:
				estado = Estado.REPOSO
				if _rugir:  # se repuso del cambio de fase: amenaza
					_rugir = false
					_empezar_amenaza()
		Estado.ATACANDO:
			ritmo = _atacar(delta)
		Estado.DESVIADO:
			ritmo = _tambalear(delta)
		Estado.ENTERRANDO:
			_rapidez = 0.0
			_enterrar(delta)
		Estado.ESCUPIENDO:
			_rapidez = 0.0
			ritmo = _escupir(delta)
		Estado.LATIGANDO:
			_rapidez = 0.0
			ritmo = _latiguear(delta)
		Estado.AIRE:
			_rapidez = 0.0
			ritmo = AIRE_RITMO
			_t_aire -= delta
			if _t_aire <= 0.0:
				estado = Estado.REPOSO
				_pausa = Ataques.DESCANSO_DESVIADO
		Estado.AMENAZANDO:
			_rapidez = 0.0
			_amenazar(delta)
		Estado.CUBIERTO:
			_rapidez = 0.0
			ritmo = _cubrirse(delta)
		Estado.EMPUJANDO:
			_rapidez = 0.0
			ritmo = _empujar(delta)
		Estado.AGARRANDO:
			_rapidez = 0.0
			ritmo = _agarrar(delta)
		Estado.ENTRANDO:
			ritmo = _entrar(delta)
	if estado != Estado.ENTRANDO:
		modelo.cola_tendida = move_toward(modelo.cola_tendida, 0.0, delta / Entrada.COLA_TARDA)
	_gesticular(delta)
	position.y = lerpf(position.y, _altura_del_suelo(), 1.0 - exp(-10.0 * delta))
	var vencido := SE_VENCE if estado in [Estado.DESVIADO, Estado.AIRE] else 0.0
	modelo.position.y = lerpf(modelo.position.y, -vencido, 1.0 - exp(-9.0 * delta))
	var agacha: bool = estado in [Estado.REPOSO, Estado.SIGUIENDO, Estado.GOLPEADO, Estado.AIRE] and modelo.techo_bajo()
	modelo.cola_corta = move_toward(modelo.cola_corta, float(ataque in ["barrida", "vuelta"]), delta * 5.0)
	modelo.cola_baja = move_toward(modelo.cola_baja, 1.0 if agacha else 0.0, delta * (2.5 if agacha else 6.0))
	modelo.actualizar(delta, ritmo, estado != Estado.MUERTO)
	_mover_cola_solida()
	_mover_armas()
	_llevar_agarrada()
	_fuerza.actualizar(delta, ataque if estado == Estado.ATACANDO else "", cuadro, Ataques.LISTA.get(ataque, {}), _filos)
	_mover_colas(delta)
	_avisar()


# ---- la entrada

## Sale de la cueva (ver entrada_escorpion.gd). corta: cuando se empieza de nuevo.
func entrar(corta := false) -> void:
	estado = Estado.ENTRANDO
	_presentandose = true
	_entrada = Entrada.new()
	add_child(_entrada)
	_entrada.empezar(self, corta)
	modelo.reproducir("reposo", 0.0)
	modelo.apoyar()


func _entrar(delta: float) -> float:
	var antes := global_position.z
	var sigue := _entrada.pasar(delta)
	_apartar_arana()
	if not sigue:
		var corta := _entrada.corta
		_soltar_entrada()
		_vio = true
		se_presento.emit()
		if corta:
			_termino_de_entrar()
			_descansar()
		else:
			_fuerza._golpear(global_position + Vector3(0, 0, 3.0 * TAMANO), 1.0)
			Sonidos.tocar(self, "escorpion_chillido", 3.0, 0.88)
			_empezar_amenaza()
		return 1.0
	var rapidez := (global_position.z - antes) / delta
	if rapidez < 0.2:
		modelo.reproducir("reposo", 0.3)
		return 1.0
	modelo.reproducir("caminar")
	return clampf(rapidez / (2.0 * TAMANO), 0.5, 3.4)


## Se le cruzó en la salida: la saca volando para adelante, sin daño.
func _apartar_arana() -> void:
	var arana := objetivo as Arana
	if not arana or arana._lanzada or not _entrada or not _entrada.rompio() or not _estorba(global_position, rotation.y, 2):
		return
	var lado := 1.0 if arana.global_position.x >= global_position.x else -1.0
	arana.agarrar()
	arana.lanzar(Entrada.EMPUJON * Vector3(lado, 1, 1), self)
	Sonidos.tocar(self, "escorpion_cola")


func _soltar_entrada() -> void:
	if _entrada:
		_entrada.terminar()
		_entrada = null


func _cortar_entrada() -> void:
	_soltar_entrada()
	_termino_de_entrar()
	modelo.cola_tendida = 0.0


## Desde acá se le puede pegar.
func _termino_de_entrar() -> void:
	if _presentandose:
		_presentandose = false
		get_tree().set_group("camara_accion", "encuadre", 0.0)


# ---- la cola, sólida

## Lleva los choques a donde quedó la cola. Mientras la usa para pegar no choca: ahí manda el golpe, que
## se esquiva o se desvía. Un tramo se vuelve sólido recién cuando no tiene a la araña adentro, así no la escupe.
func _mover_cola_solida() -> void:
	var golpea: bool = ataque in ["aguijonazo", "coletazo", "barrida", "vuelta"] or estado in [Estado.ENTERRANDO, Estado.ESCUPIENDO, Estado.EMPUJANDO]
	var acorralada := _acorralada()
	for i in _cola_solida.size():
		var choque := _cola_solida[i]
		if golpea:
			choque.disabled = true
			continue
		choque.global_transform = modelo.lugar_cola(i)
		# apagado, espera a que la araña salga. Prendido, si la tiene muy adentro (acorralada contra algo) la suelta:
		# si no, el choque la escupiría de golpe para cualquier lado
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = choque.shape if choque.disabled or acorralada else _cola_honda[i]
		q.transform = choque.global_transform
		q.collision_mask = 2
		choque.disabled = not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## La araña está contra algo del escenario, que no cede: si además la aprieta la cola, no tiene para dónde salir.
func _acorralada() -> bool:
	var cuerpo := objetivo.get_node_or_null("Choque") as CollisionShape3D if is_instance_valid(objetivo) else null
	if not cuerpo:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cuerpo.shape
	q.transform = cuerpo.global_transform
	q.margin = 0.25
	q.collision_mask = 1
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# ---- atacar

func _hay_a_quien() -> bool:
	if not ataca or not is_instance_valid(objetivo):
		return false
	var v := objetivo.get("vida") as Vida
	return not v or v.actual > 0.0


## Subida a un saliente, o volando alto: ningún ataque de los de ahora está hecho para llegar.
func _esta_arriba() -> bool:
	if not is_instance_valid(objetivo):
		return false
	if objetivo.get("pegada"):  # pegada a una pared o al techo: no la alcanza, la espera abajo
		return true
	var p := objetivo.global_position
	if p.y - global_position.y > ALTO_FUERA:
		return true
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 20.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r and r.position.y - global_position.y > 1.0


## Hay un saliente o una roca entre los dos.
func _tapada() -> bool:
	if not is_instance_valid(objetivo):
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.3, objetivo.global_position + Vector3.UP * 0.95, 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Elige un patrón según dónde está la araña. Devuelve si encontró uno que sirva.
func _elegir() -> bool:
	if not _hay_a_quien() or _tapada():
		return false
	var lista: Dictionary = Ataques.PATRONES[fase - 1]
	var pesos := {}
	var suma := 0.0
	for nombre: String in lista:
		var pasos: Array = lista[nombre].pasos
		if lista[nombre].peso <= 0.0:  # solo sale de respuesta
			continue
		if nombre != "cola" and _la_tiene_al_costado():  # de frente le pasarían por al lado: contesta con el giro o el codazo
			continue
		if not pasos.all(func(p: String) -> bool: return (p in ataques or p == "latigos") and _puede(p)) or not _le_llega(pasos[0]):
			continue
		pesos[nombre] = lista[nombre].peso * (Ataques.LLAVE_PESA if al_borde() and Ataques.LLAVE[fase - 1] in pasos else 1.0)
		suma += pesos[nombre]
	if pesos.has("cola") and not _puede_con_la_cola():
		suma -= pesos["cola"]
		pesos.erase("cola")
	if pesos.size() > 1 and _repetidos >= Ataques.SEGUIDOS and pesos.has(_ultimo):
		suma -= pesos[_ultimo]
		pesos.erase(_ultimo)
	for i in range(_recientes.size() - 1, -1, -1):  # primero descarta el último, después los de más atrás
		if pesos.size() > 1 and pesos.has(_recientes[i]):
			suma -= pesos[_recientes[i]]
			pesos.erase(_recientes[i])
	if pesos.is_empty():
		return false
	var elegido: String = pesos.keys().back()
	var n := azar.randf() * suma
	for nombre: String in pesos:
		n -= pesos[nombre]
		if n <= 0.0:
			elegido = nombre
			break
	hacer_patron(elegido)
	return true


## Si la araña se le puso atrás la barre enseguida, sin terminar el descanso, y con otro coletazo se da vuelta. Si la tiene
## pegada al costado, gira pegando. Devuelve si empezó.
func _contesta_con_la_cola() -> bool:
	if _pausa > Ataques.DESCANSO[fase - 1] - Ataques.COLA_ANTES or not _hay_a_quien() or _arriba or _tapada():
		return false
	if _acaba_de_barrer():
		return false
	if _puede_con_la_cola() and "coletazo" in ataques and _angulo_a_ella() > Ataques.COLA_ATRAS and _le_llega("coletazo"):
		hacer_patron("cola")
		return true
	if _pausa <= 0.0 and _la_tiene_al_costado():
		var golpe := _golpe_al_costado()
		if golpe:
			hacer_patron({"vuelta": "giro", "codazo_L": "codo_L", "codazo_R": "codo_R"}[golpe])
			return true
	return false


## Con qué le contesta a la que tiene al costado: el giro con la cola y el codazo de la pinza de ese lado, uno y uno. Si uno
## no se puede, el otro. Vacío si no puede ninguno.
func _golpe_al_costado() -> String:
	var codo := "codazo_L" if _giro_hacia_ella() > 0.0 else "codazo_R"
	var puede_codo: bool = codo in ataques and _puede(codo) and _le_llega(codo)
	var puede_giro: bool = "vuelta" in ataques and _puede_con_la_cola() and _le_llega("vuelta")
	if puede_codo and (_toco_giro or not puede_giro):
		_toco_giro = false
		return codo
	if puede_giro:
		_toco_giro = true
		return "vuelta"
	return ""


## Dos respuestas con la cola seguidas no: después de una, hace otra cosa. Tampoco si acaba de barrer: terminó de espaldas y es
## el momento de pegarle.
func _puede_con_la_cola() -> bool:
	if not Ataques.PATRONES[fase - 1].has("cola") or not _puede("coletazo") or _ultimo in ["cola", "giro"]:
		return false
	return not _acaba_de_barrer()


func _acaba_de_barrer() -> bool:
	return _pasos and _pasos.back() == "barrida" and _es_el_ultimo()


func _la_tiene_al_costado() -> bool:
	return _angulo_a_ella() > Ataques.COSTADO and _lejos_de_ella() < Ataques.TRABADO_CERCA


## Cuántos grados tiene a la araña desde su frente, para cualquier lado.
func _angulo_a_ella() -> float:
	if not is_instance_valid(objetivo):
		return 0.0
	var d := objetivo.global_position - global_position
	return rad_to_deg(absf(angle_difference(rotation.y, atan2(d.x, d.z))))


## Hay lugar para girar con la cola sin pasar el vidrio, y ninguna roca lo frena a mitad de camino.
func _hay_lugar_para_girar() -> bool:
	var falta := _giro_hacia_ella()
	var lado := 1.0 if falta >= 0.0 else -1.0
	var lugar := _lugar_para_girar(lado)
	if lugar.distance_to(global_position) > Ataques.VUELTA_CORRE:
		return false
	for i in 7:
		if _choca_con_el_escenario(lugar, rotation.y - lado * _envion(falta) + (falta + lado * _envion(falta)) * i / 6.0):
			return false
	return true


func _giro_hacia_ella() -> float:
	if not is_instance_valid(objetivo):
		return 0.0
	var d := objetivo.global_position - global_position
	return angle_difference(rotation.y, atan2(d.x, d.z))


## Lo que le falta girar para el otro lado antes de soltar la cola, en radianes.
func _envion(falta: float) -> float:
	return maxf(deg_to_rad(Ataques.ENVION) - absf(falta), 0.0)


## El lugar más cercano donde la cola da toda la vuelta sin pasar el vidrio. lado: 1 gira a su izquierda, -1 en espejo.
func _lugar_para_girar(lado: float) -> Vector3:
	var a: Dictionary = Ataques.LISTA.vuelta
	var falta := _giro_hacia_ella()
	var desde := rotation.y - lado * _envion(falta)
	var total := lado * fposmod(lado * falta + _envion(falta), TAU)
	var puntos: Array[Vector2] = []
	var cola := Ataques.VUELTA_COLA
	for i in cola.size() * 2 - 1:  # también a mitad de camino entre dos: la punta va en arco, no derecho
		var c := cola[i / 2]
		var otro := cola[(i + 1) / 2]
		var punta := Vector2(c.y, c.z).slerp(Vector2(otro.y, otro.z), 0.5)
		puntos.append(Vector2(punta.x * lado, punta.y).rotated(-desde - total * smoothstep(float(a.fija), a.pega.y, (c.x + otro.x) * 0.5)))
	return _adentro(global_position, 0.0, puntos)


## Desde donde está, ese golpe le puede llegar a la araña. "perdona" son grados de más hacia los costados.
func _le_llega(nombre: String, perdona := 0.0) -> bool:
	if nombre == "embestida":
		var v := objetivo.global_position - global_position
		var lejos := Vector2(v.x, v.z).length()
		var angulo := atan2(v.x, v.z)
		if lejos < Ataques.EMBISTE_DESDE or lejos > Ataques.EMBISTE_HASTA or absf(angle_difference(rotation.y, angulo)) > deg_to_rad(40.0):
			return false
		for i in 5:  # con el camino libre, contando lo que ocupan las pinzas
			var lugar := global_position + Vector3(sin(angulo), 0, cos(angulo)) * (lejos - Ataques.EMBISTE_LLEGA) * i / 4.0
			if _adentro(lugar, angulo).distance_to(lugar) > 0.5 or _choca_con_el_escenario(lugar, angulo):
				return false
		return true
	if nombre == "latigos":  # van para donde esté
		return Vector2(objetivo.global_position.x - global_position.x, objetivo.global_position.z - global_position.z).length() < LATIGO_ALCANCE
	var a: Dictionary = Ataques.LISTA[nombre]
	var d := objetivo.global_position - global_position
	var lejos := Vector2(d.x, d.z).length()
	var falta := rad_to_deg(absf(angle_difference(rotation.y, atan2(d.x, d.z))))
	if lejos < a.distancia.x or lejos > a.distancia.y or falta < a.angulo.x or falta > a.angulo.y + perdona:
		return false
	if a.has("encara"):
		return _hay_lugar_para_girar()
	if a.has("se_da_vuelta"):  # mientras gira la cola le pasa por todos lados
		var r: float = Ataques.VUELTA_LUGAR
		if _adentro(global_position, 0.0, [Vector2(-r, -r), Vector2(r, r)] as Array[Vector2]).distance_to(global_position) > 0.5:
			return false
	return _lugar_para(a, _giro_que_falta(a)).distance_to(global_position) <= 0.5


## Empieza un patrón de la fase en la que está.
func hacer_patron(nombre: String) -> void:
	_repetidos = _repetidos + 1 if nombre == _ultimo else 1
	_ultimo = nombre
	_recientes.erase(nombre)
	_recientes.append(nombre)
	if _recientes.size() > Ataques.RECUERDA:
		_recientes.pop_front()
	patron = nombre
	_pasos = Ataques.PATRONES[fase - 1][nombre].pasos
	_paso = 0
	empezo_patron.emit(nombre)
	_empezar_golpe(_pasos[0])


## Empieza un golpe suelto ya mismo.
func atacar(nombre: String) -> void:
	patron = ""
	_pasos = [nombre]
	_paso = 0
	_empezar_golpe(nombre)


## El golpe que cierra el patrón.
func _es_el_ultimo() -> bool:
	return _paso >= _pasos.size() - 1


func _empezar_golpe(nombre: String) -> void:
	if nombre == "latigos":
		_empezar_latigo()
		ataco.emit(nombre)
		return
	if nombre == "embestida":
		_empezar_embestida()
		ataco.emit(nombre)
		return
	_soltar_ataque()
	ataque = nombre
	cuadro = 0.0
	estado = Estado.ATACANDO
	_clavada = false
	_amagado = 0.0
	_amaga = false
	if nombre == "vuelta" and patron == "cola":
		_colas_hechas += 1
		_amaga = fase >= 2 and _colas_hechas > 2 and azar.randf() < Ataques.AMAGA_CADA
	_giro_lado = 1.0 if _giro_hacia_ella() >= 0.0 else -1.0
	modelo.reproducir("coletazo_espejo" if nombre == "vuelta" and _giro_lado < 0.0 else Ataques.anima(nombre), 0.12, true)
	if Ataques.LISTA[nombre].acercar > 0.0 or Ataques.LISTA[nombre].has("se_da_vuelta") or Ataques.LISTA[nombre].has("encara") or Ataques.LISTA[nombre].has("codo"):
		$ChoquePinzas.disabled = true  # las pinzas pasan por al lado de la araña
	if _paso == 0:
		Sonidos.tocar(self, "escorpion_amenaza")
	ataco.emit(nombre)


func _atacar(delta: float) -> float:
	var a: Dictionary = Ataques.LISTA[ataque]
	var aviso: float = a.ritmo_aviso
	if _pasos.size() > 1 and _es_el_ultimo() and a.desviable:
		aviso *= Ataques.LENTO
	var ritmo: float = aviso if cuadro < a.fija else (1.0 if cuadro < a.pega.y else Ataques.RITMO_VUELTA)
	ritmo *= _apuro()
	if _amaga and cuadro >= Ataques.AMAGA_CUADRO and _amagado < Ataques.AMAGA_DURA:
		if _amagado == 0.0:
			Sonidos.tocar(self, "escorpion_chasquido")
		_amagado += delta
		ritmo = 0.0
	cuadro += ritmo * delta * Ataques.CUADROS
	var paso := (_lugar_para(a, _giro_que_falta(a)) - global_position).limit_length(1.5 * TAMANO * delta)
	var vuelta := 0.0
	if cuadro < a.fija and is_instance_valid(objetivo):
		var d := objetivo.global_position - global_position
		if objetivo is CharacterBody3D:
			d += (objetivo as CharacterBody3D).get_real_velocity().limit_length(Ataques.ANTICIPA_HASTA) * Ataques.ANTICIPA
		d.y = 0.0
		vuelta = clampf(angle_difference(rotation.y, atan2(d.x, d.z) - deg_to_rad(a.apunta)) * 9.0, -a.giro, a.giro) * delta
		# contra el vidrio no gira hasta donde el arma lo atravesaría: puede que algo no lo deje apartarse a tiempo
		var falta := _lugar_para(a, vuelta).distance_to(global_position)
		if not a.has("se_da_vuelta") and falta > 0.5 and falta > _lugar_para(a).distance_to(global_position):
			vuelta = 0.0
		paso += global_basis.z * minf(maxf(d.length() - a.acercar, 0.0), a.avance * delta)
		paso -= global_basis.z * minf(maxf(a.get("aparte", 0.0) - d.length(), 0.0), RECULA * delta)
	if a.has("encara"):
		if cuadro < a.fija:
			var falta := _giro_hacia_ella()
			_giro_total = _giro_lado * fposmod(_giro_lado * falta, TAU)
			_giro_hecho = 0.0
			paso = (_lugar_para_girar(_giro_lado) - global_position).limit_length(1.5 * TAMANO * delta)
			_darse_vuelta(paso, -_giro_lado * minf(_envion(_giro_total), Ataques.ENVION_GIRO * delta))
		elif _giro_hecho == 0.0 and _lugar_para_girar(_giro_lado).distance_to(global_position) > 0.3:
			_empezar_sacudida()  # se le corrió la araña y ya no entra la cola
			return 1.0
		else:
			var va := _giro_total * smoothstep(float(a.fija), a.pega.y, cuadro)
			_darse_vuelta(Vector3.ZERO, va - _giro_hecho)
			_giro_hecho = va
	elif a.has("se_da_vuelta"):
		_darse_vuelta(paso, vuelta)
		if cuadro >= a.fija and not _pegando and not _perdido and (absf(_giro_que_falta(a)) > deg_to_rad(60.0) or _lugar_para(a).distance_to(global_position) > 1.0):
			_descansar()  # algo no lo dejó girar: barrería para otro lado y pasaría el vidrio
			return 1.0
	elif (paso != Vector3.ZERO or vuelta != 0.0) and not _mover(paso, vuelta):
		if not _mover(Vector3.ZERO, vuelta) and is_instance_valid(objetivo):
			# no puede girar porque la tiene pegada: se abre
			var lejos := global_position - objetivo.global_position
			_mover(Vector3(lejos.x, 0, lejos.z).normalized() * velocidad * TAMANO * delta, 0.0)
	var pega: bool = cuadro >= a.pega.x and cuadro < a.pega.y
	if pega and not _pegando and not _perdido:
		_pegando = true
		_pego = false
		for i in a.armas.size():
			var golpe := Golpe.new(a.dano, a.fuerza, self)
			golpe.desviable = a.desviable
			golpe.veneno = a.get("veneno", 0.0)
			_filos[i].empezar(golpe)
		Sonidos.tocar(self, SUENA.get(ataque, "escorpion_cola"))
	elif not pega and cuadro >= a.pega.y:
		_terminar_filos()
	if _pegando and ataque == "tenaza" and pega and objetivo is Arana:  # se pasa con un dash para adelante
		var d := global_position - objetivo.global_position
		if Respuesta.acierta(objetivo, Respuesta.Cual.ADELANTE, d, Vector2(d.x, d.z).length(), TENAZA_LLEGA):
			Respuesta.premiar(objetivo, self)
			return 1.0
	if _pegando and ataque == "aguijonazo" and fase == 1 and pega and not _pego and objetivo is Arana:  # con un dash al costado queda clavado
		var d := global_position - objetivo.global_position
		if Respuesta.acierta(objetivo, Respuesta.Cual.COSTADO, d, Vector2(d.x, d.z).length(), AGUIJON_LLEGA):
			Respuesta.premiar(objetivo, self)
			return 1.0
	if cuadro >= _largo(ataque) * Ataques.CUADROS:
		_seguir_patron()
	return ritmo


func _largo(nombre: String) -> float:
	return modelo.animacion.get_animation(Ataques.anima(nombre)).length


## Gira aunque tenga a la araña encima: el cuerpo no la mira, la que manda es la cola.
func _darse_vuelta(paso: Vector3, vuelta: float) -> void:
	for mueve: Vector3 in [paso, Vector3.ZERO]:
		var lugar := _adentro(global_position + mueve, rotation.y + vuelta)
		if not _choca_con_el_escenario(lugar, rotation.y + vuelta):
			global_position = lugar
			rotation.y += vuelta
			return


## Con las pinzas y todo, aunque ahora no choquen: si no, al terminar el golpe quedarían metidas en una roca.
func _choca_con_el_escenario(lugar: Vector3, angulo: float) -> bool:
	var estaban: bool = $ChoquePinzas.disabled
	$ChoquePinzas.disabled = false
	var choca := _estorba(lugar, angulo, SIN_ARANA)
	$ChoquePinzas.disabled = estaban
	return choca


## Cuánto va a girar antes de pegar, en los que se da vuelta entero.
func _giro_que_falta(a: Dictionary) -> float:
	if not a.has("se_da_vuelta") or not is_instance_valid(objetivo):
		return 0.0
	var d := objetivo.global_position - global_position
	return angle_difference(rotation.y, atan2(d.x, d.z) - deg_to_rad(a.apunta))


## El lugar más cercano donde el ataque entra sin atravesar las paredes.
func _lugar_para(a: Dictionary, girado := 0.0, paso := Vector3.ZERO) -> Vector3:
	var c: Vector3 = a.contorno
	var puntos: Array[Vector2] = [Vector2(-c.z, 0), Vector2(c.z, 0), Vector2(-1.8 * TAMANO, c.x), Vector2(1.8 * TAMANO, c.x),
		Vector2(-c.z * 0.7, -c.y * 0.7), Vector2(c.z * 0.7, -c.y * 0.7), Vector2(0, -c.y)]
	if a.has("puntos"):
		puntos.assign(a.puntos)
	return _adentro(global_position + paso, rotation.y + girado, puntos)


func _descansar(cuanto := -1.0) -> void:
	_soltar_ataque()
	estado = Estado.REPOSO
	_furia = false
	_pausa = Ataques.DESCANSO[fase - 1] if cuanto < 0.0 else cuanto
	if fase >= 3 and crias:  # con ellas alrededor pega más espaciado: si no, ahogan
		_pausa += Ataques.CRIAS_DESCANSO


## Se queda quieto un rato: ni sigue a la araña, ni gira, ni ataca.
func tomar_aire() -> void:
	_toca_aire = false
	_cortes_aire = 0
	_soltar_ataque()
	estado = Estado.AIRE
	_t_aire = Ataques.AIRE_DURA
	modelo.reproducir("reposo", 0.3)
	Sonidos.tocar(self, "escorpion_amenaza", 0.0, 0.85)


## Terminó un golpe entero: va el que sigue del patrón. Si la araña ya se fue, lo corta y descansa.
func _seguir_patron() -> void:
	if _furia:
		_seguir_furia()
		return
	if _es_el_ultimo() and patron:
		_descansar(Ataques.PATRONES[fase - 1].get(patron, {}).get("descansa", -1.0))
		return
	if _es_el_ultimo() or not _hay_a_quien() or _esta_arriba() or _tapada():
		_descansar()
		return
	var sigue: String = _pasos[_paso + 1]
	if sigue != "vuelta" and not patron.begins_with("codo") and _la_tiene_al_costado():  # se le fue al costado: lo que queda del combo le pasaría por al lado
		var golpe := _golpe_al_costado()
		if golpe:
			_pasos = _pasos.slice(0, _paso + 1) + [golpe]
			_paso += 1
			_empezar_golpe(golpe)
			return
	if sigue == "tenaza" and not _puede(sigue):  # la pinza todavía le está brotando
		sigue = "aguijonazo" if fase < 3 else "latigos"
		_pasos = _pasos.duplicate()
		_pasos[_paso + 1] = sigue
	if fase == 1 and _solo_f >= Ataques.REPITE_F and _paso + 1 == _pasos.size() - 1 and sigue != "tenaza" and _le_llega("tenaza", Ataques.SIGUE_ANGULO):
		sigue = "tenaza"
		_solo_f = 0
		_pasos = _pasos.duplicate()
		_pasos[_paso + 1] = sigue
	if sigue == "barrida" and not _le_llega(sigue):  # cerca del vidrio la cola no entra: cierra con el aguijón
		sigue = "aguijonazo"
		_pasos = _pasos.duplicate()
		_pasos[_paso + 1] = sigue
	if sigue == "vuelta":  # se da vuelta le llegue o no; sin lugar para la cola, con las pinzas
		if _hay_lugar_para_girar():
			_paso += 1
			_empezar_golpe(sigue)
		else:
			_empezar_sacudida()
		return
	if not _le_llega(sigue, Ataques.SIGUE_ANGULO):
		_descansar()
		return
	_paso += 1
	_empezar_golpe(_pasos[_paso])


func _terminar_filos() -> void:
	for f in _filos:
		f.terminar()


func _soltar_ataque() -> void:
	_terminar_filos()
	_pegando = false
	_perdido = false
	ataque = ""


## Cada paso lleva los filos a donde quedaron las armas.
func _mover_armas() -> void:
	var a: Dictionary = Ataques.LISTA.get(ataque, {})
	for i in _destellos.size():
		_destellos[i].hide()
	if a.is_empty():
		for f in _filos:
			f.mover(f._base, f._punta)  # deja que se borre la estela
		return
	# las zonas propias taparían a la araña: se apagan solo mientras busca
	var busca := _pegando and not _esta_arriba() and not _tapada()
	if _pegando and not busca:
		_terminar_filos()
		_pegando = false
		_perdido = true
	if busca:
		for z: ZonaGolpeable in modelo.zonas:
			z.collision_layer = 0
	for i in a.armas.size():
		var arma: Array = a.armas[i]
		var t: Transform3D = modelo.hueso_en_mundo(arma[0])
		_filos[i].cuerpo = global_position + Vector3.UP * Ataques.CUERPO
		_filos[i].mover(t * (arma[1] as Vector3), t * (arma[2] as Vector3))
	if busca and estado != Estado.MUERTO:
		for z: ZonaGolpeable in modelo.zonas:
			z.collision_layer = 4
	var s: float = 1.0 - (a.pega.x - cuadro) / (Ataques.DESTELLO * Ataques.CUADROS)
	var color := Ataques.COLOR_DESVIABLE if a.desviable else Ataques.COLOR_NO_DESVIABLE
	if a.desviable:
		_destellos[0].mostrar(_filos[a.armas.size() - 1 if ataque in DE_COLA else 0]._punta, color, s)
	else:
		for i in 2:
			_destellos[i].mostrar(_filos[i]._punta, color, s)


## El primer toque resuelve el ataque entero, aunque lleve varios filos.
func _al_tocar(zona: ZonaGolpeable, golpe: Golpe) -> void:
	_terminar_filos()
	_pego = golpe.resultado in [Golpe.Resultado.RECIBIDO, Golpe.Resultado.GUARDIA, Golpe.Resultado.DESVIADO]
	var entro := golpe.resultado == Golpe.Resultado.RECIBIDO
	if entro:
		_solo_f = 0
	Impacto.mostrar(get_parent(), golpe)
	if entro and ataque == "tenaza" and estado == Estado.ATACANDO:
		_empezar_agarre(zona.vida.get_parent() as Arana)
	if entro and ataque == "coletazo":
		var arana := zona.vida.get_parent() as Arana
		if arana and arana.vida.actual > 0.0:
			var hacia := (arana.global_position - global_position) * Vector3(1, 0, 1)
			arana.agarrar()
			arana.lanzar(hacia.normalized() * Ataques.COLA_TIRA.x + Vector3.UP * Ataques.COLA_TIRA.y, self, false)
			get_tree().call_group("camara_accion", "sacudir", 0.15)


## Le desviaron el golpe. No lo frena: pierde un poco de postura, y recién cuando se le termina queda descubierto.
func al_ser_desviado(golpe: Golpe) -> void:
	if golpe.de_lejos or not estado in [Estado.ATACANDO, Estado.LATIGANDO, Estado.EMPUJANDO]:
		return
	_solo_f += 1
	_furia_contestados += int(_furia)
	_gastar_sin_romper(_cuanto_gasta())


## Lo que no es la llave le gasta la postura hasta dejarlo al borde, y ahí se queda.
func _gastar_sin_romper(cuanto: float) -> void:
	var antes := al_borde()
	postura.gastar(minf(cuanto, maxf(vida.postura() - 1.0 - postura.gastada, 0.0)))
	if al_borde() and not antes:
		Sonidos.tocar(self, "escorpion_quiebra", -4.0, 1.35)


## Ya no aguanta más: el próximo golpe llave bien contestado le rompe la postura. Se le nota: tiembla y resuella.
func al_borde() -> bool:
	return postura.gastada >= vida.postura() - 1.0


## Los golpes chicos de los combos le gastan menos: si no, uno largo bien desviado lo dejaría siempre abierto.
func _cuanto_gasta() -> float:
	var chico: bool = estado == Estado.LATIGANDO or Ataques.LISTA.get(ataque, {}).get("chico", false)
	return Ataques.POSTURA_CHICO if chico else 1.0


## Le contestaron a último momento, y como pedía, uno de los que no se desvían, o el aguijonazo: cuenta como un desvío y queda
## abierto un rato. Si además era la llave de esta fase y estaba al borde, pierde la postura.
func al_ser_esquivado() -> bool:
	if not estado in [Estado.ATACANDO, Estado.ENTERRANDO, Estado.LATIGANDO]:
		return false
	_solo_f = 0
	if _furia:  # enfurecido no para
		_furia_contestados += 1
		_terminar_filos()
		return true
	var lejos := estado == Estado.ENTERRANDO
	var cual := "latigos" if estado == Estado.LATIGANDO else ataque
	var rota: bool = cual == Ataques.LLAVE[fase - 1] and postura.gastar()
	if not rota:
		_gastar_sin_romper(1.0)
	_perder_postura(cual == "aguijonazo")
	if not rota:
		_rematado = true
		_t_desviado = Ataques.POSTURA_ROTA - Respuesta.ABRE - (ENTERRAR_ABRE if lejos else 0.0)
	return true


func _perder_postura(clavada := false) -> void:
	var donde: Vector3 = modelo.hueso_en_mundo("aguijon") * Vector3(0, 1.35, 0.32)
	_terminar_enterrar()
	_soltar_ataque()
	_t_desviado = 0.0
	_rematado = false
	_furia = false
	_clavada = clavada
	_terminar_filos()
	if colas:
		colas.soltar_todo()
	Sonidos.tocar(self, "escorpion_chillido", 0.0, 1.12)
	estado = Estado.DESVIADO
	if _clavada:  # sigue en la animación del aguijonazo: la cola en la arena, tironeando
		PisoRoto.golpear(get_parent(), donde, 1.8)
		return
	modelo.reproducir("golpe_recibido", 0.05, true)


## En este cuadro del aguijonazo la cola se suelta de la arena.
const CLAVADA_SALE := 58.0


## Perdió la postura: sale para atrás de golpe y vuelve despacio.
func _tambalear(delta: float) -> float:
	const REBOTE := 0.23  # hasta acá la animación va para atrás
	_t_desviado += delta
	if _clavada:
		if _t_desviado >= Ataques.POSTURA_ROTA:
			_clavada = false
			_descansar(Ataques.DESCANSO_DESVIADO)
		# reparte los tirones en lo que queda, y sale justo al final
		var va: float = modelo.animacion.current_animation_position
		return clampf((CLAVADA_SALE / Ataques.CUADROS - va) / maxf(Ataques.POSTURA_ROTA - _t_desviado, delta), 0.0, 1.0)
	_mover(-global_basis.z * maxf(1.0 - _t_desviado / REBOTE, 0.0) * 0.8 * delta, 0.0)
	if _t_desviado >= Ataques.POSTURA_ROTA:
		_descansar(Ataques.DESCANSO_DESVIADO)
	if _t_desviado < REBOTE:
		return 1.0
	return (_largo("golpe_recibido") - REBOTE) / (Ataques.POSTURA_ROTA - REBOTE)


## Lo que pide el remate de la araña (arana/remate.gd). Le entra en el lomo, adelante de la cola.
func se_remata() -> bool:
	return estado == Estado.DESVIADO and not _rematado and vida.actual > 1.0


func lomo() -> Vector3:
	return to_global(LOMO + modelo.position * Vector3.UP)


func ancho_remate() -> float:
	return ANCHO_REMATE


func salida_remate() -> float:
	return PI * 0.55  # para el costado: atrás está la cola


func dejarse_rematar() -> void:
	_rematado = true
	_t_desviado = Ataques.POSTURA_ROTA - RemateArana.TOTAL


## Después de atacar recula hasta que las pinzas no quedan encima de la araña.
func _acomodar_pinzas(delta: float) -> void:
	if not $ChoquePinzas.disabled:
		return
	$ChoquePinzas.disabled = false
	if _estorba(global_position, rotation.y):
		$ChoquePinzas.disabled = true
		var antes := global_position
		_mover(-global_basis.z * velocidad * delta, 0.0)
		if _terrario and antes.distance_to(global_position) < velocidad * delta * 0.3:  # atrás tampoco hay lugar: hacia el centro
			_mover((_terrario.global_position - global_position).normalized() * Vector3(1, 0, 1) * velocidad * delta, 0.0)


# ---- cubrirse

func _contar_corte(golpe: Golpe) -> void:
	if not golpe.autor is Arana or _espera_cubrir > 0.0 or estado in [Estado.DESVIADO, Estado.AIRE, Estado.ENTERRANDO]:
		return
	_hartos.append(_t_vida)
	_hartos = _hartos.filter(func(t: float) -> bool: return _t_vida - t < Ataques.HARTO_RATO)
	_se_cubre = _hartos.size() >= Ataques.HARTO_CORTES


## Devuelve si llegó a cubrirse: con la araña lejos, arriba o tapada ya no tiene de qué.
func _empezar_cubierto() -> bool:
	_se_cubre = false
	_hartos.clear()
	if not _hay_a_quien() or _arriba or _tapada() or modelo.pinza_derecha < 0.7:
		return false
	var d := objetivo.global_position - global_position
	if Vector2(d.x, d.z).length() > Ataques.CUBRE_LEJOS:
		return false
	estado = Estado.CUBIERTO
	_espera_cubrir = Ataques.CUBRE_CADA
	_t_cubierto = Ataques.CUBRE_DURA
	modelo.reproducir("tenaza", 0.08, true)
	Sonidos.tocar(self, "escorpion_cruza")
	return true


## Las pinzas cruzadas adelante, girando para seguirla. Después contesta siempre igual: el aguijonazo si la
## tiene de frente, el coletazo si se le fue atrás; sin aguijón, los látigos.
func _cubrirse(delta: float) -> float:
	_t_cubierto -= delta
	_mirarla(delta)
	if _t_cubierto <= 0.0:
		if colas and colas.crecida >= 1.0:
			atacar("latigos")
		else:
			_descansar(Ataques.DESCANSO_DESVIADO)
			if _hay_a_quien() and "aguijonazo" in ataques and _puede("aguijonazo") and _le_llega("aguijonazo"):
				atacar("aguijonazo")
			elif _hay_a_quien() and "coletazo" in ataques and _puede("coletazo") and _le_llega("coletazo"):
				hacer_patron("cola")
	return _hasta_cuadro(Ataques.CUBRE_CUADRO, 4.0)


## A qué velocidad va la animación para quedarse clavada en ese cuadro.
func _hasta_cuadro(cual: float, ritmo: float) -> float:
	return ritmo if modelo.animacion.current_animation_position * Ataques.CUADROS < cual else 0.0


## La pinza que le brotó: desde que se la ve hasta la muerte.
func _tiene_tierna() -> bool:
	return fase >= 2 and modelo.pinza_derecha > 0.35 and estado != Estado.MUERTO


func _es_la_tierna(golpe: Golpe) -> bool:
	return _tiene_tierna() and golpe.autor is Arana and golpe.zona and String(golpe.zona.name) == "zona_pinza_R"


## Le cortaron la tierna: le gasta la postura, y contesta. Devuelve si con este se le quebró.
func _lastimar_tierna(golpe: Golpe) -> bool:
	if not _es_la_tierna(golpe) or estado == Estado.DESVIADO and _rematado and _dano_tierna == 0.0:
		return false
	_chorrear(golpe.punto)
	_gastar_sin_romper(Ataques.TIERNA_POSTURA)
	_dano_tierna += golpe.dano
	if _dolida < 0.0 and _espera_dolida <= 0.0:
		_dolida = Ataques.TIERNA_CONTESTA
	if _dano_tierna < Ataques.TIERNA_AGUANTA or _furia:
		return false
	_dano_tierna = 0.0
	return true


## Siempre igual: se da vuelta y barre. Sin lugar para la cola, o sin aguijón, se sacude.
func _contestar_dolido() -> bool:
	_dolida = -1.0
	if not _hay_a_quien() or _arriba or _tapada() or _lejos_de_ella() > Ataques.LISTA.barrida.distancia.y:
		return false
	_espera_dolida = Ataques.TIERNA_CADA
	if fase == 2 and _le_llega("barrida"):
		hacer_patron("dolido")
		return true
	_empezar_sacudida()
	return false


func _defender(golpe: Golpe) -> Golpe.Resultado:
	if _presentandose and golpe.autor is Arana:
		golpe.suena_desviado = "guardia"
		return Golpe.Resultado.DESVIADO
	if estado != Estado.CUBIERTO or not golpe.autor is Arana:
		if golpe.zona and fase <= PARTE_ZONAS.size() and String(golpe.zona.name) in PARTE_ZONAS[fase - 1]:
			golpe.debil = true  # la que se le puede cortar en esta fase
		if _es_la_tierna(golpe):
			golpe.dano *= Ataques.TIERNA_DUELE
			golpe.debil = true
		return Golpe.Resultado.RECIBIDO
	var d := (golpe.autor as Node3D).global_position - global_position
	if absf(angle_difference(rotation.y, atan2(d.x, d.z))) > deg_to_rad(Ataques.CUBRE_FRENTE):
		return Golpe.Resultado.RECIBIDO
	golpe.suena_desviado = "guardia"
	_t_cubierto = minf(_t_cubierto, Ataques.CUBRE_REBOTE)
	return Golpe.Resultado.DESVIADO


# ---- sacársela de encima

## La tiene metida debajo de las pinzas, o pegada a la cola hace rato sin dejarlo girar.
func _la_tiene_pegada(delta: float) -> bool:
	_sacude = false
	if not _hay_a_quien() or _arriba or _tapada():
		_t_trabado = 0.0
		return false
	var d := objetivo.global_position - global_position
	var lejos := Vector2(d.x, d.z).length()
	var falta := rad_to_deg(absf(angle_difference(rotation.y, atan2(d.x, d.z))))
	if falta < Ataques.COSTADO:
		_t_trabado = 0.0
	if falta < Ataques.EMPUJA_FRENTE and lejos < Ataques.EMPUJA_PEGADA and _espera_empuje <= 0.0:
		return true
	if falta < Ataques.COSTADO:
		return false
	_t_trabado = _t_trabado + delta if lejos < Ataques.TRABADO_CERCA else 0.0
	_sacude = _t_trabado >= Ataques.TRABADO
	return _sacude


func _empezar_empujon() -> void:
	_soltar_ataque()
	estado = Estado.EMPUJANDO
	_t_empuje = 0.0
	_t_trabado = 0.0
	_empujo = false
	_empuje_entro = false
	_embiste = false
	_espera_empuje = Ataques.EMPUJA_CADA
	$ChoquePinzas.disabled = true
	modelo.reproducir("tenaza", 0.1, true)
	Sonidos.tocar(self, "escorpion_cruza")


## El de darse vuelta: gira de golpe hacia ella, empujando para todos lados. Después ya puede volver a usar la cola.
func _empezar_sacudida() -> void:
	_empezar_empujon()
	_sacude = true
	_ultimo = "sacudida"
	_pasos = []
	_paso = 0


func _empezar_embestida() -> void:
	_empezar_empujon()
	_embiste = true
	_sacude = false
	_t_embiste = -1.0
	_espera_embestida = Ataques.EMBISTE_CADA
	Sonidos.tocar(self, "escorpion_amenaza", 0.0, 1.1)


## Con las pinzas cruzadas la mira, sale corriendo derecho y, si la encuentra, le pega con las dos.
func _embestir(delta: float) -> float:
	_t_empuje += delta
	if _t_empuje < Ataques.EMBISTE_AVISO:
		if is_instance_valid(objetivo):
			var d := objetivo.global_position - global_position
			var vuelta := clampf(angle_difference(rotation.y, atan2(d.x, d.z)) * 9.0, -giro, giro) * delta
			var lugar_pinzas := _lugar_para({"contorno": Ataques.LISTA.tenaza.contorno + Vector3(1.4, 0, 0)}, vuelta)  # con las pinzas adelante ocupa más
			_darse_vuelta((lugar_pinzas - global_position).limit_length(velocidad * TAMANO * 2.0 * delta), vuelta)
		return _hasta_cuadro(Ataques.CUBRE_CUADRO, 2.0)
	if _t_embiste == -1.0:  # sale: desde acá ya no dobla
		_t_embiste = (_lejos_de_ella() + Ataques.EMBISTE_PASA) / Ataques.EMBISTE_RAPIDO
	if not _empujo:
		_t_embiste -= delta
		var paso := global_basis.z * Ataques.EMBISTE_RAPIDO * delta
		var lugar := _lugar_para(Ataques.LISTA.tenaza, 0.0, paso)
		var trabado := _choca_con_el_escenario(lugar, rotation.y) or lugar.distance_to(global_position) < paso.length() * 0.3
		if not trabado:
			global_position = lugar
		if _lejos_de_ella() < Ataques.EMBISTE_LLEGA and _la_tiene_en_la_carrera() or _t_embiste <= 0.0 or trabado:
			_empujo = true
			_t_embiste = Ataques.EMBISTE_FRENA
			_t_empuje = Ataques.EMPUJA_AVISO  # el gesto de abrir las pinzas es el del empujón
			_dar_empujon()
			if estado != Estado.EMPUJANDO:
				return 1.0
		return _hasta_cuadro(Ataques.CUBRE_CUADRO, 2.0)
	_t_embiste -= delta
	if _t_embiste <= 0.0:
		_embiste = false
		if _empuje_entro:  # salió volando: el combo se corta, y la sigue
			_descansar(Ataques.EMPUJA_SIGUE)
		else:
			_seguir_patron()
	return Ataques.RITMO_VUELTA


func _la_tiene_en_la_carrera() -> bool:
	if not is_instance_valid(objetivo):
		return false
	var d := (objetivo.global_position - global_position) * Vector3(1, 0, 1)
	return absf(d.dot(global_basis.x.normalized())) < Ataques.EMBISTE_ANCHO and d.dot(global_basis.z) > 0.0


func _lejos_de_ella() -> float:
	if not is_instance_valid(objetivo):
		return INF
	return Vector2(objetivo.global_position.x - global_position.x, objetivo.global_position.z - global_position.z).length()


## Cuánto falta para que le pegue la embestida, para que el brillo avise igual que en los otros golpes.
func _falta_embestida() -> float:
	var corre := maxf(_lejos_de_ella() - Ataques.EMBISTE_LLEGA, 0.0) / Ataques.EMBISTE_RAPIDO
	return maxf(Ataques.EMBISTE_AVISO - _t_empuje, 0.0) + corre


## Junta las pinzas adelante y las abre de golpe. Si se está sacudiendo, además gira hasta tenerla de frente.
func _empujar(delta: float) -> float:
	if _embiste:
		return _embestir(delta)
	_t_empuje += delta
	if _t_empuje < Ataques.EMPUJA_AVISO:
		if not _sacude:
			_mirarla(delta)
		return _hasta_cuadro(Ataques.CUBRE_CUADRO, 2.0)
	if not _empujo:
		_empujo = true
		_dar_empujon()
		if estado != Estado.EMPUJANDO:  # se lo desviaron y perdió la postura
			return 1.0
	if _sacude and is_instance_valid(objetivo):
		var d := objetivo.global_position - global_position
		var vuelta := clampf(angle_difference(rotation.y, atan2(d.x, d.z)), -Ataques.SACUDE_GIRO * delta, Ataques.SACUDE_GIRO * delta)
		var lugar := _lugar_para(Ataques.LISTA.tenaza, vuelta)  # con las pinzas abiertas ocupa más
		if not _estorba(lugar, rotation.y + vuelta, SIN_ARANA):  # a ella no la mira: por eso se sacude
			global_position = lugar
			rotation.y += vuelta
	if _t_empuje >= Ataques.EMPUJA_DURA:
		_descansar(Ataques.EMPUJA_SIGUE if _empuje_entro else -1.0)
	return Ataques.RITMO_VUELTA


func _dar_empujon() -> void:
	Sonidos.tocar(self, "escorpion_tenaza")
	var arana := objetivo as Arana
	if not arana or arana.vida.actual <= 0.0 or _esta_arriba():
		return
	var d := arana.global_position - global_position
	var hacia := Vector3(d.x, 0, d.z)
	var llega := Ataques.EMBISTE_LLEGA + 0.4 if _embiste else (Ataques.TRABADO_CERCA + 0.5 if _sacude else Ataques.EMPUJA_CERCA)
	if hacia.length() > llega:
		return
	if _embiste and not _la_tiene_en_la_carrera():
		return
	if not _sacude and absf(angle_difference(rotation.y, atan2(d.x, d.z))) > deg_to_rad(Ataques.EMPUJA_FRENTE):
		return
	hacia = hacia.normalized() if hacia.length() > 0.05 else global_basis.z
	var golpe := Golpe.new(Ataques.EMBISTE_DANO if _embiste else Ataques.EMPUJA_DANO, 1.3, self)
	golpe.direccion = hacia
	golpe.punto = arana.global_position + Vector3.UP * Ataques.CUERPO
	arana.vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)
	if golpe.resultado == Golpe.Resultado.RECIBIDO and arana.vida.actual > 0.0:
		_empuje_entro = true
		arana.agarrar()
		arana.lanzar(hacia * Ataques.EMPUJA_TIRA.x + Vector3.UP * Ataques.EMPUJA_TIRA.y, self, false)
		get_tree().call_group("camara_accion", "sacudir", 0.15)


# ---- agarrar

func _empezar_agarre(arana: Arana) -> void:
	if not arana or arana.vida.actual <= 0.0:
		return
	_terminar_filos()
	_pegando = false
	_agarrada = arana
	_agarrada_de = arana.global_position
	_t_agarre = 0.0
	arana.agarrar()
	estado = Estado.AGARRANDO
	Sonidos.tocar(self, "escorpion_agarra")


func _agarrar(delta: float) -> float:
	if not is_instance_valid(_agarrada) or not _agarrada.agarrada:
		_agarrada = null
		_descansar()
		return 1.0
	_t_agarre += delta
	var vuelta := _giro_para_tirar(delta)
	if vuelta != 0.0 and not _mover(Vector3.ZERO, vuelta):  # las pinzas chocan con algo: se aparta y sigue girando
		if not _mover(-global_basis.z * RECULA * delta, vuelta):
			_mover(-global_basis.z * RECULA * delta, 0.0)
	if _t_agarre >= Ataques.AGARRE_DURA:
		_soltar_agarrada(global_basis.z * Ataques.AGARRE_TIRA.x + Vector3.UP * Ataques.AGARRE_TIRA.y)
		Sonidos.tocar(self, "escorpion_cola")
		get_tree().call_group("camara_accion", "sacudir", 0.25)
		_descansar()
		return 1.0
	return _hasta_cuadro(Ataques.LISTA.tenaza.pega.y, 1.0)


## La lleva entre las dos puntas. Se llama cuando el modelo ya tomó la pose de este paso.
func _llevar_agarrada() -> void:
	if not is_instance_valid(_agarrada) or not _agarrada.agarrada:
		return
	var medio := Vector3.ZERO
	for arma: Array in Ataques.LISTA.tenaza.armas:
		medio += modelo.hueso_en_mundo(arma[0]) * (arma[2] as Vector3) / 2.0
	_agarrada.llevar(_agarrada_de.lerp(medio + Vector3.DOWN * AGARRE_BAJO, smoothstep(0.0, 0.14, _t_agarre)))


## Hacia adelante, si hay lugar para que vuele; si no, hacia el centro.
func _giro_para_tirar(delta: float) -> float:
	if not _terrario or _lugar_adelante() >= Ataques.AGARRE_LUGAR:
		return 0.0
	var d := _terrario.global_position - global_position
	return clampf(angle_difference(rotation.y, atan2(d.x, d.z)), -Ataques.AGARRE_GIRO * delta, Ataques.AGARRE_GIRO * delta)


func _lugar_adelante() -> float:
	var desde := global_position + Vector3.UP * 2.0
	var q := PhysicsRayQueryParameters3D.create(desde, desde + global_basis.z * 40.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return desde.distance_to(r.position) - Ataques.LISTA.tenaza.distancia.y if r else INF


func _soltar_agarrada(vuelo: Vector3) -> void:
	if is_instance_valid(_agarrada) and _agarrada.agarrada:
		_agarrada.lanzar(vuelo, self)
	_agarrada = null


# ---- seguir a la araña

func _seguir(delta: float) -> float:
	var antes := global_position
	var angulo_antes := rotation.y
	if _atascado(delta):
		_salir_del_rincon(delta)
	elif objetivo:
		var d := objetivo.global_position - global_position
		d.y = 0.0
		var lejos := d.length()
		var falta := angle_difference(rotation.y, atan2(d.x, d.z) - _perfil())
		# si ya le toca atacar y desde acá no puede, se acomoda en vez de quedarse esperando
		var busca := _pausa <= 0.0 and _hay_a_quien() and (lejos > distancia_frenar or absf(falta) > deg_to_rad(6))
		if _arriba and lejos < distancia_frenar:
			falta = 0.0  # la tiene encima: la espera sin dar vueltas
		var boca := objetivo.global_position - _boca(0)
		if _arriba and not objetivo.get("pegada") and Vector2(boca.x, boca.z).length() < ALEJARSE_DE_ARRIBA:  # justo debajo no le puede escupir: se corre
			var lejos_de := -d.normalized() if lejos > 0.3 else -global_basis.z
			if not _mover(lejos_de * velocidad * 0.7 * delta, 0.0):
				_mover(lejos_de.rotated(Vector3.UP, PI / 2.0) * velocidad * 0.7 * delta, 0.0)
		if busca or lejos > distancia_seguir or absf(falta) > deg_to_rad(10 if _perfil() else 30):
			estado = Estado.SIGUIENDO
		elif lejos <= distancia_frenar and absf(falta) < deg_to_rad(6):
			estado = Estado.REPOSO
		var meta := 0.0
		if estado == Estado.SIGUIENDO:
			# mira primero; camina cuando ya la tiene más o menos adelante
			if lejos > distancia_frenar:
				meta = (velocidad_correr if lejos > lejos_para_correr else velocidad) * clampf(remap(absf(falta), deg_to_rad(35), deg_to_rad(90), 1.0, 0.0), 0.0, 1.0)
			var vuelta := clampf(falta * 6.0, -giro, giro) * delta
			_rapidez = move_toward(_rapidez, meta, 16.0 * delta)
			var paso := global_basis.z * _rapidez * delta
			if not _mover(paso, vuelta) and not (_rapidez > 0.1 and _mover(paso, 0.0)) and not _mover(Vector3.ZERO, vuelta):
				# la tiene pegada al costado y no puede girar: se abre para hacer lugar
				_mover(-d.normalized() * velocidad * 0.6 * delta, 0.0)
		else:
			_rapidez = 0.0
	# el andar acompaña lo que se movió de verdad, no lo que quiso moverse
	var real := antes.distance_to(global_position) / delta + absf(angle_difference(angulo_antes, rotation.y)) / delta * 1.3 * TAMANO
	if real > 0.2:
		modelo.reproducir("caminar")
		return clampf(real / (2.0 * TAMANO), 0.5, 3.4)
	modelo.reproducir("reposo", 0.3)
	return 1.0


## En la segunda fase se para de costado, con la pinza sana adelante y la tierna atrás.
func _perfil() -> float:
	return deg_to_rad(Ataques.TIERNA_PERFIL) if fase == 2 and _lejos_de_ella() < distancia_seguir + 1.5 else 0.0


## Quiere ir hacia la araña y hace un rato que no avanza ni gira: quedó encajado entre el vidrio y una roca, donde las pinzas
## no lo dejan darse vuelta. Devuelve si ahora le toca salir de ahí.
func _atascado(delta: float) -> bool:
	if _t_salir > 0.0:
		_t_salir -= delta
		return true
	var quiere := not _arriba and _lejos_de_ella() > distancia_seguir + 1.0 and is_instance_valid(objetivo)
	if not quiere or global_position.distance_to(_ancla.origin) > 0.5 or absf(angle_difference(rotation.y, _ancla.basis.get_euler().y)) > 0.3:
		_ancla = Transform3D(Basis(Vector3.UP, rotation.y), global_position)
		_t_atascado = 0.0
		return false
	_t_atascado += delta
	if _t_atascado < ATASCADO:
		return false
	_t_atascado = 0.0
	_t_salir = SALE_DURA
	return true


## Encoge las pinzas (no chocan) y camina hacia el centro, dándose vuelta.
func _salir_del_rincon(delta: float) -> void:
	$ChoquePinzas.disabled = true
	estado = Estado.SIGUIENDO
	var hacia := ((_terrario.global_position if _terrario else Vector3.ZERO) - global_position) * Vector3(1, 0, 1)
	var angulo := rotation.y + clampf(angle_difference(rotation.y, atan2(hacia.x, hacia.z)) * 6.0, -giro, giro) * delta
	for g: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var lugar := _adentro(global_position + hacia.normalized().rotated(Vector3.UP, g) * velocidad * delta, angulo)
		if not _estorba(lugar, angulo):
			global_position = lugar
			rotation.y = angulo
			return
	# apretado del todo entre una roca y el vidrio: la pasa rozando, y no para hasta quedar libre
	var rozando := _adentro(global_position + hacia.normalized() * velocidad * delta, angulo)
	if not _estorba(rozando, angulo, CAPAS_ESTORBO & ~CAPA_ESCENARIO):
		global_position = rozando
		rotation.y = angulo
		if _estorba(rozando, angulo):
			_t_salir = maxf(_t_salir, delta * 2.0)


## Se mueve y gira solo si en el lugar nuevo no pisa a nadie. Devuelve si pudo.
func _mover(paso: Vector3, vuelta: float) -> bool:
	var angulo := rotation.y + vuelta
	var lugar := _adentro(global_position + paso, angulo)
	if _estorba(lugar, angulo):
		if not _estorba(global_position, rotation.y):
			return _rodear(paso)
		# ya estaban encimados (cayó encima): solo vale alejarse
		if not objetivo or vuelta != 0.0 or lugar.distance_to(objetivo.global_position) <= global_position.distance_to(objetivo.global_position):
			if not _sale_del_escenario(paso, lugar, angulo):
				return false
		elif _estorba(lugar, angulo, SIN_ARANA) and not _sale_del_escenario(paso, lugar, angulo, SIN_ARANA):
			return false  # alejándose de ella tampoco se mete en el escenario
	global_position = lugar
	rotation.y = angulo
	return true


## Si lo que le corta el paso es del escenario, se corre de costado para darle la vuelta.
func _rodear(paso: Vector3) -> bool:
	if paso.length() < 0.001 or _estorba(_adentro(global_position + paso, rotation.y), rotation.y, CAPAS_ESTORBO & ~CAPA_ESCENARIO):
		return false
	for intento in 2:  # sigue para el mismo lado mientras pueda: si no, iría y vendría en el lugar
		for g: float in [0.7, 1.2, 1.7, 2.1]:
			var lugar := _adentro(global_position + paso.rotated(Vector3.UP, g * _rodeo) * 0.8, rotation.y)
			if not _estorba(lugar, rotation.y) and lugar.distance_to(global_position) > paso.length() * 0.3:
				global_position = lugar
				return true
		_rodeo = -_rodeo
	return false


## Encimado solo con algo del escenario (salió de abajo de la arena): puede ir para el centro.
## "otros" es con qué no se puede encimar ahí: si no, con nadie más que el escenario.
func _sale_del_escenario(paso: Vector3, lugar: Vector3, angulo: float, otros := CAPAS_ESTORBO & ~CAPA_ESCENARIO) -> bool:
	if otros != SIN_ARANA and _estorba(lugar, angulo, otros):
		return false
	var centro := _terrario.global_position if _terrario else Vector3.ZERO
	return paso.length() < 0.001 or lugar.distance_to(centro) < global_position.distance_to(centro)


func _estorba(lugar: Vector3, angulo: float, capas := CAPAS_ESTORBO) -> bool:
	var t := Transform3D(Basis(Vector3.UP, angulo), lugar)
	for f in _formas:
		if f.disabled:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = f.shape
		q.transform = t * f.transform
		q.collision_mask = capas
		q.exclude = [get_rid()]
		if get_world_3d().direct_space_state.intersect_shape(q, 1):
			return true
	return false


## El lugar más cercano donde el escorpión entero queda dentro del terrario.
func _adentro(lugar: Vector3, angulo: float, contorno: Array[Vector2] = []) -> Vector3:
	if not _terrario:
		return lugar
	var caja := Rect2()
	var escala := 1.0
	if contorno.is_empty():
		contorno = CONTORNO
		escala = TAMANO
	for i in contorno.size():
		var p := contorno[i].rotated(-angulo) * escala
		caja = Rect2(p, Vector2.ZERO) if i == 0 else caja.expand(p)
	var a := _terrario.global_position + Terrario.INTERIOR.position
	var b := a + Terrario.INTERIOR.size
	lugar.x = clampf(lugar.x, a.x + MARGEN - caja.position.x, b.x - MARGEN - caja.end.x)
	lugar.z = clampf(lugar.z, a.z + MARGEN - caja.position.y, b.z - MARGEN - caja.end.y)
	return lugar


func _altura_del_suelo() -> float:
	var suma := 0.0
	for d: Vector3 in [Vector3.ZERO, Vector3(1.2, 0, 1.2), Vector3(-1.2, 0, 1.2), Vector3(1.2, 0, -1.2), Vector3(-1.2, 0, -1.2)]:
		suma += modelo._suelo_en(global_transform * (d * TAMANO))
	return suma / 5.0


# ---- golpes

func _al_golpear(golpe: Golpe) -> void:
	if vida.actual <= 0.0 or estado == Estado.MUERTO:
		return
	if _entrada:
		_cortar_entrada()
		estado = Estado.REPOSO
	_contar_corte(golpe)
	var cambia := false
	var cortada := _lastimar_parte(golpe)
	if fase == 1 and (cortada or vida.actual <= vida.maxima * FASE2_DESDE):
		_fase_dos()
		cambia = true
	elif fase == 2 and cortada:
		_fase_tres()
		cambia = true
	if fase == 2 and vida.actual <= vida.maxima * FASE3_DESDE:
		_fase_tres()
		cambia = true
	if cambia:  # le duele: se sacude un rato, pase lo que pase
		Sonidos.tocar(self, "escorpion_chillido", 0.0, 1.0 if fase == 2 else 0.85)
		_terminar_enterrar()
		_soltar_ataque()
		if colas:
			colas.soltar_todo()
		postura.reponer()
		estado = Estado.GOLPEADO
		_t_golpe = CAMBIO_FASE
		_rugir = CON_PAUSAS
		_toca_aire = CON_PAUSAS
		_sin_reaccion = Ataques.ENTRE_REACCIONES * REACCION_FASE[fase - 1]
		modelo.reproducir("golpe_recibido", 0.05, true)
		if cortada:
			_perder_postura()
			_rematado = true
			_t_desviado = Ataques.POSTURA_ROTA - PARTE_ABRE
			get_tree().call_group("camara_accion", "sacudir", 0.35)
		return
	if _lastimar_tierna(golpe):  # se le quiebra: cae, y le vuelve a brotar
		Sonidos.tocar(self, "escorpion_chillido", 0.0, 1.0)
		_soltar_pedazo("pinza_R")
		modelo.pinza_derecha = 0.02
		_t_pinza = 0.0
		_dolida = -1.0
		_perder_postura()
		_rematado = true
		_t_desviado = Ataques.POSTURA_ROTA - PARTE_ABRE
		get_tree().call_group("camara_accion", "sacudir", 0.35)
		return
	if golpe.postura > 0.0:
		_gastar_sin_romper(golpe.postura)
	if golpe.corta and _cortar_ataque():
		return
	if estado == Estado.AIRE:
		_cortes_aire += 1
		if _cortes_aire >= Ataques.AIRE_CORTES:
			_t_aire = 0.0
		return
	if estado == Estado.ENTERRANDO:  # con la cola clavada no se encoge: es el momento de pegarle
		return
	if golpe.clava:
		Sonidos.tocar(self, "escorpion_chillido", 1.0, 0.95)
		return
	# mientras ataca o está tambaleando, los cortes no lo interrumpen
	if estado in [Estado.ATACANDO, Estado.DESVIADO, Estado.ESCUPIENDO, Estado.LATIGANDO, Estado.EMPUJANDO] or _sin_reaccion > 0.0:
		return
	_sin_reaccion = Ataques.ENTRE_REACCIONES * REACCION_FASE[fase - 1]
	estado = Estado.GOLPEADO
	Sonidos.tocar(self, "escorpion_amenaza", 2.0, 1.15)
	_t_golpe = modelo.animacion.get_animation("golpe_recibido").length
	modelo.reproducir("golpe_recibido", 0.05, true)


## El Vendaval lo puede correr: parado en el piso y sin estar en medio de otra cosa que lo mueva.
func se_corre() -> bool:
	return estado in [Estado.REPOSO, Estado.GOLPEADO, Estado.DESVIADO] and vida.actual > 0.0


## Le entró un cargado especial en medio de un ataque, hasta enfurecido: lo suelta y se sacude. Devuelve si tenía algo que cortar.
func _cortar_ataque() -> bool:
	if estado not in [Estado.ATACANDO, Estado.ENTERRANDO, Estado.ESCUPIENDO, Estado.LATIGANDO, Estado.AGARRANDO, Estado.EMPUJANDO]:
		return false
	_soltar_agarrada(Vector3.ZERO)
	_terminar_enterrar()
	_soltar_ataque()
	_furia = false
	if colas:
		colas.soltar_todo()
	estado = Estado.GOLPEADO
	_t_golpe = Golpe.CORTA_DURA
	_pausa = Golpe.CORTA_DURA + Ataques.DESCANSO_DESVIADO
	_sin_reaccion = Ataques.ENTRE_REACCIONES * REACCION_FASE[fase - 1]
	modelo.reproducir("golpe_recibido", 0.05, true)
	Sonidos.tocar(self, "escorpion_chillido", 0.0, 1.12)
	get_tree().call_group("camara_accion", "sacudir", 0.25)
	return true


## Le pegaron en la parte que se le puede cortar en esta fase. Devuelve si con este golpe se la cortaron.
func _lastimar_parte(golpe: Golpe) -> bool:
	if fase > PARTE_AGUANTA.size() or not golpe.zona or String(golpe.zona.name) not in PARTE_ZONAS[fase - 1]:
		return false
	var aguanta: float = PARTE_AGUANTA[fase - 1]
	var antes := _dano_parte
	_dano_parte += golpe.dano
	if antes < aguanta / 2.0 and _dano_parte >= aguanta / 2.0 and _dano_parte < aguanta:
		_chorrear(golpe.punto)
		Sonidos.tocar(self, "escorpion_quiebra", -5.0, 1.25)
	return _dano_parte >= aguanta


func _morir() -> void:
	_cortar_entrada()
	_soltar_agarrada(Vector3.ZERO)
	_terminar_enterrar()
	if colas:
		colas.soltar_todo()
	if not con_despedida:
		for c in crias:
			if is_instance_valid(c):
				c.vida.recibir(Golpe.new(10.0))
	estado = Estado.MUERTO
	modelo.gestos = {}
	_soltar_ataque()
	modelo.quitar_zonas()
	if con_despedida:
		_crias_pendientes = 0
		adios = MuerteEscorpion.new()
		add_child(adios)
		adios.empezar(self, crias, _ultima_cria)
		murio.emit()
		return
	modelo.reproducir("muerte", 0.1, true)
	Sonidos.tocar(self, "escorpion_muerte")
	murio.emit()


# ---- telaraña

## La araña deja la tela quieta en el aire. Acá se la apoya sobre la parte que tocó, para que se mueva con ella.
func _al_pegar_tela(punto: Vector3, normal: Vector3, contra: Node3D) -> void:
	if contra != self or _arana.telarana.telas.is_empty():
		return
	var tela: Node3D = _arana.telarana.telas.back()
	var lugar: Node3D = modelo.esqueleto
	var boca: Vector3 = _arana.global_transform * TelaranaArana.BOCA
	var hacia := (punto - boca).normalized()
	var q := PhysicsRayQueryParameters3D.create(boca, punto + hacia * 2.5, 4)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r and r.collider in modelo.zonas:
		lugar = r.collider
		tela.global_position = r.position + normal * 0.05
	tela.reparent(lugar)


# ---- segunda fase

func _fase_dos() -> void:
	fase = 2
	_dano_parte = 0.0
	velocidad *= FASE2_RAPIDEZ
	velocidad_correr *= FASE2_RAPIDEZ
	giro *= FASE2_RAPIDEZ
	_espera_enterrar = 1.5
	_tirar_sombrero()
	_cortar_pinza()


## El sombrero se suelta, cae dando vueltas al piso y al rato desaparece.
func _tirar_sombrero() -> void:
	var sombrero: Node3D = modelo.sombrero_nodo
	if not is_instance_valid(sombrero):
		return
	var donde := sombrero.global_transform
	sombrero.get_parent().remove_child(sombrero)
	get_parent().add_child(sombrero)
	sombrero.global_transform = donde
	if is_instance_valid(modelo.barbijo):
		modelo.barbijo.queue_free()
	# vuela a un costado de la cabeza, afuera de las patas, y queda apoyado en el ala
	var lado := 1.0 if azar.randf() < 0.5 else -1.0
	var piso := global_transform * (Vector3(lado * azar.randf_range(2.4, 3.0), 0, azar.randf_range(2.6, 3.4)) * TAMANO)
	if modelo.limites.size != Vector3.ZERO:
		piso.x = clampf(piso.x, modelo.limites.position.x + 1.5, modelo.limites.end.x - 1.5)
		piso.z = clampf(piso.z, modelo.limites.position.z + 1.5, modelo.limites.end.z - 1.5)
	piso.y = _suelo_bajo(Vector3(piso.x, global_position.y + 1.0, piso.z)) + 0.08 * TAMANO
	var cae := sombrero.create_tween()
	cae.tween_property(sombrero, "global_position:y", donde.origin.y + 1.2 * TAMANO, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	cae.tween_property(sombrero, "global_position:y", piso.y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var t := sombrero.create_tween()
	t.set_parallel()
	t.tween_property(sombrero, "global_position:x", piso.x, 0.6)
	t.tween_property(sombrero, "global_position:z", piso.z, 0.6)
	t.tween_property(sombrero, "rotation", Vector3(0.08, sombrero.rotation.y + azar.randf_range(-2, 2), TAU * lado + 0.06), 0.6)
	t.chain().tween_interval(4.0)
	t.chain().tween_property(sombrero, "scale", Vector3.ONE * 0.01, 0.5)
	t.chain().tween_callback(sombrero.queue_free)


func _quiere_enterrar() -> bool:
	if fase < 2 or _espera_enterrar > 0.0 or _arriba or not _hay_a_quien():
		return false
	var d := objetivo.global_position - global_position
	if Vector2(d.x, d.z).length() < ENTERRAR_DESDE:
		return false
	# la clava atrás: con el vidrio cerca lo pasaría
	if _adentro(global_position, rotation.y, [Vector2(0, -ENTERRAR_ATRAS), Vector2.ZERO] as Array[Vector2]).distance_to(global_position) > 0.5:
		return false
	_espera_enterrar = ENTERRAR_CADA * 0.3  # si esta vez no sale, prueba de nuevo en un rato
	return azar.randf() < ENTERRAR_PROBABILIDAD


func _empezar_enterrar() -> void:
	estado = Estado.ENTERRANDO
	_t_enterrar = 0.0
	_pego_enterrado = false
	_espera_enterrar = ENTERRAR_CADA
	Sonidos.tocar(self, "escorpion_escarba")
	modelo.reproducir("reposo", 0.2)


func _enterrar(delta: float) -> void:
	_t_enterrar += delta
	var t := _t_enterrar
	var aviso := ENTERRAR_BAJA
	var sale := aviso + ENTERRAR_AVISO
	var arriba := sale + ENTERRAR_SALE
	var baja := arriba + ENTERRAR_ARRIBA
	var suelta := baja + ENTERRAR_TRABADO
	var fin := suelta + ENTERRAR_VUELVE
	modelo.enterrada = clampf(t / ENTERRAR_BAJA, 0.0, 1.0) if t < suelta else clampf(1.0 - (t - suelta) / ENTERRAR_VUELVE, 0.0, 1.0)
	if t >= aviso and not _grieta:
		_donde_sale = objetivo.global_position if is_instance_valid(objetivo) else global_position
		_donde_sale.y = _suelo_bajo(_donde_sale)
		_grieta = _crear_grieta()
		_grieta.global_position = _donde_sale + Vector3.UP * 0.08
		var entra: Vector3 = colas.punta(0) if colas else modelo.hueso_en_mundo("aguijon").origin
		entra.y = global_position.y  # la punta ya está abajo de la arena
		PisoRoto.golpear(get_parent(), entra, 1.6)
	if _grieta and t < sale:
		var s := 0.25 + 0.75 * clampf((t - aviso) / ENTERRAR_AVISO, 0.0, 1.0)
		_grieta.scale = Vector3(s, 1, s)
	if t >= sale and not _pua:
		_pua = _crear_pua()
		_pua.global_position = _donde_sale
		Sonidos.tocar(self, "escorpion_pua")
		_grieta.hide()  # el aviso ya pasó: queda la marca
		PisoRoto.golpear(get_parent(), _donde_sale, ENTERRAR_RADIO * 1.6)
		get_tree().call_group("camara_accion", "sacudir", 0.18)
		_pinchar()
	if _pua:
		var alto := clampf((t - sale) / ENTERRAR_SALE, 0.0, 1.0) if t < baja else clampf(1.0 - (t - baja) / 0.15, 0.0, 1.0)
		_pua.scale = Vector3(1, maxf(alto, 0.001), 1)
		_pua.visible = alto > 0.01
	if t >= fin:
		_terminar_enterrar()
		_descansar()


## El aguijón sale: pega una vez a la araña si está encima de la grieta y en el piso.
func _pinchar() -> void:
	if _pego_enterrado or not is_instance_valid(objetivo):
		return
	var d := objetivo.global_position - _donde_sale
	if objetivo is Arana and d.y < 1.5 and Respuesta.acierta(objetivo, Respuesta.Cual.SALIR, d, Vector2(d.x, d.z).length(), ENTERRAR_RADIO):
		_pego_enterrado = true
		Respuesta.premiar(objetivo, self)
		return
	if Vector2(d.x, d.z).length() > ENTERRAR_RADIO or d.y > 1.5 or objetivo.get("pegada"):
		return
	var v := objetivo.get("vida") as Vida
	if not v:
		return
	_pego_enterrado = true
	var g := Golpe.new(ENTERRAR_DANO, 1.5, self)
	g.desviable = false
	v.recibir(g)


func _terminar_enterrar() -> void:
	modelo.enterrada = 0.0
	if _grieta:
		_grieta.queue_free()
		_grieta = null
	if _pua:
		_pua.queue_free()
		_pua = null


func _suelo_bajo(punto: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(punto + Vector3.UP * 0.5, punto + Vector3.DOWN * 30.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else 0.0


## La grieta del aviso: un disco oscuro con borde de tierra que crece debajo de la araña.
func _crear_grieta() -> MeshInstance3D:
	var disco := CylinderMesh.new()
	disco.top_radius = ENTERRAR_RADIO
	disco.bottom_radius = ENTERRAR_RADIO
	disco.height = 0.02
	disco.radial_segments = 9
	var tierra := StandardMaterial3D.new()
	tierra.albedo_color = Color("3b2418")
	tierra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disco.material = tierra
	var m := MeshInstance3D.new()
	m.mesh = disco
	m.top_level = true
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## La púa: un aguijón enorme que sale del piso.
func _crear_pua() -> MeshInstance3D:
	var cono := CylinderMesh.new()
	cono.top_radius = 0.02
	cono.bottom_radius = 0.5 * TAMANO
	cono.height = ENTERRAR_ALTO
	cono.radial_segments = 10
	var color := StandardMaterial3D.new()
	color.albedo_color = Color("b8c23a")
	color.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	cono.material = color
	var malla := MeshInstance3D.new()
	malla.mesh = cono
	malla.position.y = ENTERRAR_ALTO / 2.0
	var base := MeshInstance3D.new()
	base.top_level = true
	base.add_child(malla)
	add_child(base)
	EstiloComic.agregar_tinta(malla, 0, 2.6, 5.6)
	return base


# ---- pedazos que se le caen

## Suelta una copia del pedazo que pierde: cae al piso dando tumbos y al rato se hunde en la arena.
func _soltar_pedazo(hueso: String) -> void:
	Sonidos.tocar(self, "escorpion_quiebra")
	var corte: Vector3 = modelo.hueso_en_mundo(hueso).origin
	var p: Node3D = modelo.pedazo(hueso, get_parent())
	var cae := corte.y - _suelo_bajo(corte) - 0.25 * TAMANO  # el pedazo está a esta altura: lo baja eso
	var t := p.create_tween()
	t.set_parallel()
	t.tween_property(p, "global_position:y", p.global_position.y - cae, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(p, "global_position:x", p.global_position.x + azar.randf_range(-1.2, 1.2), 0.6)
	t.tween_property(p, "global_position:z", p.global_position.z + azar.randf_range(-1.2, 1.2), 0.6)
	t.tween_property(p, "rotation:y", p.rotation.y + azar.randf_range(-1.0, 1.0), 0.6)
	t.chain().tween_interval(8.0)
	t.chain().tween_property(p, "global_position:y", p.global_position.y - cae - 3.0 * TAMANO, 2.0)
	t.chain().tween_callback(p.queue_free)
	_chorrear(corte)


## Un salpicón de sangre verde donde se le cortó algo.
func _chorrear(donde: Vector3) -> void:
	var gotas := CPUParticles3D.new()
	var bola := SphereMesh.new()
	bola.radius = 0.09 * TAMANO
	bola.height = 0.18 * TAMANO
	bola.radial_segments = 6
	bola.rings = 3
	var verde := StandardMaterial3D.new()
	verde.albedo_color = Color("8fd43a")
	verde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bola.material = verde
	gotas.mesh = bola
	gotas.amount = 26
	gotas.one_shot = true
	gotas.explosiveness = 0.9
	gotas.lifetime = 0.9
	gotas.direction = Vector3.UP
	gotas.spread = 70.0
	gotas.initial_velocity_min = 3.0
	gotas.initial_velocity_max = 6.5
	gotas.gravity = Vector3.DOWN * 14.0
	add_child(gotas)
	gotas.top_level = true
	gotas.global_position = donde
	gotas.emitting = true
	get_tree().create_timer(1.5).timeout.connect(gotas.queue_free)


## La araña le cortó la pinza derecha. Le vuelve a brotar una nueva, chiquita al principio y más
## grande que la de antes al final, pero tierna: con el caparazón a medio armar. Mientras no crece, no la usa.
func _cortar_pinza() -> void:
	_soltar_pedazo("pinza_R")
	modelo.estrenar_pinza()
	modelo.pinza_derecha = 0.02
	_t_pinza = 0.0


func _crecer_pinza(delta: float) -> void:
	if _t_pinza < 0.0:
		return
	_t_pinza += delta
	var s := clampf((_t_pinza - 1.0) / PINZA_CRECE, 0.0, 1.0)  # un segundo sin nada, después brota
	modelo.pinza_derecha = lerpf(0.02, PINZA_NUEVA, smoothstep(0.0, 1.0, s))
	if s >= 1.0:
		_t_pinza = -1.0


func _puede(nombre: String) -> bool:
	if nombre == "latigos":
		return colas and colas.crecida >= 1.0
	if nombre == "embestida":
		return _espera_embestida <= 0.0
	if nombre in ["pinzazo", "tenaza"] and modelo.pinza_derecha < 0.7:
		return false
	if (nombre == "aguijonazo" or nombre in DE_COLA) and fase >= 3:  # ese aguijón ya no está
		return false
	if nombre == "codazo_R" and modelo.pinza_derecha < 0.7:
		return false
	return true


# ---- tercera fase

func _fase_tres() -> void:
	fase = 3
	_dano_parte = 0.0
	velocidad *= FASE3_RAPIDEZ
	velocidad_correr *= FASE3_RAPIDEZ
	giro *= FASE3_RAPIDEZ
	_partir_cola()
	_espera_crias = 0.6
	_crias_pendientes = CRIAS_AL_EMPEZAR


## Se le parte la cola: se cae la punta con el aguijón y del muñón salen las dos colas látigo.
func _partir_cola() -> void:
	_soltar_pedazo("cola4")
	modelo.cola_entera = 0.001
	for z: ZonaGolpeable in modelo.zonas.duplicate():
		if z.name in ["zona_cola4", "zona_cola5", "zona_aguijon"]:
			modelo.zonas.erase(z)
			z.get_parent().queue_free()
	colas = ColasLatigo.new()
	add_child(colas)
	for l in colas.latigos:
		l.filo.impacto.connect(func(_z: ZonaGolpeable, g: Golpe) -> void: Impacto.mostrar(get_parent(), g))


## La punta de lo que le quedó de cola, de donde salen las dos nuevas.
func _base_colas() -> Transform3D:
	var t: Transform3D = modelo.hueso_en_mundo("cola3")
	return Transform3D(t.basis, t * Vector3(0, 0.85, 0))


func _mover_colas(delta: float) -> void:
	if not colas:
		return
	colas.enterrada = modelo.enterrada
	var a := objetivo.global_position if is_instance_valid(objetivo) else global_position + global_basis.z * 5.0
	colas.actualizar(delta, _base_colas(), a)
	# las zonas propias taparían a la araña: se apagan mientras cortan
	for z: ZonaGolpeable in modelo.zonas:
		z.collision_layer = 0
	colas.mover_filos()
	if estado != Estado.MUERTO:
		for z: ZonaGolpeable in modelo.zonas:
			z.collision_layer = 4


var _salto_ras := false


func _empezar_latigo() -> void:
	_soltar_ataque()
	estado = Estado.LATIGANDO
	_t_accion = 0.0
	_hechos = 0
	_alzados = 0
	_cuantos = Ataques.LATIGOS
	modelo.reproducir("reposo", 0.2)


func _cuando_pega(k: int) -> float:
	return LATIGO_AVISO + k * LATIGO_ENTRE + (LATIGO_RAS_ESPERA if _es_al_ras(k) else 0.0)


## El último: la llave de la tercera fase.
func _es_al_ras(k: int) -> bool:
	return k == Ataques.LATIGOS - 1


## Una cola se alza (aviso), latigazo, y la otra ya viene alzándose atrás.
func _latiguear(delta: float) -> float:
	delta *= _apuro()
	_t_accion += delta
	_mirarla(delta)
	if _alzados < _cuantos and _t_accion >= maxf(_cuando_pega(_alzados) - LATIGO_AVISO * (1.0 if _alzados == 0 or _es_al_ras(_alzados) else 0.6), 0.0):
		if _es_al_ras(_alzados) and is_instance_valid(objetivo):
			colas.tender(_alzados % 2, objetivo.global_position)
		else:
			colas.alzar(_alzados % 2)
		_alzados += 1
	if _hechos == _cuantos - 1 and _es_al_ras(_hechos) and _alzados == _cuantos and is_instance_valid(objetivo):
		if _t_accion < _cuando_pega(_hechos):
			if _t_accion < _cuando_pega(_hechos) - 0.12:
				colas.apuntar_ras(_hechos % 2, objetivo.global_position)
		else:
			var g := Golpe.new(LATIGO_RAS_DANO, 1.4, self)
			g.desviable = false
			colas.al_ras(_hechos % 2, g)
			Sonidos.tocar(self, "escorpion_latigo", 2.0, 0.8)
			_hechos += 1
			_salto_ras = false
	elif _hechos == _cuantos and _t_accion < _cuando_pega(_cuantos - 1) + ColasLatigo.RAS_DURA and not _salto_ras and objetivo is Arana:
		# le pasa por abajo: cuenta cuando la punta está de su lado
		var d := objetivo.global_position - global_position
		var p: Vector3 = colas.punta((_cuantos - 1) % 2) - global_position
		if absf(angle_difference(atan2(d.x, d.z), atan2(p.x, p.z))) < 0.3 and objetivo.global_position.y - global_position.y > LATIGO_RAS_ALTO \
				and Respuesta.acierta(objetivo, Respuesta.Cual.SALTAR, -d, Vector2(d.x, d.z).length(), LATIGO_ALCANCE):
			_salto_ras = true
			Respuesta.premiar(objetivo, self)
			if estado != Estado.LATIGANDO:
				return 1.0
	elif _hechos < _cuantos and _t_accion >= _cuando_pega(_hechos) and is_instance_valid(objetivo):
		var meta := objetivo.global_position
		if objetivo is CharacterBody3D:
			meta += (objetivo as CharacterBody3D).get_real_velocity().limit_length(Ataques.ANTICIPA_HASTA) * 0.12
		var g := Golpe.new(LATIGO_DANO, 1.3, self)
		g.desviable = true
		colas.latigazo(_hechos % 2, meta + Vector3.UP * 0.4, g)
		Sonidos.tocar(self, "escorpion_latigo")
		_hechos += 1
	if _t_accion >= _cuando_pega(_cuantos - 1) + 0.6:
		colas.soltar_todo()
		_seguir_patron()
	return 1.0


## Gira hacia la araña mientras avisa.
func _mirarla(delta: float) -> void:
	if not is_instance_valid(objetivo):
		return
	var d := objetivo.global_position - global_position
	var vuelta := clampf(angle_difference(rotation.y, atan2(d.x, d.z)) * 9.0, -giro, giro) * delta
	_mover(Vector3.ZERO, vuelta)


# ---- veneno

func _quiere_escupir() -> bool:
	if _espera_veneno > 0.0 or not _hay_a_quien():
		return false
	if _arriba:
		var boca := objetivo.global_position - _boca(0)
		var libre: bool = objetivo.get("pegada") or Vector2(boca.x, boca.z).length() >= ALEJARSE_DE_ARRIBA - 0.3
		return _t_arriba >= VENENO_ARRIBA and libre
	if _pausa > 0.0:
		return false
	var d := objetivo.global_position - global_position
	if Vector2(d.x, d.z).length() < VENENO_LEJOS:
		return false
	_espera_veneno = 1.5  # si esta vez no, prueba de nuevo en un rato
	return azar.randf() < VENENO_PROBABILIDAD


func _empezar_escupir() -> void:
	estado = Estado.ESCUPIENDO
	_t_accion = 0.0
	_hechos = 0
	_cuantos = VENENO_CUANTOS
	_espera_veneno = VENENO_CADA * (1.0 if fase == 1 else 0.7)
	if colas:
		colas.alzar(0)
		colas.alzar(1)
	else:
		modelo.reproducir("escupir", 0.12, true)


## Alza el aguijón sobre el lomo, lo apunta y escupe.
func _escupir(delta: float) -> float:
	_t_accion += delta
	if _t_accion < VENENO_AVISO:
		_mirarla(delta)
	while _hechos < _cuantos and _t_accion >= VENENO_AVISO + _hechos * VENENO_ENTRE:
		_largar_chorro(_hechos)
		_hechos += 1
	if _t_accion >= VENENO_AVISO + _cuantos * VENENO_ENTRE + 0.35:
		if colas:
			colas.soltar_todo()
		modelo.reproducir("reposo", 0.3)
		_descansar()
	if colas:
		return 1.0
	return VENENO_POSE / Ataques.CUADROS / VENENO_AVISO if _t_accion < VENENO_AVISO else 0.0


## Por dónde sale el veneno: la punta del aguijón, o de cada cola látigo.
func _boca(i: int) -> Vector3:
	if colas:
		return colas.punta(i % 2)
	return modelo.hueso_en_mundo("aguijon") * Vector3(0, 1.35, 0.32)


func _largar_chorro(i: int) -> void:
	if not is_instance_valid(objetivo):
		return
	var desde := _boca(i)
	var a := objetivo as Node3D
	var centro := a.global_position + a.global_basis.y * 0.5
	var corre := Vector3.ZERO
	if a is CharacterBody3D:
		corre = (a as CharacterBody3D).get_real_velocity().limit_length(6.0)
	var tiempo := clampf(desde.distance_to(centro) / VENENO_VELOCIDAD, 0.2, 0.7)
	if _arriba and not a.get("pegada"):  # parada arriba de algo: se la tira en globo, que suba más que ella y le caiga encima
		var g := Veneno.GRAVEDAD
		var cima := maxf(centro.y, desde.y) + 2.2
		if modelo.limites.size != Vector3.ZERO:  # que no choque con la tapa del terrario
			cima = maxf(minf(cima, modelo.limites.end.y - 0.6), maxf(centro.y, desde.y) + 0.3)
		tiempo = (sqrt(2.0 * g * (cima - desde.y)) + sqrt(2.0 * g * (cima - centro.y))) / g
	var meta := centro + corre * tiempo
	# en abanico: uno a donde va, y los otros a los costados
	var lado := (meta - desde).cross(Vector3.UP).normalized()
	meta += lado * [0.0, 1.4, -1.4][i % 3]
	Veneno.lanzar(get_parent(), desde, meta, tiempo, VENENO_DANO, self, a)
	Veneno.fogonazo(get_parent(), desde, (meta - desde).normalized())
	Sonidos.tocar(self, "escorpion_veneno")


## Las estrellitas de aviso del veneno y de los latigazos, en la punta que va a pegar.
func _avisar() -> void:
	if estado == Estado.ESCUPIENDO:
		var s := 1.0 - (VENENO_AVISO - _t_accion) / Ataques.DESTELLO
		_destellos[0].mostrar(_boca(0), Ataques.COLOR_DESVIABLE, s)
	elif estado == Estado.LATIGANDO and _hechos < _cuantos:
		var s := 1.0 - (_cuando_pega(_hechos) - _t_accion) / Ataques.DESTELLO
		_destellos[0].mostrar(colas.punta(_hechos % 2), Ataques.COLOR_NO_DESVIABLE if _es_al_ras(_hechos) else Ataques.COLOR_DESVIABLE, s)
	elif estado == Estado.EMPUJANDO and not _empujo:
		var s := 1.0 - (_falta_embestida() if _embiste else Ataques.EMPUJA_AVISO - _t_empuje) / Ataques.DESTELLO
		for i in 2:
			var arma: Array = Ataques.LISTA.tenaza.armas[i]
			_destellos[i].mostrar(modelo.hueso_en_mundo(arma[0]) * (arma[2] as Vector3), Ataques.COLOR_DESVIABLE, s)


# ---- crías

var _crias_pendientes := 0


func _cuidar_crias(delta: float) -> void:
	var habia := crias.size()
	for c in crias:
		if is_instance_valid(c) and c.muerta():
			_ultima_cria = c.global_position
	crias = crias.filter(func(c: Node3D) -> bool: return is_instance_valid(c) and not c.muerta())
	if fase < 3 or estado == Estado.MUERTO:
		return
	if habia > 0 and crias.is_empty() and _crias_pendientes <= 0:
		_enfurece = true
		_espera_crias = CRIAS_CADA
	if _toca_aire or estado == Estado.AIRE:  # recién bajan cuando termina de tomar aire: antes no dejarían comer
		return
	_espera_crias -= delta
	if _espera_crias > 0.0:
		return
	if _crias_pendientes > 0:
		_bajar_cria()
		_crias_pendientes -= 1
		_espera_crias = 0.35
	elif crias.is_empty() and not _enfurece and not _furia:
		_crias_pendientes = CRIAS_AL_EMPEZAR


# ---- la furia

## Le mataron a todas: se alza, chilla y arranca su combo más largo.
func _empezar_furia() -> void:
	_enfurece = false
	_furia = true
	_furia_contestados = 0
	_dolida = -1.0
	_empezar_amenaza()
	Sonidos.tocar(self, "escorpion_chillido", 4.0, 0.8)
	get_tree().call_group("camara_accion", "sacudir", 0.3)


## Enfurecido no corta el combo aunque se le escape: si está lejos se le tira encima. Al final queda agotado.
func _seguir_furia() -> void:
	if _es_el_ultimo() or not _hay_a_quien() or _esta_arriba():
		var aguanto := _furia_contestados >= Ataques.FURIA_AGUANTA
		_perder_postura()
		_rematado = not aguanto
		_t_desviado = Ataques.POSTURA_ROTA - (Ataques.FURIA_ABRE if aguanto else Ataques.FURIA_CANSA)
		return
	var sigue: String = _pasos[_paso + 1]
	if sigue != "latigos" and _lejos_de_ella() >= Ataques.EMBISTE_DESDE and _le_llega("embestida"):
		sigue = "embestida"
	if sigue != "latigos" and not _puede(sigue) and sigue != "embestida":  # sin la pinza derecha, con la otra
		sigue = "zurdazo"
	_paso += 1
	_empezar_golpe(sigue)


## A qué velocidad va: más lento con las crías alrededor, más rápido enfurecido.
func _apuro() -> float:
	if _furia:
		return Ataques.FURIA_RITMO
	return Ataques.CRIAS_RITMO if fase >= 3 and crias else 1.0


## Una cría salta del lomo al piso, a un costado, y sale corriendo hacia la araña.
func _bajar_cria() -> void:
	var c: Node3D = Cria.new()
	get_parent().add_child(c)
	c.vestir(modelo.cria())
	c.objetivo = objetivo
	c.limites = modelo.limites
	var lomo := global_transform * (Vector3(0, 2.2, -1.0) * TAMANO)
	c.global_position = lomo
	var lado := 1.0 if crias.size() % 2 == 0 else -1.0
	var donde := global_transform * (Vector3(lado * azar.randf_range(2.2, 3.2), 0, azar.randf_range(-2.0, 1.0)) * TAMANO)
	donde = modelo.limites.get_center() if modelo.limites.size != Vector3.ZERO and not modelo.limites.has_point(Vector3(donde.x, modelo.limites.get_center().y, donde.z)) else donde
	donde.y = _suelo_bajo(donde)
	c.saltar_a(donde)
	crias.append(c)


# ---- personalidad

func _quiere_amenazar() -> bool:
	if not CON_PAUSAS or not _hay_a_quien():
		return false
	var d := objetivo.global_position - global_position
	if not _vio and Vector2(d.x, d.z).length() < AMENAZA_VE:
		_vio = true
		return true
	if _arriba and _espera_veneno > 1.0 and _espera_amenaza <= 0.0:
		_espera_amenaza = AMENAZA_ARRIBA
		return true
	return false


func _empezar_amenaza() -> void:
	_soltar_ataque()
	estado = Estado.AMENAZANDO
	_t_amenaza = 0.0
	modelo.reproducir("amenaza", 0.15, true)
	Sonidos.tocar(self, "escorpion_amenaza", 3.0, 0.85)  # un gruñido más grave y fuerte que el de cada ataque
	if colas:
		colas.alzar(0)
		colas.alzar(1)


func _amenazar(delta: float) -> void:
	_t_amenaza += delta
	if modelo.cola_tendida < 0.4:  # con la cola todavía a la rastra, al girar barrería el portal
		_mirarla(delta)
	# las pinzas chasquean tres veces mientras está alzado
	var antes := fmod(_t_amenaza - delta, 0.42)
	if _t_amenaza > 0.3 and _t_amenaza < AMENAZA_DURA - 0.3 and fmod(_t_amenaza, 0.42) < antes:
		Sonidos.tocar(self, "escorpion_chasquido")
	if _furia and _t_amenaza >= Ataques.FURIA_AVISO:
		colas.soltar_todo()
		_termino_de_entrar()
		hacer_patron("furia")
		return
	if _t_amenaza >= AMENAZA_DURA:
		if colas:
			colas.soltar_todo()
		modelo.reproducir("reposo", 0.3)
		_termino_de_entrar()
		_descansar()
		_pausa = maxf(_pausa, 0.25)
		if _toca_aire:
			tomar_aire()


## Lo que lo hace parecer vivo, por encima de la animación: respira, chasquea las pinzas, tiembla el
## aguijón y mastica con los quelíceros. En la amenaza se alza y abre las pinzas.
func _gesticular(delta: float) -> void:
	if estado == Estado.MUERTO:
		modelo.gestos = {}
		return
	_t_vida += delta
	var quieto := estado == Estado.REPOSO or estado == Estado.SIGUIENDO
	if quieto:
		_proximo_chasquido -= delta
		if _proximo_chasquido <= 0.0:
			_proximo_chasquido = azar.randf_range(CHASQUIDO_CADA.x, CHASQUIDO_CADA.y)
			_chasquido = 0.0
			Sonidos.tocar(self, "escorpion_chasquido")
	var abre := 0.0
	if _chasquido >= 0.0:  # dos chasquidos rápidos
		_chasquido += delta
		abre = maxf(sin(_chasquido / 0.13 * PI), 0.0)
		if _chasquido >= 0.26:
			_chasquido = -1.0
	var alza := 0.0
	if estado == Estado.AMENAZANDO:
		alza = smoothstep(0.0, 0.3, _t_amenaza) * (1.0 - smoothstep(AMENAZA_DURA - 0.35, AMENAZA_DURA, _t_amenaza))
		abre = maxf(abre, absf(sin(_t_amenaza / 0.42 * PI)) * alza)
	# con la araña agarrada: la levanta, la sacude, y al tirarla baja de golpe
	var sube := 0.0
	if estado == Estado.AGARRANDO:
		sube = 1.0 + 0.15 * sin(_t_agarre * TAU * 5.0) * smoothstep(Ataques.AGARRE_SUBE, Ataques.AGARRE_SUBE + 0.1, _t_agarre)
	_levanta = move_toward(_levanta, sube, delta * (1.0 / Ataques.AGARRE_SUBE if sube > 0.0 else 9.0))
	var junta := estado == Estado.CUBIERTO or estado == Estado.EMPUJANDO and not _empujo
	_cruza = move_toward(_cruza, 1.0 if junta else 0.0, delta * (8.0 if junta or estado != Estado.EMPUJANDO else 20.0))
	var tira := sin(clampf((_t_empuje - Ataques.EMPUJA_AVISO) / 0.3, 0.0, 1.0) * PI) if estado == Estado.EMPUJANDO else 0.0
	modelo.position.z = 1.1 * TAMANO * tira - 0.35 * TAMANO * _cruza * float(estado == Estado.EMPUJANDO)  # se echa atrás y embiste
	var sostiene := smoothstep(0.0, 1.0, minf(_levanta, 1.0)) + maxf(_levanta - 1.0, 0.0)
	var respira := sin(_t_vida * TAU * 0.8) * 0.08 if estado == Estado.AIRE else sin(_t_vida * TAU * 0.55) * 0.025 if quieto or estado == Estado.AMENAZANDO else 0.0
	var tiembla := sin(_t_vida * TAU * 7.0) * (0.06 + 0.1 * alza) if quieto or estado == Estado.AMENAZANDO else 0.0
	if al_borde() and estado != Estado.DESVIADO:  # no da más: todo el cuerpo le tiembla
		respira += sin(_t_vida * TAU * 9.0) * 0.035
		tiembla += sin(_t_vida * TAU * 11.0) * 0.12
	var codo: float = Ataques.LISTA.get(ataque, {}).get("codo", 0.0) if estado == Estado.ATACANDO else 0.0
	_codo = move_toward(_codo, codo, delta * 5.0)
	modelo.gestos = {
		"cuerpo": Basis(Vector3.RIGHT, respira - 0.4 * alza + 0.4 * sostiene + 0.12 * _cruza),
		"brazo_L": Basis(Vector3.BACK, -0.35 * _cruza + Ataques.CODO_ABRE * maxf(_codo, 0.0)) * Basis(Vector3.RIGHT, 0.6 * alza + 0.6 * sostiene + 0.35 * _cruza),
		"brazo_R": Basis(Vector3.BACK, 0.35 * _cruza + Ataques.CODO_ABRE * minf(_codo, 0.0)) * Basis(Vector3.RIGHT, 0.6 * alza + 0.6 * sostiene + 0.35 * _cruza),
		"antebrazo_L": Basis(Vector3.RIGHT, 0.5 * _cruza),
		"antebrazo_R": Basis(Vector3.RIGHT, 0.5 * _cruza),
		"dedo_L": Basis(Vector3.RIGHT, 0.55 * abre),
		"dedo_R": Basis(Vector3.RIGHT, 0.55 * abre),
		"quelicero_L": Basis(Vector3.RIGHT, sin(_t_vida * TAU * 3.0) * 0.2),
		"quelicero_R": Basis(Vector3.RIGHT, sin(_t_vida * TAU * 3.0 + 1.5) * 0.2),
		"aguijon": Basis(Vector3.RIGHT, tiembla),
	}


## Lo que se crea recién en medio de la pelea, para prepararlo de entrada (estilo/precarga.gd). Solo se dibuja.
func precargar(en: Node3D) -> void:
	var veneno: Node3D = Veneno.lanzar(en, Vector3.UP, Vector3(0, 0, 2), 1.0, 0.0, self, null)
	veneno._dejar_charco(Vector3.UP, veneno.create_tween())
	Veneno.fogonazo(en, Vector3.UP, Vector3.FORWARD)
	en.add_child(Cria.new())
	en.add_child(ColasLatigo.new())
