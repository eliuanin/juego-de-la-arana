class_name CombateKuroyama
extends Node3D
## Lo que pasa mientras Kuroyama hace un combo: el aviso que brilla antes de cada golpe (crema se desvía, rojo no), acercarse,
## pegar, el levante, la embestida y lo que tira. Cuál toca lo decide kuroyama.gd; los momentos y los
## daños están en ataques_kuroyama.gd.

const Destello := preload("res://jefes/escorpion/destello.gd")
const CREMA := Color(1.0, 0.95, 0.72)
const ROJO := Color(1.0, 0.23, 0.18)
const AVISA := 0.35
const AVISA_ROJA := 0.62
## El golpe vale desde un poco antes hasta un poco después de su momento.
const VALE := Vector2(0.03, 0.09)
## Lo más cerca que se le pone, de centro a centro, y en qué rato antes del golpe da el paso.
const CERCA := 5.0
const PASO := Vector2(0.34, 0.04)
## Cuánto gira por segundo, y desde cuánto antes del golpe ya no corrige.
const GIRO := 5.5
const GIRO_ARRANCA := 34.0
const GIRO_FRENA := 70.0
const FIJA := 0.12
## Los golpes de adentro de un combo la aturden menos, así llega a desviar el que sigue.
const ATURDE := 0.25
## La embestida: a qué velocidad va, y desde cuánto antes de salir ya no corrige.
const CORRE := 21.0
const CORRE_FIJA := 0.10
## En cuánto llega a esa velocidad, y con cuánta sigue de largo al frenar.
const CORRE_SALE := 0.12
const CORRE_SIGUE := 5.0
## La salida falsa: a qué ángulo de ella termina el paso al costado.
const ESQUINA := 0.95
## El levante: dónde la tiene en alto, cuándo la suelta, a qué velocidad la tira y cuánto le saca al tirarla.
const EN_ALTO := Vector3(0.0, 8.3, 2.0)
const SUBE := 0.30
const SUELTA := 0.90
const LANZA := Vector2(17.0, 8.0)
const DANO_LANZA := 12.0
## Mientras vuela afuera puede tirar un hilo para salvarse: queda aturdida solo esto.
const ATURDE_LANZADA := 0.15
## El hilo que agarra: cuándo la empieza a traer, cuándo la suelta y a qué distancia.
const TRAE := Vector2(0.28, 0.50)
const TRAE_A := 5.2
## El viento que la chupa de abajo del tronco: en cuánto la trae, y cuánto queda aturdida al caer.
const CHUPA_TRAE := 0.75
const CHUPA_ATURDE := 0.15

## En la fase 2, desde el medio del cuerpo hasta ella: el cuerno va adelante.
const CERCA_2 := 6.4
## La palanca: cuánto la lleva en el cuerno, y cómo la tira.
const SUELTA_CUERNO := 0.22
const LANZA_CUERNO := Vector2(15.0, 11.0)
## El aleteo: cuánto la arrastra si no lo frena, y cuánto la va corriendo mientras junta viento.
const ARRASTRA := 15.0
const ANTES_DEL_VIENTO := 3.0
const VIENTO_LLEGA := 18.0
## Antes de cada cruce del tren se hace lugar para atrás.
const SE_ALEJA := 6.0
const LEJOS_TREN := 11.0
## Volando: hasta qué altura sube, qué tan rápido la sigue con la sombra, y desde cuánto antes de tirarse ya no la sigue.
const ALTO_VUELO := 13.0
const SIGUE_SOMBRA := 7.0
const SOMBRA_FIJA := 0.12
## Cuando la va a buscar: a cuánto se le pone, y hasta cuánto antes la sigue.
const CAZA_A := 4.6
const CAZA_FIJA := 0.16
const MEDIO_6 := 2.6
## Si la agarra afuera del ring la mete adentro, en este tiempo.
const METE := 0.75

var jefe: Kuroyama
var nombre := ""
var t := 0.0
## El golpe que está dando, o -1.
var cual := -1
var _datos := {}
var _hecho := {}
var _brillo := Destello.new()
var _golpe: Golpe
var _choco := false          # la embestida ya frenó, y si fue contra ella
var _dio := false
var _desde := Vector3.ZERO   # de dónde la levanta, o de dónde la trae
var _a := Vector3.ZERO
var _falsa := Vector3.ZERO
var _aspira: VientoChupa
var _tenida: Arana           # a quién tiene agarrada
var _con := ""               # con qué está pegando
var _volando := false
var _despega := Vector3.ZERO
var _sombra := MeshInstance3D.new()


func _init(de: Kuroyama) -> void:
	jefe = de


func _ready() -> void:
	add_child(_brillo)
	_armar_sombra()


func empezar(con: String, desde := 0.0) -> void:
	nombre = con
	t = desde
	cual = -1
	_hecho.clear()
	_choco = false
	_dio = false
	_volando = false
	_datos = AtaquesKuroyama.COMBOS.get(con, {"golpes": []})
	jefe.modelo.hacer(con, 0.18, desde)
	if con in ["arado", "volteada", "todo"]:
		Sonidos.tocar(jefe, "escorpion_amenaza", 1.0, 0.7)
	elif con in ["peso_muerto", "caza"]:
		Sonidos.tocar(jefe, "sapo_grave", 0.0, 0.8)
	if con in ["salida", "salida_falsa"]:
		Sonidos.tocar(jefe, "sapo_grave", 0.0, 0.7)
	elif con == "onda":
		Sonidos.tocar(jefe, "sapo_infla", 2.0, 0.7)
	elif con == "chupa":
		Sonidos.tocar(jefe, "sapo_infla", 6.0, 0.8)
		_aspira = VientoChupa.soplar(jefe.get_parent(), jefe, _datos.chupa + CHUPA_TRAE)


## Lo corta por la mitad. Si tenía a la araña, la suelta.
func cortar() -> void:
	nombre = ""
	_datos = {}
	cual = -1
	_brillo.hide()
	_sombra.hide()
	_volando = false
	jefe.collision_layer = Kuroyama.CAPA
	if is_instance_valid(_tenida) and _tenida.agarrada:
		_tenida.lanzar(Vector3.ZERO, jefe, false)
	_tenida = null
	if is_instance_valid(_aspira):
		_aspira.queue_free()


## Está por pegar o pegando.
func pegando() -> bool:
	return _datos.get("golpes", []).any(func(g: Array) -> bool: return g[0] > t - VALE.y and g[0] - t < 0.4)


## Un paso del combo. Devuelve si sigue.
func pasar(delta: float, arana: Arana) -> bool:
	var antes := t
	t += delta
	_avisar()
	if _tenida and nombre in ["alza", "alza6"]:
		_alzar(arana)
	_girar(delta, arana)
	_acercarse(antes, arana)
	if _datos.has("corre"):
		_embestir(delta, arana)
	if _datos.has("vuela"):
		_volar(delta, arana)
	if _tenida and nombre == "caza":
		_meter(arana)
	if _datos.has("esquina"):
		_esquinar(arana)
	if _datos.is_empty():
		return false
	var golpes: Array = _datos.golpes
	for i in golpes.size():
		if t < golpes[i][0] - VALE.x or _hecho.has("listo %d" % i):
			continue
		if _toca("golpe %d" % i):
			_empezar_golpe(i, golpes[i])
		if t > golpes[i][0] + VALE.y:
			_hecho["listo %d" % i] = true
			cual = -1
		elif golpes[i][1] == "palanca" and _la_salto(arana):
			return false
		elif _alcanza(arana, golpes[i][1]):
			_hecho["listo %d" % i] = true
			_pegar(arana, golpes[i][1])
			cual = -1
			if _datos.is_empty():
				return false
			if nombre in ["alza", "alza6"]:
				return true
		elif golpes[i][1] == "levante":
			var d := (jefe.global_position - arana.global_position) * Vector3(1, 0, 1)
			if Respuesta.acierta(arana, Respuesta.Cual.SALIR, d, d.length(), AtaquesKuroyama.CON.levante.llega):
				Respuesta.premiar(arana, jefe)
				return false
	if _datos.has("aplauso") and t >= _datos.aplauso and _toca("aplauso"):
		Sonidos.tocar(jefe, "sapo_seco", 3.0, 1.7)
		get_tree().call_group("camara_accion", "sacudir", 0.10)
	for cuando: float in _datos.get("tira", []):
		if t >= cuando and _toca("tira %s" % cuando):
			_tirar(arana)
	if nombre == "tiron":
		_traer(arana)
	elif nombre == "chupa":
		_chupar(arana)
	return t < jefe.modelo.dura(nombre)


func _toca(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true


## Lo que brilla antes de pegar: la palma, el abanico, el pie o el cuerno.
func _avisar() -> void:
	var brilla := 0.0
	var roja := false
	var con := "mano_L"
	var pie := ""
	var golpes: Array = _datos.get("golpes", [])
	for i in golpes.size():
		roja = is_equal_approx(_datos.get("roja", -1.0), golpes[i][0])
		var antes := AVISA_ROJA if roja else AVISA
		var falta: float = golpes[i][0] - t
		if falta > 0.03 and falta < antes:
			brilla = 1.0 - falta / antes
			con = AtaquesKuroyama.CON[golpes[i][1]].con
			if con == "pie":
				pie = _datos.pie[i]
			break
	if _datos.has("corre") and t < _datos.corre[0] and _datos.corre[0] - t < AVISA:
		brilla = 1.0 - (_datos.corre[0] - t) / AVISA
		con = "cuerno" if jefe.fase == 2 else "cabeza"
	for cuando: float in _datos.get("tira", []):
		if t < cuando and cuando - t < AVISA:
			brilla = 1.0 - (cuando - t) / AVISA
			con = "cuerno" if jefe.fase == 2 else "abanico" if nombre == "onda" else "mano_L"
	if _datos.has("chupa") and t < _datos.chupa and _datos.chupa - t < AVISA:
		brilla = 1.0 - (_datos.chupa - t) / AVISA
		con = "abanico"
	if brilla > 0.0 and roja and _toca("aviso rojo"):
		Sonidos.tocar(jefe, "chispazo", 10.0, 0.5)
	var donde := Vector3.ZERO
	match con:
		"abanico": donde = jefe.modelo.lugar("abanico", Vector3(0, 1.9, 0))
		"pie": donde = jefe.modelo.lugar("pie_" + pie)
		"cuerno": donde = jefe.modelo.cuerno()
		"mano_R": donde = jefe.modelo.lugar("mano_R", Vector3(0, 0.6, 0))
		"sombra": donde = jefe.modelo.lugar("pecho")
		"cabeza": donde = jefe.modelo.lugar("cabeza", Vector3(0, 1.2, 0))
		"pecho": donde = jefe.modelo.lugar("cabeza") + jefe.global_basis.z * 1.5
		_: donde = jefe.modelo.lugar("mano_L", Vector3(0, 0.6, 0))
	_brillo.mostrar(donde, ROJO if roja else CREMA, brilla)
	if _brillo.visible:
		_brillo.scale *= 1.9 if roja else 1.4


func _girar(delta: float, arana: Arana) -> void:
	if nombre in ["alza", "alza6"] or _datos.is_empty() or jefe.fase == 2 and _encima(arana):
		return
	var golpes: Array = _datos.golpes
	for g: Array in golpes:
		if t > g[0] - FIJA and t < g[0] + 0.12:
			jefe.girar(0.0, GIRO, delta, GIRO_FRENA)
			return
	if _datos.has("corre") and t > _datos.corre[0] - CORRE_FIJA or golpes and t > golpes[-1][0]:
		jefe.girar(0.0, GIRO, delta, GIRO_FRENA)
		return
	var d := jefe.to_local(arana.global_position)
	jefe.girar(atan2(d.x, d.z), GIRO, delta, GIRO_ARRANCA)


## El paso que da con cada golpe, para que llegue.
func _acercarse(antes: float, arana: Arana) -> void:
	if _volando or arana.global_position.y - jefe.global_position.y > Kuroyama.ALTURA:
		return
	for g: Array in _datos.get("golpes", []):
		var a: float = g[0] - PASO.x
		var b: float = g[0] - PASO.y
		if t < a or antes > b:
			continue
		var clave := "paso %s" % g[0]
		var d := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
		if not _hecho.has(clave):
			_hecho[clave] = clampf(d.length() - cerca(), 0.0, g[3] if g.size() > 3 else AtaquesKuroyama.ACERCA)
		var paso: float = _hecho[clave] * (smoothstep(a, b, t) - smoothstep(a, b, antes))
		jefe.correrse(d.normalized() * minf(paso, maxf(d.length() - cerca(), 0.0)))


## Lo más cerca que se le pone.
func cerca() -> float:
	return CERCA_2 if jefe.fase == 2 else CERCA


## La tiene justo arriba o abajo: no hay para dónde mirarla.
func _encima(arana: Arana) -> bool:
	var d := arana.global_position - jefe.global_position
	return Vector2(d.x, d.z).length() < 1.2


func _alcanza(arana: Arana, con: String) -> bool:
	if arana.vida.actual <= 0.0 or arana.agarrada:
		return false
	if con == "caza":
		return arana.global_position.distance_to(jefe.global_position + Vector3.UP * MEDIO_6) < AtaquesKuroyama.CON.caza.llega
	var c: Dictionary = AtaquesKuroyama.CON[con]
	var d := jefe.to_local(arana.global_position)
	return Vector2(d.x, d.z).length() < c.llega and d.y > -1.5 and d.y < c.alto and absf(atan2(d.x, d.z)) < deg_to_rad(c.ancho)


func _empezar_golpe(i: int, g: Array) -> void:
	cual = i
	_con = g[1]
	_golpe = Golpe.new(g[2], clampf(g[2] / 11.0, 0.7, 1.8), jefe)
	_golpe.desviable = not is_equal_approx(_datos.get("roja", -1.0), g[0])
	_golpe.remata = i == _datos.golpes.size() - 1
	match g[1]:
		"pisa":
			var pie := jefe.modelo.lugar("pie_" + _datos.pie[i])
			pie.y = jefe.global_position.y
			jefe.pisoton(pie, AtaquesKuroyama.CON.pisa.llega)
		"aplasta":
			jefe.pisoton(jefe.global_position, 0.0)
			OlaPiso.soltar(jefe.get_parent(), jefe, _datos.ola)
		"martillo":
			PisoRoto.golpear(jefe.get_parent(), jefe.global_position + jefe.global_basis.z * 7.0, 2.4)
			Sonidos.tocar(jefe, "sapo_aplasta", 0.0, 1.1)
			get_tree().call_group("camara_accion", "sacudir", 0.22)
		"palanca":
			PisoRoto.golpear(jefe.get_parent(), jefe.global_position + jefe.global_basis.z * 6.0, 2.0)
			Sonidos.tocar(jefe, "rafaga", 14.0, 0.6)
			Sonidos.tocar(jefe, "sapo_aplasta", -3.0, 1.3)
		"corna", "remolino":
			Sonidos.tocar(jefe, "rafaga", 12.0, 0.9)
			Sonidos.tocar(jefe, "corte_fuerte", 1.0, 0.6)
		"levante":
			Sonidos.tocar(jefe, "rafaga", 14.0, 0.6)
		"tajo", "vuelta", "cava":
			Sonidos.tocar(jefe, "rafaga", 12.0, 0.9)
			Sonidos.tocar(jefe, "corte_fuerte", 1.0, 0.65)
		_:
			Sonidos.tocar(jefe, "corte_fuerte", 0.0, 0.7)


func _pegar(arana: Arana, con: String) -> void:
	var golpe := _golpe
	golpe.punto = arana.global_position + Vector3.UP * 1.1
	golpe.direccion = jefe.global_basis.z
	arana.vida.recibir(golpe)
	Impacto.mostrar(jefe.get_parent(), golpe)
	if golpe.resultado != Golpe.Resultado.RECIBIDO or arana.vida.actual <= 0.0:
		return
	if con in ["levante", "palanca"]:
		_agarrar(arana, "alza" if con == "levante" else "alza6")
		return
	if con == "caza":
		if jefe.afuera(arana):  # la engancha con el cuerno y la revolea adentro del ring
			arana.agarrar()
			_tenida = arana
			_desde = arana.global_position
			_a = (_desde * Vector3(1, 0, 1)).normalized() * 8.0
		return
	if not golpe.remata:
		arana._aturdida = minf(arana._aturdida, ATURDE)
	empujar_a(arana, AtaquesKuroyama.CON[con].empuja)


## La tira para atrás. Si con eso la saca del ring, en el aire le queda tiempo de tirar un hilo.
func empujar_a(arana: Arana, fuerza: float) -> void:
	var hacia := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
	hacia = hacia.normalized() if hacia.length() > 0.1 else jefe.global_basis.z
	jefe.la_empujo()
	if fuerza < 15.0:
		arana.velocity = hacia * maxf(fuerza, arana.velocity.length())
		return
	arana.agarrar()
	arana.lanzar(hacia * fuerza + Vector3.UP * 6.0, jefe, false)
	arana._aturdida = ATURDE


# ---- el levante

func _agarrar(arana: Arana, como: String) -> void:
	arana.agarrar()
	_tenida = arana
	_desde = arana.global_position
	empezar(como)
	Sonidos.tocar(jefe, "sapo_grave", 2.0, 0.8)


func _alzar(arana: Arana) -> void:
	var con_cuerno := nombre == "alza6"
	var alto := jefe.modelo.cuerno() if con_cuerno else jefe.to_global(EN_ALTO)
	arana.llevar(_desde.lerp(alto, smoothstep(0.0, 0.10 if con_cuerno else SUBE, t)))
	arana.rotation.y = jefe.rotation.y
	if t < (SUELTA_CUERNO if con_cuerno else SUELTA):
		return
	_tenida = null
	var golpe := Golpe.new(DANO_LANZA, 1.2, jefe)
	golpe.desviable = false
	golpe.remata = true
	golpe.punto = arana.global_position
	var vuelo := jefe.global_basis.z * (LANZA_CUERNO if con_cuerno else LANZA).x + Vector3.UP * (LANZA_CUERNO if con_cuerno else LANZA).y
	arana.lanzar(vuelo, jefe, false)
	arana.vida.recibir(golpe)  # agarrada no le entraba
	arana.velocity = vuelo
	jefe.la_empujo()
	arana._aturdida = ATURDE_LANZADA
	Sonidos.tocar(jefe, "rafaga", 14.0, 0.7)
	get_tree().call_group("camara_accion", "sacudir", 0.2)


# ---- la embestida

func _embestir(delta: float, arana: Arana) -> void:
	var va: float = _datos.get("rapidez", CORRE)
	var con := "topa" if jefe.fase == 2 else "choca"
	var frena := "frena6" if jefe.fase == 2 else "frena"
	if t > _datos.corre[1] and not _choco and _toca("frena"):
		jefe.envion(jefe.global_basis.z * CORRE_SIGUE)
	if nombre.begins_with("tren") and t < _datos.corre[0] - 0.2:
		var d_ := (jefe.global_position - arana.global_position) * Vector3(1, 0, 1)
		if d_.length() < LEJOS_TREN:
			jefe.correrse(d_.normalized() * SE_ALEJA * delta)
	if t < _datos.corre[0] or t > _datos.corre[1] or _choco:
		jefe.collision_layer = Kuroyama.CAPA
		return
	if _toca("sale"):
		Sonidos.tocar(jefe, "sapo_salta", 4.0, 0.7)
		PisoRoto.golpear(jefe.get_parent(), jefe.global_position - jefe.global_basis.z * 1.5, 2.0)
	var d := jefe.to_local(arana.global_position)
	jefe.collision_layer = 0 if Vector2(d.x, d.z).length() < 7.0 else Kuroyama.CAPA  # si no, la llevaría por delante sin pegarle
	if fmod(t, 0.16) < delta:
		jefe.pisar()
	if not jefe.correrse(jefe.global_basis.z * va * clampf((t - _datos.corre[0]) / CORRE_SALE, 0.2, 1.0) * delta):  # llegó a la paja: frena ahí
		_choco = true
		jefe.modelo.hacer(frena, 0.12)
		t = _datos.corre[1]
	if _alcanza(arana, con):
		_choco = true
		_dio = true
		_empezar_golpe(0, [t, con, 20.0 if jefe.fase == 1 else _datos.get("choque", _datos.dano)])
		_golpe.remata = true
		_pegar(arana, con)
		if not _datos.is_empty():  # le pegó, o se la frenaron: se clava ahí
			jefe.modelo.hacer(frena, 0.10)
			t = _datos.corre[1]
			cual = -1


## La embestida pasó de largo y no le dio.
func paso_de_largo() -> bool:
	return nombre == "salida" and not _dio


# ---- la salida falsa

func _esquinar(arana: Arana) -> void:
	var a: float = _datos.esquina[0]
	var b: float = _datos.esquina[1]
	if t < a or t > b:
		return
	if _toca("esquina"):
		_desde = jefe.global_position
		var d := (jefe.global_position - arana.global_position) * Vector3(1, 0, 1)
		_falsa = arana.global_position + d.normalized().rotated(Vector3.UP, ESQUINA * jefe.lado) * (CERCA + 1.0)
		_falsa.y = _desde.y
		Sonidos.tocar(jefe, "sapo_salta", 2.0, 0.9)
	jefe.correrse(_desde.lerp(_falsa, smoothstep(a, b, t)) - jefe.global_position)


# ---- lo que tira

func _tirar(arana: Arana) -> void:
	var golpe := Golpe.new(_datos.dano, 1.0, jefe)
	var medio := arana.global_position + arana.global_basis.y * TiroKuroyama.MEDIO
	if nombre == "ventarron":
		_soplar(arana, golpe)
		return
	var viento := nombre == "onda"
	var desde := jefe.modelo.lugar("abanico", Vector3(0, 1.9, 0)) if viento else jefe.modelo.lugar("mano_L")
	TiroKuroyama.tirar(jefe.get_parent(), desde, medio, golpe, viento, not viento and jefe.afuera(arana))
	Sonidos.tocar(jefe, "rafaga", 16.0 if viento else 8.0, 0.6 if viento else 1.4)
	if viento:
		get_tree().call_group("camara_accion", "sacudir", 0.12)


# ---- agarra el hilo y la trae

func _traer(arana: Arana) -> void:
	if t >= TRAE.x and _toca("agarra") and not arana.agarrada and arana.vida.actual > 0.0:
		arana.agarrar()
		_tenida = arana
		_desde = arana.global_position
		_a = jefe.global_position + jefe.global_basis.z * TRAE_A
		Sonidos.tocar(jefe, "tela_tira", 6.0, 0.6)
	if not _tenida:
		return
	var s := smoothstep(TRAE.x, TRAE.y, t)
	arana.llevar(_desde.lerp(_a, s) + Vector3.UP * sin(s * PI))
	if t >= TRAE.y:
		_tenida = null
		arana.bajar(_a)


# ---- el viento que la chupa

## Con el tirón del abanico, la que esté abajo del tronco vuela por arriba del borde y cae adelante de él. Con F se planta y no la
## mueve; un dash justo también la salva.
func _chupar(arana: Arana) -> void:
	if t >= _datos.chupa and _toca("chupa"):
		Sonidos.tocar(jefe, "rafaga", 18.0, 0.55)
		get_tree().call_group("camara_accion", "sacudir", 0.12)
		if not jefe.afuera(arana) or arana.agarrada or arana.vida.actual <= 0.0:
			return
		var golpe := Golpe.new(_datos.dano, 1.0, jefe)
		golpe.de_lejos = true
		golpe.punto = arana.global_position + Vector3.UP
		golpe.direccion = (arana.global_position - jefe.global_position).normalized()
		arana.vida.recibir(golpe)
		Impacto.mostrar(jefe.get_parent(), golpe)
		if golpe.resultado != Golpe.Resultado.RECIBIDO or arana.vida.actual <= 0.0:
			return
		arana.agarrar()
		_tenida = arana
		_desde = arana.global_position
		var a := (jefe.global_position + jefe.global_basis.z * TRAE_A) * Vector3(1, 0, 1)
		_a = a.limit_length(ArenaKuroyama.RING - 2.0) + Vector3.UP * jefe.global_position.y
	if not _tenida:
		return
	var s := clampf((t - _datos.chupa) / CHUPA_TRAE, 0.0, 1.0)
	arana.llevar(VientoChupa.camino(_desde, _a, s * s * (1.8 - 0.8 * s)))
	if s >= 1.0:
		_tenida = null
		arana.bajar(_a)
		arana._aturdida = CHUPA_ATURDE


# ---- la fase 2: la palanca, el aleteo y volar

## La palanca se salta: le pasa el cuerno por abajo.
func _la_salto(arana: Arana) -> bool:
	var d := (jefe.global_position - arana.global_position) * Vector3(1, 0, 1)
	if not Respuesta.acierta(arana, Respuesta.Cual.SALTAR, d, d.length(), AtaquesKuroyama.CON.palanca.llega):
		return false
	Respuesta.premiar(arana, jefe)
	return true


## El viento de las alas. Con F se corta; si le da, casi no lastima pero la arrastra para el borde.
func _soplar(arana: Arana, golpe: Golpe) -> void:
	var desde := jefe.global_position + jefe.global_basis.z * 3.0 + Vector3.UP * 2.0
	var tiro := TiroKuroyama.tirar(jefe.get_parent(), desde, arana.global_position + arana.global_basis.y * TiroKuroyama.MEDIO, golpe, true)
	tiro.ancho = 1.6
	tiro.al_dar = func() -> void:
		if arana.vida.actual > 0.0 and not arana.pegada:
			var hacia := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
			arana.velocity = hacia.normalized() * ARRASTRA
			jefe.la_empujo()
	Sonidos.tocar(jefe, "rafaga", 18.0, 0.7)
	get_tree().call_group("camara_accion", "sacudir", 0.15)


## Mientras las alas juntan viento ya la va corriendo de a poco. Colgada de su hilo o de una pared, no.
func viento_antes(delta: float, arana: Arana) -> void:
	if nombre != "ventarron" or t > _datos.tira[-1] or jefe.modelo.zumba < 0.5 or arana.pegada or arana._enganchada or arana.agarrada or arana.salto.esquivando():
		return
	var d := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
	if d.length() < VIENTO_LLEGA and arana.global_position.y < Kuroyama.ALTURA:
		arana.move_and_collide(d.normalized() * ANTES_DEL_VIENTO * jefe.modelo.zumba * delta)


## Está en el aire: no lo corren ni le cortan nada.
func volando() -> bool:
	return _volando


## Despega, la sigue con la sombra y se le deja caer encima. Si está colgada o afuera, primero la va a buscar.
func _volar(delta: float, arana: Arana) -> void:
	var v: Array = _datos.vuela
	if t < v[0] or t > v[3] + 0.05 and not _volando:
		return
	if _toca("despega"):
		_volando = true
		_despega = jefe.global_position
		PisoRoto.golpear(jefe.get_parent(), _despega, 2.2)
		Sonidos.tocar(jefe, "sapo_salta", 4.0, 0.7)
	jefe.collision_layer = 0
	var ella := arana.global_position
	var p := jefe.global_position
	var busca := nombre == "caza"
	if t < v[1]:
		if busca:
			if t < v[1] - CAZA_FIJA:  # se le pone del lado de afuera de donde está agarrada
				_falsa = ella + arana.global_basis.y.normalized() * CAZA_A - Vector3.UP * MEDIO_6
				_falsa.y = maxf(_falsa.y, -1.0)
			var s := clampf((t - v[0]) / (v[1] - v[0]), 0.0, 1.0)
			p = _despega.lerp(_falsa, s * s * (1.6 - 0.6 * s)) + Vector3.UP * 3.0 * sin(PI * s) * (1.0 - s)
		else:
			p.y = ALTO_VUELO * smoothstep(v[0], v[1], t)
	elif t < v[2]:
		p.y = move_toward(p.y, ALTO_VUELO, 24.0 * delta)
	else:
		if _toca("se tira"):
			_despega.y = p.y
			Sonidos.tocar(jefe, "rafaga", 14.0, 1.3)
		p.y = lerpf(_despega.y, 0.0, pow(clampf((t - v[2]) / (v[3] - v[2]), 0.0, 1.0), 1.7))
	if t > (v[1] + 0.12 if busca else v[0]) and t < v[2] - SOMBRA_FIJA:
		var a := Vector2(ella.x, ella.z).limit_length(ArenaKuroyama.RING - Kuroyama.BORDE)
		var plano := Vector2(p.x, p.z).lerp(a, 1.0 - exp(-SIGUE_SOMBRA * delta))
		p = Vector3(plano.x, p.y, plano.y)
	elif t >= v[2] - SOMBRA_FIJA:
		var adentro := Vector2(p.x, p.z).limit_length(ArenaKuroyama.RING - Kuroyama.BORDE)
		p = Vector3(adentro.x, p.y, adentro.y)
	if t >= v[3]:
		p.y = 0.0
		_volando = false
		jefe.collision_layer = Kuroyama.CAPA
		_sombra.hide()
	jefe.global_position = p
	_poner_sombra(p, clampf((t - v[1]) / (v[3] - v[1]), 0.0, 1.0))


## Se achica y se pone más negra cuanto más cerca está de caer.
func _poner_sombra(p: Vector3, falta: float) -> void:
	_sombra.visible = _volando and falta > 0.0 and Vector2(p.x, p.z).length() < ArenaKuroyama.RING + 1.0
	if not _sombra.visible:
		return
	_sombra.global_position = Vector3(p.x, 0.06, p.z)
	_sombra.scale = Vector3.ONE * lerpf(7.0, 4.6, falta)
	(_sombra.material_override as StandardMaterial3D).albedo_color.a = lerpf(0.18, 0.62, falta)


func _armar_sombra() -> void:
	var disco := CylinderMesh.new()
	disco.top_radius = 1.0
	disco.bottom_radius = 1.0
	disco.height = 0.004
	disco.radial_segments = 40
	disco.rings = 1
	var tinta := StandardMaterial3D.new()
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinta.albedo_color = Color(0.07, 0.05, 0.10, 0.4)
	_sombra.mesh = disco
	_sombra.material_override = tinta
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra.top_level = true
	add_child(_sombra)
	_sombra.hide()


## La trae de afuera del ring enganchada, por arriba del borde.
func _meter(arana: Arana) -> void:
	var s := clampf((t - _datos.golpes[0][0]) / METE, 0.0, 1.0)
	arana.llevar(VientoChupa.camino(_desde, _a, s * s * (1.8 - 0.8 * s)))
	if s >= 1.0:
		_tenida = null
		arana.bajar(_a)
		arana._aturdida = CHUPA_ATURDE
