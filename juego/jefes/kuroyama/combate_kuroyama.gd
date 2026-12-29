class_name CombateKuroyama
extends Node3D
## Lo que pasa mientras Kuroyama hace un combo: el aviso que brilla antes de cada golpe (crema se desvía, rojo no), acercarse,
## pegar, el levante, la embestida, lo que tira y la sacudida del techito. Cuál toca lo decide kuroyama.gd; los momentos y los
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
const FIJA := 0.12
## Los golpes de adentro de un combo la aturden menos, así llega a desviar el que sigue.
const ATURDE := 0.25
## La embestida: a qué velocidad va, y desde cuánto antes de salir ya no corrige.
const CORRE := 21.0
const CORRE_FIJA := 0.10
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
## La sacudida: los dos tirones que avisan, y el que la tira. Cuánto le saca, y en cuánto la lleva hasta pasar el alero.
const TIRONES := [0.78, 1.14, 1.52]
const DANO_SACUDE := 8.0
const LLEVA := 0.5
## El hilo que agarra: cuándo la empieza a traer, cuándo la suelta y a qué distancia.
const TRAE := Vector2(0.28, 0.50)
const TRAE_A := 5.2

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
var _tenida: Arana           # a quién tiene agarrada
var _cayendo := 0.0          # cuánto hace que la está sacando de arriba del techito


func _init(de: Kuroyama) -> void:
	jefe = de


func _ready() -> void:
	add_child(_brillo)


func empezar(con: String, desde := 0.0) -> void:
	nombre = con
	t = desde
	cual = -1
	_hecho.clear()
	_choco = false
	_dio = false
	_datos = AtaquesKuroyama.COMBOS.get(con, {"golpes": []})
	jefe.modelo.hacer(con, 0.12, desde)
	if con in ["salida", "salida_falsa"]:
		Sonidos.tocar(jefe, "sapo_grave", 0.0, 0.7)
	elif con == "onda":
		Sonidos.tocar(jefe, "sapo_infla", 2.0, 0.7)


## Lo corta por la mitad. Si tenía a la araña, la suelta.
func cortar() -> void:
	nombre = ""
	_datos = {}
	cual = -1
	_brillo.hide()
	jefe.collision_layer = Kuroyama.CAPA
	if is_instance_valid(_tenida) and _tenida.agarrada:
		_tenida.lanzar(Vector3.ZERO, jefe, false)
	_tenida = null
	jefe.arena().ladear_techito(Vector2.ZERO)


## Está por pegar o pegando.
func pegando() -> bool:
	return _datos.get("golpes", []).any(func(g: Array) -> bool: return g[0] > t - VALE.y and g[0] - t < 0.4)


## Un paso del combo. Devuelve si sigue.
func pasar(delta: float, arana: Arana) -> bool:
	var antes := t
	t += delta
	_avisar()
	if _tenida and nombre == "alza":
		_alzar(arana)
	_girar(delta, arana)
	_acercarse(antes, arana)
	if _datos.has("corre"):
		_embestir(delta, arana)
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
		elif _alcanza(arana, golpes[i][1]):
			_hecho["listo %d" % i] = true
			_pegar(arana, golpes[i][1])
			cual = -1
			if _datos.is_empty():
				return false
			if nombre == "alza":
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
	if nombre == "sacude":
		_sacudir(arana)
	elif nombre == "tiron":
		_traer(arana)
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
		con = "cabeza"
	for cuando: float in _datos.get("tira", []):
		if t < cuando and cuando - t < AVISA:
			brilla = 1.0 - (cuando - t) / AVISA
			con = "abanico" if nombre == "onda" else "mano_L"
	if nombre == "sacude" and t < TIRONES[2] and TIRONES[2] - t < AVISA_ROJA:
		brilla = 1.0 - (TIRONES[2] - t) / AVISA_ROJA
		roja = true
	if brilla > 0.0 and roja and _toca("aviso rojo"):
		Sonidos.tocar(jefe, "chispazo", 10.0, 0.5)
	var donde := Vector3.ZERO
	match con:
		"abanico": donde = jefe.modelo.lugar("abanico", Vector3(0, 1.9, 0))
		"pie": donde = jefe.modelo.lugar("pie_" + pie)
		"cabeza": donde = jefe.modelo.lugar("cabeza", Vector3(0, 1.2, 0))
		"pecho": donde = jefe.modelo.lugar("cabeza") + jefe.global_basis.z * 1.5
		_: donde = jefe.modelo.lugar("mano_L", Vector3(0, 0.6, 0))
	_brillo.mostrar(donde, ROJO if roja else CREMA, brilla)
	if _brillo.visible:
		_brillo.scale *= 1.9 if roja else 1.4


func _girar(delta: float, arana: Arana) -> void:
	if nombre in ["alza", "sacude"] or _datos.is_empty():
		return
	var golpes: Array = _datos.golpes
	for g: Array in golpes:
		if t > g[0] - FIJA and t < g[0] + 0.12:
			return
	if _datos.has("corre") and t > _datos.corre[0] - CORRE_FIJA or golpes and t > golpes[-1][0]:
		return
	var d := jefe.to_local(arana.global_position)
	jefe.rotate_y(clampf(atan2(d.x, d.z), -GIRO * delta, GIRO * delta))


## El paso que da con cada golpe, para que llegue.
func _acercarse(antes: float, arana: Arana) -> void:
	if arana.global_position.y - jefe.global_position.y > Kuroyama.ALTURA:
		return
	for g: Array in _datos.get("golpes", []):
		var a: float = g[0] - PASO.x
		var b: float = g[0] - PASO.y
		if t < a or antes > b:
			continue
		var clave := "paso %s" % g[0]
		var d := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
		if not _hecho.has(clave):
			_hecho[clave] = clampf(d.length() - CERCA, 0.0, g[3] if g.size() > 3 else AtaquesKuroyama.ACERCA)
		var paso: float = _hecho[clave] * (smoothstep(a, b, t) - smoothstep(a, b, antes))
		jefe.correrse(d.normalized() * minf(paso, maxf(d.length() - CERCA, 0.0)))


func _alcanza(arana: Arana, con: String) -> bool:
	if arana.vida.actual <= 0.0 or arana.agarrada:
		return false
	var c: Dictionary = AtaquesKuroyama.CON[con]
	var d := jefe.to_local(arana.global_position)
	return Vector2(d.x, d.z).length() < c.llega and d.y > -1.5 and d.y < c.alto and absf(atan2(d.x, d.z)) < deg_to_rad(c.ancho)


func _empezar_golpe(i: int, g: Array) -> void:
	cual = i
	_golpe = Golpe.new(g[2], clampf(g[2] / 11.0, 0.7, 1.8), jefe)
	_golpe.desviable = not is_equal_approx(_datos.get("roja", -1.0), g[0])
	_golpe.remata = i == _datos.golpes.size() - 1
	match g[1]:
		"pisa":
			var pie := jefe.modelo.lugar("pie_" + _datos.pie[i])
			pie.y = jefe.global_position.y
			jefe.pisoton(pie, AtaquesKuroyama.CON.pisa.llega)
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
	if con == "levante":
		_agarrar(arana)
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

func _agarrar(arana: Arana) -> void:
	arana.agarrar()
	_tenida = arana
	_desde = arana.global_position
	empezar("alza")
	Sonidos.tocar(jefe, "sapo_grave", 2.0, 0.8)


func _alzar(arana: Arana) -> void:
	var alto := jefe.to_global(EN_ALTO)
	arana.llevar(_desde.lerp(alto, smoothstep(0.0, SUBE, t)))
	arana.rotation.y = jefe.rotation.y
	if t < SUELTA:
		return
	_tenida = null
	var golpe := Golpe.new(DANO_LANZA, 1.2, jefe)
	golpe.desviable = false
	golpe.remata = true
	golpe.punto = arana.global_position
	var vuelo := jefe.global_basis.z * LANZA.x + Vector3.UP * LANZA.y
	arana.lanzar(vuelo, jefe, false)
	arana.vida.recibir(golpe)  # agarrada no le entraba
	arana.velocity = vuelo
	jefe.la_empujo()
	arana._aturdida = ATURDE_LANZADA
	Sonidos.tocar(jefe, "rafaga", 14.0, 0.7)
	get_tree().call_group("camara_accion", "sacudir", 0.2)


# ---- la embestida

func _embestir(delta: float, arana: Arana) -> void:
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
	if not jefe.correrse(jefe.global_basis.z * CORRE * delta):  # llegó a la paja: frena ahí
		_choco = true
		jefe.modelo.hacer("salida", 0.1, _datos.corre[1])
		t = _datos.corre[1]
	if _alcanza(arana, "choca"):
		_choco = true
		_dio = true
		_empezar_golpe(0, [t, "choca", 20.0])
		_golpe.remata = true
		_pegar(arana, "choca")
		if not _datos.is_empty():  # le pegó, o se la frenaron: se clava ahí
			jefe.modelo.hacer("salida", 0.08, _datos.corre[1])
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
	var viento := nombre == "onda"
	var desde := jefe.modelo.lugar("abanico", Vector3(0, 1.9, 0)) if viento else jefe.modelo.lugar("mano_L")
	TiroKuroyama.tirar(jefe.get_parent(), desde, medio, golpe, viento)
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


# ---- sacudir el techito

## Se cuelga de una borla. Dos tirones avisan; con el tercero, la que siga arriba se va por el costado y cae al ring.
func _sacudir(arana: Arana) -> void:
	var arena := jefe.arena()
	for i in TIRONES.size():
		if t >= TIRONES[i] and _toca("tiron %d" % i):
			var h := jefe.global_basis.z
			arena.ladear_techito(Vector2(h.x, h.z) * (0.045 if i < 2 else 0.10))
			Sonidos.tocar(jefe, "madera_cruje", 18.0, 0.8)
			Sonidos.tocar(jefe, "sapo_grave", -2.0, 0.9)
			get_tree().call_group("camara_accion", "sacudir", 0.12 if i < 2 else 0.3)
			if i == 2 and arena.sobre_el_techito(arana) and not arana.agarrada:
				_echar(arana)
	if t >= 1.62 and _toca("suelta"):
		arena.ladear_techito(Vector2.ZERO)
	if t >= 1.84 and _toca("cae"):
		jefe.pisoton(jefe.global_position, 0.0)
	if not _tenida:
		return
	_cayendo += jefe.get_physics_process_delta_time()
	var s := clampf(_cayendo / LLEVA, 0.0, 1.0)
	arana.llevar(_desde.lerp(_a, s) + Vector3.UP * 1.6 * sin(s * PI))
	if s >= 1.0:
		_tenida = null
		arana.lanzar(Vector3(0, -7.0, 2.0 * signf(_a.z)), jefe, false)
		arana._aturdida = ATURDE_LANZADA


func _echar(arana: Arana) -> void:
	var golpe := Golpe.new(DANO_SACUDE, 1.0, jefe)
	golpe.desviable = false
	golpe.remata = true
	golpe.punto = arana.global_position + Vector3.UP
	arana.vida.recibir(golpe)
	Impacto.mostrar(jefe.get_parent(), golpe)
	if arana.vida.actual <= 0.0:
		return
	arana.agarrar()
	_tenida = arana
	_cayendo = 0.0
	_desde = arana.global_position
	_a = jefe.arena().al_costado_del_techito(_desde)
