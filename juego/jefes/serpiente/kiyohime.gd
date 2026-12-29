class_name Kiyohime
extends CharacterBody3D
## Kiyohime, la serpiente enroscada sobre su campana. En la fase 1 no deja el tesoro: es de esos jefes gigantes que pelean desde un
## lugar, y lo que va y viene es la cabeza, la cola y el cuerpo que se desenrolla para llegar más lejos.
##
## Pelea en combos fijos, que se aprenden, y elige según dónde está la araña: a media distancia la muerde con desprecio; a un
## costado la barre con la cola; pegada a la campana la echa a campanazos; si se queda lejos le tira piedras; y si le
## pegaron mucho pierde la paciencia. Si le desviaron algún golpe del combo, la cabeza queda en el piso: ese es el turno de
## la araña. Si no, sigue peleando. En el cuerpo la hoja pica. Los combos van apareciendo de a poco.
## A media vida se le cae la máscara, se le desata el obi y abre la capucha: suelta la campana y la persigue por todo el
## terrario, siempre alzada como una cobra. Cada tantos combos vuelve a la campana a descansar, y ahí se le puede pegar gratis.
## Los movimientos están en combate_kiyohime.gd y furia_kiyohime.gd, y los números en ataques_kiyohime.gd.

signal se_presento

const CAPA := 8
## La presentación corta, al pelear de nuevo: duerme con la cabeza sobre la campana, la levanta, y sisea. La primera vez es
## la larga (entrada_kiyohime.gd).
const SALUDO := 2.6
const DESPIERTA := 0.7
## Cuánto espera entre un combo y otro, al principio y cuando le queda poca vida.
const ESPERA := Vector2(0.8, 0.4)
## Las distancias, desde la campana: pegada, a un costado (radianes desde el frente, y hasta dónde llega la cola), y lejos.
const PEGADA := 9.0
const COSTADO := 0.85
const COSTADO_LEJOS := 17.0
const LEJOS := 22.0
const LEJOS_RATO := 1.4
## Desde qué parte de la vida suma combos: la leyenda, y perder la paciencia. Y cuándo puede encadenar dos.
const APRENDE := 0.88
const SE_CANSA := 0.80
const ENCADENA := 0.65
const ENCADENA_CADA := 0.4
## Cuánta vida le tienen que sacar para que pierda la paciencia.
const PACIENCIA := 130.0
## Lo que entra de un corte en el cuerpo, y a cuánto de la cabeza cuenta como la cabeza.
const CUERPO_DANO := 0.08
const CERCA_CABEZA := 3.0
## Cuánto queda en el piso sin postura, y cuánto más si la mordida pasó de largo.
const POSTURA_ROTA := 3.4
const DE_LARGO := 1.1
const CAE := 0.32
## Suelta, hasta cuánto al costado de para dónde iba puede caer la cabeza, en radianes.
const CAE_COSTADO := 1.0
## Qué tan rápido vuelve a la rosca.
const VUELVE := 34.0
const CASI := 6.0
## Con la araña lejos se calienta bajo su lámpara: la postura le vuelve más rápido.
const AL_CALOR := 2.5
## El choque de la rosca: el radio, y los tramos que quedaron afuera cuando está quieta.
const ROSCA := 5.0
const TRAMOS := 19
const TRAMO := 4
## Más rápido que esto para el costado, un tramo no choca.
const LATIGO := 14.0
const ANCHO_REMATE := 2.4
## El cambio de fase: desde qué parte de la vida, cuánto dura, y cuándo cae la máscara, se desata el obi y abre la capucha.
const FASE2_DESDE := 0.5
const MUDA := 3.3
const MUDA_MASCARA := 0.55
const MUDA_OBI := 1.15
const MUDA_CAPUCHA := 1.75
## La fase 2: a cuánto le da vueltas y qué tan rápido, cuánto espera, y desde qué parte de la vida abraza.
const RONDA := 14.0
const RONDA_VA := 10.0
const RONDA_ACELERA := 14.0
const RONDA_CABEZA := 6.0
const ESPERA2 := Vector2(0.95, 0.5)
const CERCA2 := 14.0
const LEJOS2 := 23.0
const ABRAZA := 0.25
## Cada cuántos combos vuelve a la campana a descansar y cuánto se queda; y cómo se le enrosca: el radio al empezar y al terminar,
## qué tan rápido, cuánto gira por lo menos, y cuánto puede tardar.
const DESCANSA_CADA := 3
const DESCANSA := 2.0
const VUELTA_RADIO := Vector2(4.4, 3.6)
const VUELTA_VA := 32.0
const VUELTA_ACELERA := 50.0
const VUELTA_CUANTO := TAU * 2.6
const VUELTA_TOPE := 7.0

@export var se_mueve := true
@export var ataca := true

## Muere con su escena (muerte_kiyohime.gd). Lo pone pelea.gd.
var con_despedida := false
var adios: MuerteKiyohime
var entrada: EntradaKiyohime
## La máscara, ya en el piso.
var mascara: Node3D

var fase := 1
var estado := "vigila"
var azar := RandomNumberGenerator.new()
var _t := 0.0
var _dura := 1.0
var _lejos := 0.0            # cuánto hace que la araña está lejos
var _enojo := 0.0            # cuánta vida le sacaron desde la última vez que perdió la paciencia
var _ultimo := ""
var _antes_de_ese := ""
var _encadeno := false
var _desviada := false       # le desviaron algún golpe de este combo
var _cuantos := 0            # cuántos combos lleva, y en cuál hizo cada uno por última vez
var _cuando := {}
var _rematada := false
var _acostada := Vector3.ZERO  # dónde queda la cabeza en el piso
var _mira := Vector3.BACK
var _sacude := 0.0
var _cabeza_va := Vector3.ZERO
var _firme := false
var _tramo_en := PackedVector3Array()
var _cabeza_en := Vector3.INF
var _choque_rosca := CollisionShape3D.new()
var _choque_tramos: Array[CollisionShape3D] = []
var _choque_cabeza := CollisionShape3D.new()
var _suena_campana := 0.0
var _hizo := 0               # cuánto va del cambio de fase
var _lado := 1.0             # para dónde le da la vuelta
var _van := 0                # la fase 2: cuántos combos hizo desde que descansó
var _rodeo := 0.0            # cuánto lleva dado alrededor de la campana, en radianes
var _cansada := false        # está descansando en la campana

var zonas := ZonasKiyohime.new()
var combate: CombateKiyohime

@onready var vida: Vida = $Vida
@onready var modelo: ModeloKiyohime = $Modelo
@onready var campana: CampanaKiyohime = $Campana
@onready var pecho: Marker3D = $Pecho
@onready var postura := Postura.new(vida)


func _ready() -> void:
	vida.defensa = _defender
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(_caer)
	vida.suena = "golpe_carne"
	add_child(zonas)
	zonas.armar(modelo, vida)
	combate = CombateKiyohime.new(self)
	add_child(combate)
	_armar_choques()
	_dura = ESPERA.x


## Dónde la espera la araña en la entrada larga: ahí tiene que bajar del techo.
func donde_baja() -> Vector3:
	return to_global(Vector3(EntradaKiyohime.ARANA.x, 0, EntradaKiyohime.ARANA.y))


func entrar(otra_vez: bool) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not otra_vez and arana:
		_pasar("entrada", INF)
		entrada = EntradaKiyohime.new()
		add_child(entrada)
		entrada.empezar(self, arana)
		return
	modelo.lleva = Vector3(0, 8.6, 2.4)
	modelo.lleva_mira = Vector3(0.25, -0.12, 1.0)
	_pasar("entrada", SALUDO)


func _physics_process(delta: float) -> void:
	if adios and adios.duro and _firme:
		return
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	velocity = Vector3.ZERO
	_t += delta
	_sacude = move_toward(_sacude, 0.0, delta * 5.0)
	if vida.actual > 0.0 and arana:
		if fase == 1 and _parte() <= FASE2_DESDE and (estado in ["vigila", "abierto"] or estado == "descanso" and _t > 0.5):
			_mudar()
		var lejos := fase == 1 and _distancia(arana) > LEJOS
		_lejos = _lejos + delta if lejos else 0.0
		postura.actualizar(delta * (AL_CALOR if lejos and estado == "vigila" else 1.0))
		modelo.mirar_a = arana.global_position + Vector3.UP * 0.9
		if estado == "ataque":
			if not combate.pasar(delta, arana) and estado == "ataque":
				_termino_combo(arana)
		else:
			_comportarse(delta, arana)
	elif adios:
		adios.pasar(delta)
	elif estado == "ataque":
		combate.cortar()
		_acostar(0.0)
		_pasar("descanso", 1.5)
	if estado != "ataque":
		_aflojar(delta)
	modelo.posar(delta)
	zonas.pasar()
	_chocar(arana)
	_mover_campana(delta)
	# lo que mira la cámara: entre la campana y la cabeza, sin seguirle cada sacudón
	var c := modelo.cuerpo.cabeza.origin
	var medio := Vector3(c.x * 0.6, 4.4, c.z * 0.6)
	if fase == 2:
		medio = Vector3((c.x + modelo.cuerpo.guia.x) * 0.5, 4.4, (c.z + modelo.cuerpo.guia.y) * 0.5)
	pecho.position = pecho.position.lerp(medio, 1.0 - exp(-(2.5 if fase == 1 else 4.0) * delta))


func _comportarse(delta: float, arana: Arana) -> void:
	match estado:
		"entrada":
			if entrada:
				if not entrada.pasar(delta):
					entrada = null
					_pasar("vigila", ESPERA.x)
				return
			modelo.quietud = 1.0 if _t < DESPIERTA else 0.0
			if _t >= DESPIERTA:
				modelo.lleva = Vector3.INF
			if _t >= 1.5:
				modelo.boca = smoothstep(0.0, 0.2, _t - 1.5) * smoothstep(1.0, 0.7, _t - 1.5)
				if _t - delta < 1.5:
					Sonidos.tocar(self, "serpiente_sisea", 8.0, 0.8)
			if _t >= _dura:
				se_presento.emit()
				_pasar("vigila", ESPERA.x)
		"muda":
			_cambiar(delta)
		"ronda":
			_rondar(delta, arana)
			if _t >= _dura and ataca and arana.vida.actual > 0.0:
				if _van >= DESCANSA_CADA:
					_van = 0
					_rodeo = 0.0
					_pasar("vuelve", 0.0)
				else:
					_van += 1
					_decidir_furiosa(arana)
		"vuelve":
			_volver_a_la_campana(delta)
		"vigila":
			if modelo.cuerpo.afuera() > 0.0:
				modelo.cuerpo.volver(delta, VUELVE)
				if modelo.cuerpo.afuera() > CASI:  # primero vuelve a su lugar
					_t = minf(_t, _dura - 0.4)
			if _t >= _dura and ataca and arana.vida.actual > 0.0:
				_decidir(arana)
		"descanso", "abierto", "rota":
			var va := minf(_t / CAE, 1.0)
			_bajar_cabeza(delta, 7.0 if estado == "descanso" else 13.0)
			modelo.boca = 0.0 if estado == "descanso" else 0.35 * va
			if _cansada:  # jadea
				modelo.boca = va * (0.16 + 0.12 * sin(_t * 9.0))
			if _t >= _dura:
				_cansada = false
				Sonidos.tocar(self, "serpiente_escamas", 3.0)
				_levantarse()


# ---- elegir

func _parte() -> float:
	return vida.actual / vida.maxima


func _distancia(arana: Arana) -> float:
	return ((arana.global_position - global_position) * Vector3(1, 0, 1)).length()


func _decidir(arana: Arana) -> void:
	var d := to_local(arana.global_position)
	var lejos := Vector2(d.x, d.z).length()
	var costado := absf(atan2(d.x, d.z))
	var colgada := arana.pegada and d.y > CombateKiyohime.COLGADA
	if _enojo >= PACIENCIA and _parte() < SE_CANSA and lejos > PEGADA * 0.7:
		_enojo = 0.0
		atacar("paciencia")
	elif lejos > LEJOS:
		if _lejos >= LEJOS_RATO:
			atacar("fuera")
	elif colgada:
		atacar("fuera" if _ultimo == "desprecio" and lejos > PEGADA else "desprecio")
	elif lejos < PEGADA:
		atacar("tesoro")
	elif costado > COSTADO and lejos < COSTADO_LEJOS and not (_ultimo == "bicho" and _antes_de_ese == "bicho"):
		atacar("bicho")
	elif _parte() < APRENDE and _ultimo != "leyenda" and (_antes_de_ese != "leyenda" or azar.randf() < 0.4):
		atacar("leyenda")
	else:
		atacar("desprecio")


func atacar(cual: String) -> void:
	_antes_de_ese = _ultimo
	_ultimo = cual
	_desviada = false
	_cuantos += 1
	_cuando[cual] = _cuantos
	_pasar("ataque", 0.0)
	combate.empezar(cual, _combos()[cual])


func _combos() -> Dictionary:
	return AtaquesKiyohime.FASE1 if fase == 1 else AtaquesKiyohime.FASE2


func _termino_combo(arana: Arana) -> void:
	var descansa: float = _combos()[combate.nombre].descansa
	if combate.de_largo:
		descansa += DE_LARGO
	combate.cortar()
	if fase == 1 and not _desviada and _parte() < ENCADENA and not _encadeno and _ultimo in ["desprecio", "bicho", "tesoro"] and azar.randf() < ENCADENA_CADA:
		_encadeno = true
		_decidir(arana)
		if estado == "ataque":
			return
	_encadeno = false
	if not _desviada:  # nadie la frenó: no se queda ahí
		_levantarse()
		return
	_acostar(0.0)
	_pasar("descanso", descansa)


## Vuelve a su tesoro; suelta, a darle vueltas a la araña.
func _levantarse() -> void:
	modelo.cuerpo.rapidez_cuello = 40.0
	if fase == 2:
		_lado = -_lado
		_pasar("ronda", lerpf(ESPERA2.y, ESPERA2.x, _parte() * 2.0))
		return
	modelo.lleva = Vector3.INF
	_pasar("vigila", lerpf(ESPERA.y, ESPERA.x, _parte()))


# ---- la fase 2

func _mudar() -> void:
	combate.cortar()
	postura.reponer()
	_hizo = 0
	modelo.quietud = 0.0
	if not modelo.lleva.is_finite():
		modelo.lleva = modelo.cuerpo.cabeza_en
		modelo.lleva_mira = modelo.cuerpo.cabeza_mira
	modelo.cuerpo.rapidez_cuello = 60.0
	_pasar("muda", MUDA)


## Se sacude hasta que se le cae la máscara; el obi se desata; y se alza entera, con la capucha abierta.
func _cambiar(delta: float) -> void:
	var c := modelo.cuerpo
	if c.afuera() > 0.0:
		c.volver(delta, VUELVE)
	var frente := Vector3(modelo.lleva_mira.x, 0, modelo.lleva_mira.z).normalized()
	var donde := Vector3(0, 9.4, 0) + frente * 4.0
	if _t < MUDA_OBI:
		donde += Vector3(sin(_t * 26.0), 0.3 * sin(_t * 19.0), 0) * 1.1 * smoothstep(0.1, 0.4, _t)
	else:
		donde += Vector3.UP * 5.0 * smoothstep(MUDA_OBI, MUDA_CAPUCHA, _t)
	var va := 1.0 - exp(-8.0 * delta)
	modelo.lleva = modelo.lleva.lerp(donde, va)
	modelo.lleva_mira = modelo.lleva_mira.slerp((frente + Vector3.DOWN * 0.15).normalized(), va)
	c.estira = lerpf(c.estira, 1.0 + 0.35 * smoothstep(MUDA_OBI, MUDA_CAPUCHA, _t), va)
	modelo.boca = smoothstep(MUDA_CAPUCHA - 0.1, MUDA_CAPUCHA + 0.1, _t) * smoothstep(MUDA - 0.1, MUDA - 0.5, _t)
	if _hizo == 0 and _t >= MUDA_MASCARA:
		_hizo = 1
		Sonidos.tocar(self, "madera_cruje", 12.0, 0.9)
		Sonidos.tocar(self, "corte", 2.0, 0.8)
		_tirar_mascara()
	elif _hizo == 1 and _t >= MUDA_OBI:
		_hizo = 2
		Sonidos.tocar(self, "tela_tira", 6.0, 0.5)
		modelo.soltar("obi")
	elif _hizo == 2 and _t >= MUDA_CAPUCHA:
		_hizo = 3
		create_tween().tween_property(modelo, "capucha", 1.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sonidos.tocar(self, "serpiente_sisea", 10.0, 0.6)
		sonar_campana()
		Sonidos.tocar(self, "serpiente_campana", 0.0, 0.8)
		OndaCalor.largar(get_parent(), to_global(Vector3(0, 6, 0)), 16.0)
		get_tree().call_group("camara_accion", "sacudir", 0.35)
	elif _t >= _dura:
		fase = 2
		combate.queue_free()
		combate = FuriaKiyohime.new(self)
		add_child(combate)
		_soltarse()
		_ultimo = ""
		_antes_de_ese = ""
		_enojo = 0.0
		_pasar("ronda", 1.2)


## Deja la campana: anda suelta por todo el terrario.
func _soltarse() -> void:
	var c := modelo.cuerpo
	c.soltar()
	modelo._enroscada = false
	c.tesoro = Vector2.INF
	c.encaja = func(q: Vector2) -> Vector2: return adentro(q)
	var zona := Terrario.INTERIOR.grow(-1.8)  # el cuello y la cabeza tampoco se meten en el vidrio
	c.vidrio = Rect2(zona.position.x - position.x, zona.position.z - position.z, zona.size.x, zona.size.z)


func _tirar_mascara() -> void:
	var suelta := modelo.pedazo("antifaz")
	mascara = suelta
	modelo.soltar("mascara")
	add_child(suelta)
	var x := modelo.cuerpo.cabeza
	var de := x.origin + x.basis.x * 1.2
	var frente := Vector3(x.basis.z.x, 0, x.basis.z.z).normalized()
	var hasta := Vector3(x.origin.x, 0.35, x.origin.z) + frente * 5.0 + x.basis.x * 2.0
	suelta.position = de
	var cae := create_tween()
	cae.tween_method(func(s: float) -> void:
		suelta.position = de.lerp(hasta, s) * Vector3(1, 0, 1) + Vector3.UP * lerpf(de.y, hasta.y, s * s)
		suelta.rotation = Vector3(-PI * 0.5 * s, 5.0 * s, 0), 0.0, 1.0, 0.7)
	cae.tween_callback(Sonidos.tocar.bind(self, "golpe_caparazon", 2.0, 1.2))


## Le da vueltas alzada, sin sacarle los ojos de encima.
func _rondar(delta: float, arana: Arana) -> void:
	var c := modelo.cuerpo
	var ella := to_local(arana.global_position)
	var p := Vector2(ella.x, ella.z)
	var d := c.guia - p
	var lejos := d.length()
	d = d / lejos if lejos > 0.1 else Vector2(0, -1)
	if se_mueve:
		c.ondula = move_toward(c.ondula, 0.8, delta * 0.6)
		var meta := p + d.rotated(_lado * 0.55) * RONDA
		var cabe := adentro(meta, 7.0)
		if cabe.distance_to(meta) > 5.0:
			_lado = -_lado if _t > 0.6 and _t - delta <= 0.6 else _lado
		meta = cabe
		if fase == 2 and meta.distance_to(Vector2(campana.position.x, campana.position.z)) < 5.0:
			meta = p + d * RONDA * 0.7
		c.acelera = RONDA_ACELERA
		c.avanzar(delta, meta, RONDA_VA)
	# la onda pasa por abajo, y ella queda derecha
	var base := Vector3(c.guia.x, c.vertebras[CuerpoSerpiente.AIRE].origin.y, c.guia.y)
	var hacia := Vector3(ella.x - base.x, 0, ella.z - base.z).normalized()
	var donde := base + hacia * 3.0 + Vector3.UP * (8.6 + 0.4 * sin(_t * 3.0)) + hacia.cross(Vector3.UP) * 0.8 * sin(_t * 2.1)
	var va := 1.0 - exp(-5.0 * delta)
	if not modelo.lleva.is_finite():
		modelo.lleva = c.cabeza_en
	if _t <= delta * 1.5:
		_cabeza_va = Vector3.ZERO
	_cabeza_va += ((donde - modelo.lleva) * RONDA_CABEZA * RONDA_CABEZA - _cabeza_va * 2.0 * RONDA_CABEZA) * delta
	modelo.lleva += _cabeza_va * delta
	modelo.lleva_mira = c.cabeza_mira.slerp((ella + Vector3.UP - donde).normalized(), va)
	c.rapidez_cuello = 60.0


## Como en la fase 1: según dónde está la araña. De los que sirven ahí, el que hace más que no usa.
func _decidir_furiosa(arana: Arana) -> void:
	var ella := to_local(arana.global_position)
	var lejos := Vector2(ella.x, ella.z).distance_to(modelo.cuerpo.guia)
	var puede: Array[String] = []
	if arana.pegada and ella.y > CombateKiyohime.COLGADA:
		puede = ["cobra", "cintas"]
	elif lejos > LEJOS2:
		puede = ["caida", "persecucion"]
	elif lejos > CERCA2:
		puede = ["persecucion", "cintas"]
	else:
		puede = ["cobra", "cintas"]
	if _parte() < ABRAZA and not arana.pegada and _antes_de_ese != "abrazo":
		puede.push_front("abrazo")
	puede.sort_custom(func(a: String, b: String) -> bool: return _cuando.get(a, 0) < _cuando.get(b, 0))
	atacar(puede[0])


## Va hasta su campana, se le enrosca entera, y termina mirando para afuera.
func _volver_a_la_campana(delta: float) -> void:
	var c := modelo.cuerpo
	var centro := Vector2(campana.position.x, campana.position.z)
	var antes := c.guia - centro
	c.acelera = VUELTA_ACELERA
	c.ondula = move_toward(c.ondula, 0.0, delta)
	var radio := lerpf(VUELTA_RADIO.x, VUELTA_RADIO.y, minf(_rodeo / VUELTA_CUANTO, 1.0))
	c.rodear(delta, centro, radio, VUELTA_VA)
	var ahora := c.guia - centro
	if ahora.length() < radio + 2.0:
		_rodeo += absf(antes.angle_to(ahora))
	var frente := Vector3(c.rumbo.x, 0, c.rumbo.y)
	var base := Vector3(c.guia.x, c.vertebras[CuerpoSerpiente.AIRE].origin.y, c.guia.y)
	var cansada := smoothstep(VUELTA_CUANTO - TAU, VUELTA_CUANTO, _rodeo)  # la cabeza se le va cayendo
	var donde := base + frente * lerpf(4.0, 6.5, cansada) + Vector3.UP * lerpf(7.0, 4.0, cansada)
	var va := 1.0 - exp(-6.0 * delta)
	modelo.lleva = (modelo.lleva if modelo.lleva.is_finite() else c.cabeza_en).lerp(donde, va)
	modelo.lleva_mira = c.cabeza_mira.slerp((frente + Vector3.DOWN * 0.3 * cansada).normalized(), va)
	c.rapidez_cuello = 60.0
	if _rodeo > VUELTA_CUANTO and c.rumbo.y > 0.8 or _t > VUELTA_TOPE:
		_cansada = true
		sonar_campana()
		Sonidos.tocar(self, "serpiente_campana", -2.0, 0.7)
		_acostar(0.0)
		_pasar("descanso", CAE + DESCANSA)


# ---- la cabeza en el piso

## Elige dónde la apoya: cerca de donde la tiene, al alcance del cuello, y nunca adentro de la rosca ni del vidrio.
func _acostar(saca: float) -> void:
	var c := modelo.cuerpo
	var base := Vector2(c.guia.x, c.guia.y)
	var p := Vector2(c.cabeza.origin.x, c.cabeza.origin.z)
	var d := p - base
	d = d.normalized() if d.length() > 1.0 else c.rumbo
	var largo := clampf(p.distance_to(base) + saca, 8.6, 10.0)
	if fase == 2:  # el cuello sale para adelante: para atrás no llega a apoyarla
		d = _donde_cae(base, d, largo)
	p = base + d * largo
	if fase == 1 and p.length() < ROSCA + 4.5:
		p = (p.normalized() if p.length() > 0.5 and p.y > 0.0 else Vector2(0, 1)) * (ROSCA + 4.5)
	if c.aprieta < 1.0 and p.distance_to(c.anillo) < 6.0:  # quedó hecha un nudo: la cabeza va para afuera
		p = c.anillo + (p - c.anillo).normalized() * 7.0
	p = adentro(p)
	_acostada = Vector3(p.x, 1.05, p.y)
	var mira := Vector3(p.x - base.x, 0, p.y - base.y)
	_mira = (mira.normalized() + Vector3(0, -0.04, 0)).normalized()
	c.rapidez_cuello = 40.0


## Para dónde la deja caer: lo más cerca de donde la tenía, adelante de ella, y sin que el vidrio le acorte el cuello.
func _donde_cae(base: Vector2, d: Vector2, largo: float) -> Vector2:
	var rumbo := modelo.cuerpo.rumbo
	var a := clampf(rumbo.angle_to(d), -CAE_COSTADO, CAE_COSTADO)
	var mejor := rumbo.rotated(a)
	var lejos := 0.0
	for i in 9:
		var prueba := rumbo.rotated(lerpf(a, -CAE_COSTADO if a > 0.0 else CAE_COSTADO, i / 8.0))
		var cabe := adentro(base + prueba * largo).distance_to(base)
		if cabe > lejos + 0.3:
			lejos = cabe
			mejor = prueba
	return mejor


func _bajar_cabeza(delta: float, rapidez: float) -> void:
	var c := modelo.cuerpo
	if fase == 2:  # si el cuerpo todavía venía resbalando, la apoya más adelante: con el cuello junto caería de punta
		var d := Vector2(_acostada.x, _acostada.z) - c.guia
		if d.length() < 8.6:
			var p := adentro(c.guia + (d if d.length() > 1.0 else c.rumbo).normalized() * 8.6)
			_acostada = Vector3(p.x, _acostada.y, p.y)
	var desde := modelo.lleva if modelo.lleva.is_finite() else c.cabeza_en
	var va := 1.0 - exp(-rapidez * delta)
	modelo.lleva = desde.lerp(_acostada + Vector3.UP * 0.35 * _sacude, va)
	var hacia := _mira.normalized().rotated(Vector3.UP, 0.12 * _sacude)
	modelo.lleva_mira = hacia if c.cabeza_mira.distance_to(hacia) < 0.002 else c.cabeza_mira.normalized().slerp(hacia, va)
	var falta := Vector2(_acostada.x, _acostada.z).distance_to(c.guia) - 9.6
	if falta > 0.0 and c.vertebras[CuerpoSerpiente.AIRE].origin.distance_to(_acostada) > 10.4:
		c.salir(delta, Vector2(_acostada.x, _acostada.z), 14.0)


## Lo que un ataque dejó puesto se va soltando solo.
func _aflojar(delta: float) -> void:
	var c := modelo.cuerpo
	modelo.peligro = move_toward(modelo.peligro, 0.0, delta * 3.0)
	c.cola_peso = move_toward(c.cola_peso, 0.0, delta * 2.0)
	c.aprieta = move_toward(c.aprieta, 1.0, delta * (0.25 if estado not in ["vigila", "ronda"] else 1.6))
	c.latigo_va = c.latigo_va.move_toward(Vector2.ZERO, delta * 8.0)
	c.estira = move_toward(c.estira, 1.0, delta * 1.2)
	if estado == "vigila":
		c.rapidez_cuello = move_toward(c.rapidez_cuello, 24.0, delta * 20.0)


# ---- que le contesten

func al_ser_desviado(golpe: Golpe) -> void:
	if golpe.de_lejos or estado != "ataque":
		return
	_desviada = true
	var g := combate.anotar_desvio()
	if g:
		gastar(g.get("postura", 1.0))


## Contestó bien el abrazo: vale como un desvío, y queda desenrollada igual.
func contestada(arana: Arana, cuanto: float) -> void:
	_desviada = true
	arana.estamina.sumar(EstaminaArana.DESVIO)
	arana.esquivo_rojo.emit(self)
	Impacto.esquive(arana.get_parent(), arana.global_position + Vector3.UP * 1.2)
	gastar(cuanto)


func le_volvio_la_piedra(donde: Vector3) -> void:
	le_volvio(donde, AtaquesKiyohime.PIEDRA_LE_HACE, AtaquesKiyohime.PIEDRA_POSTURA)


## Lo que tiró le volvió a la cabeza.
func le_volvio(donde: Vector3, dano: float, cuanto: float) -> void:
	if vida.actual <= 0.0:
		return
	var golpe := Golpe.new(dano, 1.4, get_tree().get_first_node_in_group("aranas"))
	golpe.de_lejos = true
	golpe.punto = donde
	vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)
	gastar(cuanto)


func gastar(cuanto: float) -> void:
	if estado in ["rota", "entrada", "muda"] or vida.actual <= 0.0:
		return
	if postura.gastar(cuanto):
		_romper.call_deferred()


func _romper() -> void:
	if vida.actual <= 0.0 or estado == "rota":
		return
	combate.cortar()
	_cansada = false
	_acostar(1.0)
	_rematada = false
	_sacude = 1.0
	Sonidos.tocar(self, "golpe_caparazon", 4.0, 0.7)
	Sonidos.tocar(self, "sapo_cae", 0.0, 1.0)
	get_tree().call_group("camara_accion", "sacudir", 0.3)
	_pasar("rota", POSTURA_ROTA)


## En la cabeza entra; en lo demás la hoja pica.
func _defender(golpe: Golpe) -> Golpe.Resultado:
	if estado in ["entrada", "muda"]:
		return Golpe.Resultado.IGNORADO
	if golpe.zona and not zonas.es_cabeza(golpe.zona) and golpe.punto.distance_to(to_global(modelo.cuerpo.cabeza.origin)) > CERCA_CABEZA:
		golpe.dano *= CUERPO_DANO
		golpe.duro = true
		golpe.corta = false
		golpe.suena = "sapo_piedra"
	elif golpe.zona:
		golpe.debil = true
	if fase == 1:  # con esto llega justo al cambio, nunca más abajo
		golpe.dano = minf(golpe.dano, maxf(vida.actual - vida.maxima * FASE2_DESDE, 0.0))
	return Golpe.Resultado.RECIBIDO


func _al_golpear(golpe: Golpe) -> void:
	if vida.actual <= 0.0:
		return
	if not golpe.duro:
		_enojo += golpe.dano
		_sacude = 1.0
	if golpe.postura > 0.0 and estado != "rota":
		postura.apurar(golpe.postura)
	if golpe.corta and estado == "ataque":
		_cortar_ataque.call_deferred()


func _cortar_ataque() -> void:
	if estado != "ataque":
		return
	combate.cortar()
	_acostar(0.0)
	get_tree().call_group("camara_accion", "sacudir", 0.25)
	_pasar("abierto", Golpe.CORTA_DURA)


func _caer() -> void:
	combate.cortar()
	if con_despedida and fase == 1:  # en la pelea no puede pasar: no baja de media vida sin cambiar de fase
		fase = 2
		_soltarse()
	_acostar(1.0)
	modelo.mirar_a = Vector3.INF
	modelo.quietud = 1.0
	Sonidos.tocar(self, "serpiente_sisea", 6.0, 0.6)
	Sonidos.tocar(self, "sapo_cae", 2.0, 0.9)
	get_tree().call_group("camara_accion", "sacudir", 0.3)
	_pasar("muerta", 0.0)
	if con_despedida:
		adios = MuerteKiyohime.new()
		add_child(adios)
		adios.empezar(self)
		return
	var cae := create_tween()
	cae.tween_method(func(_s: float) -> void: _bajar_cabeza(get_physics_process_delta_time(), 5.0), 0.0, 1.0, 2.0)
	modelo.apagar_ojos(2.0)
	if fase == 2:
		create_tween().tween_property(modelo, "capucha", 0.0, 1.6)


# ---- el remate (arana/remate.gd)

func se_remata() -> bool:
	return estado == "rota" and not _rematada and _t > CAE and vida.actual > 1.0


## La nuca. El remate se mide desde la cabeza, no desde la campana.
func ejes_remate() -> Transform3D:
	var c := modelo.cuerpo.cabeza
	var frente := Vector3(c.basis.z.x, 0, c.basis.z.z).normalized()
	return Transform3D(Basis(Vector3.UP.cross(frente), Vector3.UP, frente), to_global(c.origin))


func lomo() -> Vector3:
	var c := modelo.cuerpo.cabeza
	return to_global(c.origin - c.basis.z * 0.5 + Vector3.UP * 1.0)


func ancho_remate() -> float:
	return ANCHO_REMATE


func salida_remate() -> float:
	return PI * 0.5


func dejarse_rematar() -> void:
	_rematada = true
	_t = CAE
	_dura = CAE + RemateArana.TOTAL + 0.2


# ---- el lugar

## El punto más cercano donde le entra el cuerpo sin tocar el vidrio. Todo en sus ejes, visto de arriba.
func adentro(p: Vector2, borde := 2.4) -> Vector2:
	var zona := Terrario.INTERIOR
	var cabe := Rect2(zona.position.x, zona.position.z, zona.size.x, zona.size.z).grow(-borde)
	if fase == 2 and get_tree().get_first_node_in_group("terrario") is ArenaSerpiente:  # suelta, tampoco pasa por las columnas
		var aca := Vector2(position.x, position.z)
		return ArenaSerpiente.encajar((p + aca).clamp(cabe.position, cabe.end)) - aca
	return p.clamp(cabe.position - Vector2(position.x, position.z), cabe.end - Vector2(position.x, position.z))


## Dónde puede hacer el anillo: sin tocar el vidrio, ni pisar lo que queda enroscado.
func para_anillo(p: Vector2) -> Vector2:
	if fase == 1 and p.length() < ROSCA + 7.5:
		p = (p.normalized() if p.length() > 0.5 else Vector2(0, 1)) * (ROSCA + 7.5)
	return adentro(p, AtaquesKiyohime.ANILLO + 1.4)


## Dónde anda, para que la araña fijada camine y mire hacia ella. En la fase 1 está en su campana; suelta, el nodo no se mueve
## con ella: es donde mira la cámara, al ras del piso.
func donde_esta() -> Vector3:
	if fase == 1:
		return global_position
	return Vector3(pecho.global_position.x, global_position.y, pecho.global_position.z)


## La punta de la boca, en el mundo.
func boca() -> Vector3:
	var c := modelo.cuerpo.cabeza
	return to_global(c.origin + c.basis.z * 2.9)


func sonar_campana() -> void:
	_suena_campana = 1.0


func _mover_campana(delta: float) -> void:
	if adios and adios.con_campana:
		return
	_suena_campana = move_toward(_suena_campana, 0.0, delta * 0.8)
	campana.calor = 1.0 + 2.5 * _suena_campana * _suena_campana
	campana.rotation.x = 0.05 * _suena_campana * sin(_t * 38.0)


func _armar_choques() -> void:
	_tramo_en.resize(TRAMOS)
	var rosca := CylinderShape3D.new()
	rosca.radius = ROSCA
	_choque_rosca.shape = rosca
	add_child(_choque_rosca)
	for k in TRAMOS:
		var c := CollisionShape3D.new()
		var forma := CapsuleShape3D.new()
		forma.radius = 0.0
		for i in range(k * TRAMO, (k + 1) * TRAMO + 1):
			forma.radius = maxf(forma.radius, modelo.cuerpo.radios[i])
		forma.height = TRAMO + forma.radius * 2.0
		c.shape = forma
		c.disabled = true
		add_child(c)
		_choque_tramos.append(c)
	var cabeza := CapsuleShape3D.new()
	cabeza.radius = 1.0
	cabeza.height = 5.0
	_choque_cabeza.shape = cabeza
	_choque_cabeza.disabled = true
	add_child(_choque_cabeza)


## Choca todo el cuerpo: se le puede caer encima y resbalar para un costado. El tramo que viene a los latigazos no: pega, no
## empuja. Atacando, el dash pasa por abajo, y del anillo del abrazo se sale caminando: si no, el cuerpo le taparía la salida.
func _chocar(arana: Arana) -> void:
	var c := modelo.cuerpo
	var alto := 0.0
	var cuantas := 0
	for i in range(CuerpoSerpiente.AIRE, CuerpoSerpiente.CUANTAS):
		var p := c.vertebras[i].origin
		if Vector2(p.x, p.z).length() < ROSCA + 0.8:
			alto = maxf(alto, p.y + c.radios[i])
			cuantas += 1
	_choque_rosca.disabled = cuantas < 12 or fase == 2
	alto = snappedf(maxf(alto, 1.0), 0.25)
	if (_choque_rosca.shape as CylinderShape3D).height != alto:
		(_choque_rosca.shape as CylinderShape3D).height = alto
		_choque_rosca.position.y = alto / 2.0
	var firme := estado in ["descanso", "abierto", "rota", "muerta"] and _t > CAE and (not adios or adios.duro)
	var hay := firme or not estado in ["entrada", "muerta"]
	var pasa := estado == "ataque" and arana and not arana.en_aire and (combate.abrazando() or arana.salto.esquivando())
	var delta := get_physics_process_delta_time()
	for k in TRAMOS:
		var de := c.vertebras[k * TRAMO].origin
		var hasta := c.vertebras[(k + 1) * TRAMO].origin
		var medio := (de + hasta) * 0.5
		var va := medio - _tramo_en[k]
		_tramo_en[k] = medio
		var eje := (hasta - de).normalized()
		var latigo := (va - eje * va.dot(eje)).length() > LATIGO * delta
		var en_rosca := not _choque_rosca.disabled and Vector2(medio.x, medio.z).length() < ROSCA + 1.0 and medio.y < alto
		_choque_tramos[k].disabled = not hay or pasa or latigo or en_rosca
		_choque_tramos[k].transform = _entre(de, hasta)
	var cabeza := c.cabeza.origin
	_choque_cabeza.disabled = not hay or pasa or cabeza.distance_to(_cabeza_en) > LATIGO * delta
	_cabeza_en = cabeza
	_choque_cabeza.transform = _entre(cabeza - c.cabeza.basis.z, cabeza + c.cabeza.basis.z * 2.0)
	if firme and estado == "muerta" and not _firme and arana and not arana.agarrada:
		arana.salir_de_adentro.call_deferred(self)
	_firme = firme


## Para qué lado resbala quien le cayó encima, moviéndose así: cruza al otro lado si venía saltando, o baja por el que tiene
## más a mano.
func resbala_para(punto: Vector3, va: Vector3) -> Vector3:
	var c := modelo.cuerpo
	var p := to_local(punto)
	if not _choque_rosca.disabled and Vector2(p.x, p.z).length() < ROSCA + 1.0:
		return global_basis * Vector3(p.x, 0, p.z)
	var cual := 0
	for i in CuerpoSerpiente.CUANTAS:
		if c.vertebras[i].origin.distance_squared_to(p) < c.vertebras[cual].origin.distance_squared_to(p):
			cual = i
	var lado := c.vertebras[cual].basis.z.cross(Vector3.UP)
	lado.y = 0.0
	if lado.length() < 0.2:
		return global_basis * ((p - c.vertebras[cual].origin) * Vector3(1, 0, 1))
	va = global_basis.inverse() * va
	var para := va.dot(lado) if absf(va.dot(lado)) > 1.5 else (p - c.vertebras[cual].origin).dot(lado)
	return global_basis * (lado if para >= 0.0 else -lado)


## Para dónde tira a quien le quedó trabada entre dos vueltas: lejos de todo lo que tiene cerca.
func saca_para(punto: Vector3) -> Vector3:
	var p := to_local(punto)
	var medio := Vector3.ZERO
	var peso := 0.0
	for x in modelo.cuerpo.vertebras:
		var q := 1.0 / (1.0 + x.origin.distance_squared_to(p) * 0.1)
		medio += x.origin * q
		peso += q
	var para := (p - medio / peso) * Vector3(1, 0, 1)
	var cabe := adentro(Vector2(p.x, p.z) + Vector2(para.x, para.z).normalized() * 5.0, 0.0)
	para = Vector3(cabe.x - p.x, 0, cabe.y - p.z)  # y para adentro, si está contra el vidrio
	return (global_basis * para).normalized() if para.length() > 0.1 else -global_basis.z


func _entre(de: Vector3, hasta: Vector3) -> Transform3D:
	var y := (hasta - de).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), (de + hasta) * 0.5)


func _pasar(a: String, dura: float) -> void:
	estado = a
	_t = 0.0
	_dura = dura


## Lo que se crea recién en medio de la pelea, para prepararlo de entrada (estilo/precarga.gd). Solo se dibuja.
func precargar(en: Node3D) -> void:
	OndaCalor.largar(en, Vector3.ZERO, 3.0)
	en.add_child(PiedraKiyohime.new())
