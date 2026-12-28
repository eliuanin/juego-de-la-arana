class_name CombateGekko
extends Node3D
## Lleva los ataques de Yamori: los tiempos, a quién toca cada golpe, el camino del farol y lo que avisa. Los estados los
## lleva gekko.gd, y los números están en ataques_gekko.gd. El farol sale de donde esté colgando y vuela por acá: la llama
## crece antes de cada golpe suyo. Un brillo crema es que se desvía; uno rojo, que no.

const Destello := preload("res://jefes/escorpion/destello.gd")
const CREMA := Color("fff3cf")
const ROJO := Color(1.0, 0.16, 0.12)
## Un golpe toca desde un poco antes de su momento hasta un poco después.
const ABRE := Vector2(0.05, 0.12)
## La soga gira entera: toca durante todo el giro.
const ABRE_SOGA := Vector2(0.15, 0.15)
## Cuánto antes brilla, y cuánto antes empieza a crecer la llama.
const AVISA := 0.34
const AVISA_ROJO := 0.55
const CRECE := 0.75
## Lo que no se desvía avisa antes: se pone todo rojo.
const CRECE_ROJO := 1.15
## Cuánto antes de pegar deja de seguirla.
const FIJA := 0.15
const GIRO := 7.0
## A qué distancia frena para morderla.
const CERCA := 5.0
## Medio ancho de la araña, de la boca, del farol y de la soga.
const ARANA := 0.8
const BOCA := 0.75
const FAROL := 0.85
const SOGA := 0.25
## La barrida: a qué altura va el farol cuando va al ras y cuando vuelve a media altura, y cuánto se estira.
const RAS := 0.62
const MEDIA := 1.55
## Si la segunda viene alta, antes levanta la cola y el farol hasta acá: se ve de lejos que esa no es al ras.
const LEVANTA := 5.0
const BARRE := 11.0
## La cola va adelante y el farol atrás: cuánto en la barrida (radianes), y en el farolazo, cuándo sale el farol (la cola ya
## salió). En los del techo la cola es un látigo: cuánto más tarde que la base va la punta (segundos); en el péndulo, cuánto se
## abre al tomar envión y hasta dónde cruza de un tirón (radianes desde abajo); en la pesca, cuánto se echa para atrás, cuánto
## levanta el farol al hacerlo y cuánto se pasa de largo al pegar.
const ADELANTA := 0.50
const ATRASA := 0.30
const LATIGO_ATRASA := 0.11
const LATIGO_ABRE := 1.75
const LATIGO_CRUZA := 1.15
const PESCA_RECOGE := 1.95
const PESCA_LEVANTA := 1.6
const PESCA_PASA := 0.45
const SUELTA := 1.86
## Cada cuánto la vuelta de la barrida viene a media altura.
const CAMBIA := 0.5
## Aguanta el farol en lo alto un rato más, contra la que esquiva siempre antes de tiempo.
const TARDA := 0.38
const TARDA_EN := 1.80
const SOGA_LARGA := 12.5
const BAJO := 1.0
## El reguero de fuego de la segunda vuelta de la barrida: cada cuánto cae una mancha, y cada cuántas hay una que alumbra.
const REGUERO := 2.7
const REGUERO_LUZ := 6

var gekko: Gekko
var nombre := ""
## El combo largo que está haciendo, o nada: nombre dice por cuál de sus pedazos va.
var tanda := ""
var t := 0.0
var _faltan := []
var _corta := 0.0             # en qué segundo se corta este pedazo
## Con qué contestó la araña este ataque: "F", "otra" o nada.
var contesto := ""
## Para las pruebas: "" elige sola; "media" o "ras" fija la vuelta de la barrida; "tarde" aguanta el farolazo.
var fuerza_variante := ""

var _datos := {}
var _hecho := {}
var _media := false
var _espera := 0.0
var _puesto := Vector3.ZERO     # de dónde sale el farol, en los ejes de él
var _blanco := Vector3.ZERO     # a dónde va
var _visto := Vector3.ZERO      # el farol visto desde la punta de la cola, al salir el chicotazo
var _antes: Array[Vector3] = []
var _pega := []                 # el golpe que está entrando
var _centro := Vector3.ZERO
var _hacia := Vector3.RIGHT
var _desviado := false          # le desvió el golpe con el farol: ese no deja fuego
var _reboto := 0.0
var _reguero: Array[FuegoPiso] = []
var _iba := 0.0                 # por dónde iba el reguero, en radianes
var _brillo := Destello.new()
var _sale: Transform3D
var _llega: Transform3D
var _vuela := 0.0
var _superficie := Vector3.UP    # en cuál cae el que se le tira encima


func _init(de: Gekko) -> void:
	gekko = de


func _ready() -> void:
	add_child(_brillo)


func empezar(cual: String) -> void:
	contesto = ""
	tanda = cual if AtaquesGekko.TANDAS.has(cual) else ""
	_faltan = AtaquesGekko.TANDAS[cual].duplicate() if tanda else []
	if tanda:
		_seguir(0.08)
	else:
		_arrancar(cual, 0.0, 0.08)


## El pedazo que sigue del combo.
func _seguir(mezcla: float) -> void:
	var p: Array = _faltan.pop_front()
	_arrancar(p[0], p[1], mezcla)
	_corta = p[2]


func _arrancar(cual: String, desde: float, mezcla: float) -> void:
	nombre = cual
	t = desde
	_hecho.clear()
	_antes.clear()
	_pega = []
	_desviado = false
	_reguero.clear()
	_vuela = 0.0
	_superficie = Vector3.UP
	_espera = 0.0
	_datos = AtaquesGekko.PISO.get(cual, {})
	_corta = _datos.get("dura", 0.0)
	_puesto = gekko.to_local(gekko.modelo.farol.centro())
	_media = cual == "barrida" and (fuerza_variante == "media" or fuerza_variante != "ras" and gekko.azar.randf() < CAMBIA)
	if cual == "ronda" and (fuerza_variante == "tarde" or fuerza_variante == "" and gekko.apura_esquive()):
		_espera = TARDA
	if _datos:
		gekko.modelo.hacer(cual, mezcla, desde)
	elif cual in ["pendulo", "pesca"]:
		gekko.modelo.hacer("cuelga", 0.2)
	else:
		gekko.modelo.hacer("apunta" if cual == "salto" else "acecho", 0.12)


func cortar() -> void:
	nombre = ""
	tanda = ""
	_faltan = []
	_datos = {}
	_pega = []
	gekko.collision_layer = Gekko.CAPA
	quieta()


func quieta() -> void:
	_brillo.hide()
	gekko.modelo.farol.llama = 0.0
	gekko.modelo.farol.peligro = 0.0
	gekko.modelo.ojos.peligro = 0.0


func pasar(delta: float, arana: Arana) -> bool:
	var farol := gekko.modelo.farol
	farol.llama = 0.0
	farol.peligro = 0.0
	gekko.modelo.ojos.peligro = 0.0
	_brillo.hide()
	var sigue := false
	match nombre:
		"pendulo":
			t += delta
			sigue = _pendulo(delta, arana)
		"pesca":
			t += delta
			sigue = _pesca(delta, arana)
		"salto":
			t += delta
			sigue = _tirarse(arana, AtaquesGekko.SALTO_PREPARA, AtaquesGekko.SALTO_VUELA, [0.0, "boca", AtaquesGekko.SALTO_DANO, false, AtaquesGekko.FUERTE])
		"chasquidos":
			t += delta
			sigue = _chasquear(arana)
		_:
			sigue = _en_el_piso(delta, arana)
	return sigue and nombre != ""


# ---- los del piso (y los de la pared, si las dos están en la misma)

func _en_el_piso(delta: float, arana: Arana) -> bool:
	gekko.modelo.rapidez = Gekko.RAPIDEZ
	if _espera > 0.0 and t >= TARDA_EN:
		_espera -= delta
		gekko.modelo.rapidez = 0.0
		_girar(delta, arana)
	else:
		var antes := t
		var lento: Array = _datos.get("lento", [])
		if lento and t >= lento[0] and t < lento[1]:
			delta *= lento[2]
			gekko.modelo.rapidez *= lento[2]
		t += delta
		_girar(delta, arana)
		_mover(antes, delta, arana)
	if nombre == "ronda":
		_por_arriba(arana)
	elif nombre == "barrida":
		_al_ras()
	elif nombre == "embestida" and t > 0.25 and _una_vez("bufa"):
		Sonidos.tocar(gekko, "escorpion_amenaza", 6.0, 0.9)
	for i in _datos.golpes.size():
		var g: Array = _datos.golpes[i]
		if nombre == "barrida" and i == 1 and _media:
			g = [g[0], g[1], g[2] + 2.0, false, g[4]]
		var falta: float = (g[0] - t + frena(g[0])) / Gekko.RAPIDEZ
		_avisar(g, falta)
		var abre := ABRE_SOGA if g[1] == "soga" else (Vector2(0.17, 0.17) if g[1] == "cuerpo" else ABRE)
		if t > g[0] - abre.x and t < g[0] + abre.y:
			_golpear("golpe %d" % i, g, arana)
		elif _una_vez("fin %d" % i, t >= g[0] + abre.y):
			_antes.clear()
	if _datos and t >= _corta and _faltan:
		_seguir(0.15)
		return true
	return t < _corta if _datos else false


## Cuánto le falta quedarse con el farol en alto antes de ese momento.
func frena(cuando: float) -> float:
	var lento: Array = _datos.get("lento", [])
	if lento and cuando > lento[1]:
		return maxf(lento[1] - maxf(t, lento[0]), 0.0) * (1.0 / lento[2] - 1.0)
	return maxf(_espera, 0.0) if cuando > TARDA_EN else 0.0


func _girar(delta: float, arana: Arana) -> void:
	var hasta: float = _datos.get("gira_hasta", INF)
	if t > hasta:
		return
	for g: Array in _datos.golpes:
		if t > g[0] - FIJA and t + frena(g[0]) < g[0] + ABRE.y and frena(g[0]) <= 0.0:
			return
	if t > _datos.golpes[-1][0]:
		return
	gekko.mirar_a(arana.global_position, delta, GIRO)


func _mover(antes: float, delta: float, arana: Arana) -> void:
	for g: Array in _datos.get("giros", []):
		if t > g[0] and antes < g[1]:
			gekko.rotate(gekko.cara, g[2] * (smoothstep(g[0], g[1], t) - smoothstep(g[0], g[1], antes)))
			gekko.orthonormalize()
	var d := (arana.global_position - gekko.global_position).slide(gekko.cara)
	for i in _datos.avances.size():
		var a: Array = _datos.avances[i]
		if t < a[0] or antes > a[1]:
			continue
		if _una_vez("avance %d" % i):
			_hecho["largo %d" % i] = a[2] if _datos.has("derecho") else clampf(d.length() - CERCA, 0.0, a[2])
			if _datos.has("derecho"):
				gekko.collision_layer = 0
				Sonidos.tocar(gekko, "dash", 5.0, 0.6)
		var paso: float = _hecho["largo %d" % i] * (smoothstep(a[0], a[1], t) - smoothstep(a[0], a[1], antes))
		gekko.andar(gekko.global_basis.z * paso / delta, delta)
		if _datos.has("derecho") and t >= a[1]:
			gekko.collision_layer = Gekko.CAPA
			arana.salir_de_adentro(gekko)


## El farolazo. La cola se para apuntando a la araña por atrás, con el farol colgando de la punta; pega el chicotazo para ese
## lado, y recién ahí sale el farol y cae adelante, donde está ella.
func _por_arriba(arana: Arana) -> void:
	if t < 1.2 or t > 2.35:
		return
	var farol := gekko.modelo.farol
	if t < 2.0 - FIJA:
		var ella := gekko.to_local(_medio(arana))
		_blanco = Vector3(clampf(ella.x, -3.0, 3.0), 0.75, clampf(ella.z, 4.4, 9.5))
	var atras := Vector3(-_blanco.x * 0.9, 9.5, -7.5)
	var sobre := Vector3(_blanco.x * 0.5, 14.0, 1.0)
	var adelante := Vector3(_blanco.x * 1.25, 6.5, _blanco.z)
	var s := smoothstep(1.76, 1.92, t)
	gekko.modelo.cola_a = gekko.to_global(atras.lerp(sobre, s).lerp(sobre.lerp(adelante, s), s))
	if t < SUELTA:
		if _una_vez("junta"):
			_puesto = gekko.to_local(farol.centro())
		var cuelga := gekko.global_basis * Vector3(0, lerpf(-1.6, 0.9, smoothstep(1.35, 1.76, t)), lerpf(-0.6, -2.6, smoothstep(1.3, 1.7, t)))
		farol.llevar(gekko.to_global(_puesto).lerp(farol.nace() + cuelga, smoothstep(1.2, 1.5, t)))
	elif _desviado:  # rebota para arriba, y la cadena lo trae de vuelta
		if _una_vez("rebota"):
			_visto = farol.centro()
			_reboto = t
		var k := clampf((t - _reboto) / 0.35, 0.0, 1.0)
		farol.llevar(_visto.lerp(farol.nace() + Vector3.DOWN * 1.8, k * k) + Vector3.UP * 9.0 * k * (1.0 - k))
	else:
		if _una_vez("silba"):
			_visto = farol.centro() - farol.nace()
			Sonidos.tocar(gekko, "corte_cargado", 1.0, 0.75)
		farol.chicotear(_visto, gekko.to_global(_blanco), pow(clampf((t - SUELTA) / (2.0 - SUELTA), 0.0, 1.0), 1.5))
	if t >= 2.0 and not _desviado and _una_vez("cae"):
		estrellar(gekko.to_global(_blanco - Vector3(0, 0.7, 0)))


## La barrida: el farol atrás, al ras. La cola gira adelantada y lo arrastra; él viene más atrás, y la cadena hace la curva.
func _al_ras() -> void:
	if t < 0.2 or t > 2.05:
		return
	var alto := RAS
	if _media:
		alto = lerpf(RAS, LEVANTA, smoothstep(1.08, 1.34, t))
		alto = lerpf(alto, MEDIA, smoothstep(1.56, 1.70, t))
	var tira := sin(clampf((t - 0.68) / 0.34, 0.0, 1.0) * PI) - sin(clampf((t - 1.58) / 0.34, 0.0, 1.0) * PI)
	var amaga := smoothstep(0.2, 0.5, t) * (1.0 - smoothstep(0.64, 0.74, t)) - smoothstep(1.15, 1.4, t) * (1.0 - smoothstep(1.54, 1.64, t))
	var cola := ADELANTA * tira - 0.45 * amaga  # se carga para el lado contrario, y sale primero
	gekko.modelo.cola_a = gekko.to_global(Vector3(-sin(cola) * BARRE, alto * 1.6 + 0.5 if _media and t > 1.05 else alto + 0.5, -cos(cola) * BARRE))
	var atrasa := -ATRASA * tira
	var medio := Vector3(-sin(atrasa) * BARRE, alto, -cos(atrasa) * BARRE)
	if t < 0.66:
		medio = _puesto.lerp(medio, smoothstep(0.32, 0.66, t))
	if t > 0.32:
		gekko.modelo.farol.llevar(_adentro(gekko.to_global(medio)))
	else:
		_puesto = gekko.to_local(gekko.modelo.farol.centro())
	if t > 1.3 and _una_vez("otra vuelta"):
		_desviado = false
	if t > 1.58 and t < 1.92:
		_sembrar_fuego()
	for cuando: float in [0.72, 1.62]:
		if t >= cuando and _una_vez("gira %s" % cuando):
			Sonidos.tocar(gekko, "corte_cargado", 3.0, 0.6 if cuando < 1.0 or not _media else 0.85)


## La segunda vuelta deja un reguero de fuego por donde pasa el farol: queda encerrada con él. Si se la desvían, no.
func _sembrar_fuego() -> void:
	if _desviado:
		return
	var d := (gekko.modelo.farol.centro() - gekko.global_position) * Vector3(1, 0, 1)
	var va := atan2(d.x, d.z)
	if _una_vez("reguero"):
		_iba = va
	var paso := REGUERO / BARRE
	while absf(angle_difference(_iba, va)) >= paso:
		_iba += paso * signf(angle_difference(_iba, va))
		var p := gekko.global_position + Vector3(sin(_iba), 0, cos(_iba)) * BARRE
		if _reguero.size() * paso < TAU - paso and Terrario.INTERIOR.grow(-0.5).has_point(p + Vector3.UP):
			_reguero.append(FuegoPiso.prender(gekko.get_parent(), p, true, _reguero.size() % REGUERO_LUZ == 0))


## El farol no atraviesa las paredes: en un rincón la soga se acorta.
func _adentro(p: Vector3) -> Vector3:
	var zona := Terrario.INTERIOR.grow(-0.6)
	return p.clamp(zona.position, zona.end)


# ---- los del techo

func _pendulo(delta: float, arana: Arana) -> bool:
	var farol := gekko.modelo.farol
	var ella := _medio(arana)
	var tiempos: Array = AtaquesGekko.PENDULO
	if _una_vez("arranca"):
		_centro = _al_alcance(ella, AtaquesGekko.PENDULO_LLEGA)
		_hacia = ((gekko.global_position - ella) * Vector3(1, 0, 1)).normalized()
		if _hacia.length() < 0.5:
			_hacia = gekko.global_basis.z
	var pasada := -1
	for i in 3:
		if t >= tiempos[i] and t < tiempos[i + 1]:
			pasada = i
	var medio_t: float = (tiempos[pasada] + tiempos[pasada + 1]) / 2.0 if pasada >= 0 else tiempos[0]
	if t < medio_t - FIJA or pasada < 0:
		_centro = _centro.lerp(_al_alcance(ella, AtaquesGekko.PENDULO_LLEGA), 1.0 - exp(-9.0 * delta))
	gekko.seguir_en_el_techo(ella + _hacia * 3.0, delta, AtaquesGekko.TECHO_APURO)
	var lugar := _en_el_pendulo(t)
	if t < tiempos[-1] + 0.2:
		gekko.modelo.latigo = func(donde: float) -> Vector3: return _tramo_latigo(_hacia, _latigo_pendulo(t - LATIGO_ATRASA * donde), donde)
	if t < tiempos[0]:
		lugar = gekko.to_global(_puesto).lerp(lugar, smoothstep(0.1, tiempos[0], t))
	if t < tiempos[-1]:
		farol.llevar(lugar)
	for i in 3:
		var pega: float = (tiempos[i] + tiempos[i + 1]) / 2.0
		var g := [pega, "farol", AtaquesGekko.PENDULO_DANO, false, AtaquesGekko.CHICO * 1.4]
		_avisar(g, (pega - t) / Gekko.RAPIDEZ)
		if t > pega - 0.10 and t < pega + 0.10:
			_golpear("pasada %d" % i, g, arana)
		elif _una_vez("fin %d" % i, t >= pega + 0.10):
			_antes.clear()
		if t > pega - 0.18 and _una_vez("silba %d" % i):
			Sonidos.tocar(gekko, "corte_cargado", 2.0, 0.7 + 0.12 * i)
	return t < AtaquesGekko.PENDULO_DURA


## Ese punto, o lo más cerca que le llega el farol colgado del techo.
func _al_alcance(p: Vector3, llega: float) -> Vector3:
	var d := (p - gekko.global_position) * Vector3(1, 0, 1)
	return p - d + d.limit_length(llega)


## Dónde está el péndulo en ese momento.
func _en_el_pendulo(cuando: float) -> Vector3:
	var tiempos: Array = AtaquesGekko.PENDULO
	var x := 1.0 if cuando < tiempos[0] else -1.0
	for i in 3:
		if cuando >= tiempos[i] and cuando < tiempos[i + 1]:
			x = cos(PI * (cuando - tiempos[i]) / (tiempos[i + 1] - tiempos[i])) * (1.0 if i % 2 == 0 else -1.0)
	var lejos := AtaquesGekko.PENDULO_LEJOS * x
	var lugar := _centro + _hacia * lejos
	lugar.y = BAJO + SOGA_LARGA - sqrt(SOGA_LARGA * SOGA_LARGA - lejos * lejos)
	return _adentro(lugar)


## La cola en el péndulo, en radianes desde abajo. Antes de cada pasada se abre del lado de donde sale; ahí pega el tirón y
## cruza entera antes de que el farol llegue al medio.
func _latigo_pendulo(cuando: float) -> float:
	var tiempos: Array = AtaquesGekko.PENDULO
	if cuando < tiempos[0]:
		return LATIGO_ABRE * smoothstep(0.05, tiempos[0] - 0.12, cuando)
	for i in 3:
		if cuando < tiempos[i + 1]:
			var k: float = (cuando - tiempos[i]) / (tiempos[i + 1] - tiempos[i])
			var lado := 1.0 if i % 2 == 0 else -1.0
			var tiron := lerpf(LATIGO_ABRE, -LATIGO_CRUZA, smoothstep(0.0, 0.40, k))
			return lado * lerpf(tiron, -LATIGO_ABRE if i < 2 else -LATIGO_CRUZA, smoothstep(0.55, 1.0, k))
	return -LATIGO_CRUZA * (1.0 - smoothstep(0.0, 0.5, cuando - tiempos[-1]))


## Para dónde va un tramo de la cola colgada. La base se dobla menos: arriba está el cuerpo.
func _tramo_latigo(hacia: Vector3, angulo: float, donde: float) -> Vector3:
	return Vector3.DOWN.rotated(Vector3.DOWN.cross(hacia).normalized(), angulo * lerpf(0.45, 1.1, donde))


func _pesca(delta: float, arana: Arana) -> bool:
	var farol := gekko.modelo.farol
	var ella := _medio(arana)
	var vez := 0
	for i in AtaquesGekko.PESCA.size():
		if t > AtaquesGekko.PESCA[i] + AtaquesGekko.PESCA_CAE + AtaquesGekko.PESCA_QUEDA:
			vez = i + 1
	gekko.seguir_en_el_techo(ella + (gekko.global_position - ella) * Vector3(1, 0, 1).normalized() * 0.3, delta, AtaquesGekko.TECHO_APURO)
	ella = _al_alcance(ella, AtaquesGekko.PESCA_LLEGA)
	if vez >= AtaquesGekko.PESCA.size():
		return t < AtaquesGekko.PESCA_DURA
	var cae: float = AtaquesGekko.PESCA[vez]
	var pega: float = cae + AtaquesGekko.PESCA_CAE
	if _una_vez("sube %d" % vez):
		_centro = farol.centro()
	# la cola la busca; antes de soltarlo se echa toda para atrás, levantándolo, y pega el latigazo
	var levanta := Vector3.UP * PESCA_LEVANTA * smoothstep(cae - 0.42, cae - 0.10, t)
	var base := gekko.modelo.hueso("cola2")
	var d := (_blanco if t >= cae else ella) - base
	var hacia := (d * Vector3(1, 0, 1)).normalized() if (d * Vector3(1, 0, 1)).length() > 0.3 else gekko.global_basis.z
	var busca := atan2(d.dot(hacia), maxf(-d.y, 0.5))
	gekko.modelo.latigo = func(donde: float) -> Vector3:
		var u := t - LATIGO_ATRASA * 0.8 * donde - cae
		var angulo := lerpf(busca, -PESCA_RECOGE, smoothstep(-0.45, -0.18, u) * (1.0 - smoothstep(-0.12, 0.03, u)))
		angulo += PESCA_PASA * smoothstep(-0.05, 0.05, u) * (1.0 - smoothstep(0.12, 0.45, u))
		return _tramo_latigo(hacia, angulo, donde)
	if t < cae:
		var arriba := Vector3(ella.x, minf(AtaquesGekko.PESCA_ALTO, Terrario.INTERIOR.end.y - AtaquesGekko.PESCA_CUELGA), ella.z)
		_centro = _centro.lerp(arriba, 1.0 - exp(-11.0 * delta))
		_blanco = Vector3(_centro.x, 0.75, _centro.z)
		farol.llevar(_adentro(_centro + levanta))
	else:
		farol.llevar(_adentro((_centro + levanta).lerp(_blanco, pow(clampf((t - cae) / AtaquesGekko.PESCA_CAE, 0.0, 1.0), 1.6))))
	var g := [pega, "farol", AtaquesGekko.PESCA_DANO, false, AtaquesGekko.FUERTE]
	_avisar(g, (pega - t) / Gekko.RAPIDEZ)
	if t >= cae and _una_vez("silba %d" % vez):
		Sonidos.tocar(gekko, "corte_cargado", 3.0, 0.9)
	if t > pega - 0.06 and t < pega + 0.08:
		_golpear("cae %d" % vez, g, arana)
	if nombre and t >= pega and _una_vez("choca %d" % vez):
		_antes.clear()
		estrellar(_blanco - Vector3(0, 0.7, 0))
	return true


# ---- los de la pared: se le tira encima

func _chasquear(arana: Arana) -> bool:
	if t < AtaquesGekko.CHASQUIDOS_SALE:
		for i in 3:
			var cuando: float = AtaquesGekko.CHASQUIDOS[i]
			if t >= cuando and _una_vez("chasquido %d" % i):
				Sonidos.tocar(gekko, "escorpion_chasquido", 14.0, 1.0 + 0.16 * i)
			_brillo_en(gekko.modelo.punto_cabeza(Vector3(0, 1.75, 2.9)), ROJO, (t - cuando) / 0.3)
		_peligro(t / AtaquesGekko.CHASQUIDOS_SALE)
	else:
		_peligro(1.0)
	return _tirarse(arana, AtaquesGekko.CHASQUIDOS_SALE, AtaquesGekko.CHASQUIDOS_VUELA, [0.0, "boca", AtaquesGekko.CHASQUIDOS_DANO, true, AtaquesGekko.FUERTE])


## vez: si se tira más de una vez en el mismo ataque, cuál es.
func _tirarse(arana: Arana, sale: float, rapidez: float, g: Array, vez := "") -> bool:
	if t < sale:
		gekko.mirar_a(arana.global_position, get_physics_process_delta_time(), 6.0)
		if nombre != "chasquidos":
			_avisar([sale + 0.25, "boca", 0.0, false], (sale + 0.25 - t) / Gekko.RAPIDEZ)
			if t > sale - 0.35 and _una_vez("bufa" + vez):
				Sonidos.tocar(gekko, "escorpion_amenaza", 2.0, 1.7)
		return true
	if _una_vez("vuela" + vez):
		_sale = gekko.global_transform
		var ella := arana.global_position
		if nombre == "cazada" and arana.pegada:
			_superficie = gekko._pared_de(arana.lugar_colgada().basis.y)
		_llega = _donde_cae(ella)
		_vuela = maxf(_sale.origin.distance_to(_llega.origin) / rapidez, 0.22)
		gekko.collision_layer = 0
		gekko.modelo.hacer("vuela", 0.04, 0.0, _vuela)
		Sonidos.tocar(gekko, "dash", 6.0, 0.55 if g[3] else 0.75)
	var s := clampf((t - sale) / _vuela, 0.0, 1.0)
	if s < 1.0:
		gekko.global_position = _sale.origin.lerp(_llega.origin, s) + _superficie * 0.8 * sin(s * PI)
		gekko.global_basis = Basis(_sale.basis.get_rotation_quaternion().slerp(_llega.basis.get_rotation_quaternion(), smoothstep(0.0, 0.75, s)))
	elif _una_vez("llega" + vez):
		gekko.global_transform = _llega
		gekko.cara = _superficie
		gekko.collision_layer = Gekko.CAPA
		gekko.modelo.hacer("cae_mordiendo", 0.03)
		Sonidos.tocar(gekko, "sapo_seco", 2.0, 1.1)
		if _superficie == Vector3.UP:
			PisoRoto.golpear(gekko.get_parent(), _llega.origin + _llega.basis.z * 3.6, 2.6 if g[3] else 1.8)
		get_tree().call_group("camara_accion", "sacudir", 0.16)
	if s > 0.8 and t < sale + _vuela + 0.10:
		if g[3] and not _hecho.has("tirado"):
			var d := arana.global_position - _llega.origin
			if Respuesta.acierta(arana, Respuesta.Cual.SALIR, -d, (_medio(arana) - _boca()[1]).length(), 1.6):
				_hecho["tirado"] = true
				_anotar("otra")
				gekko.contestada(arana, g[4])
		if not _hecho.has("tirado" + vez):
			_golpear("tirado" + vez, g, arana, 0.35)
	if _una_vez("afuera" + vez, t >= sale + _vuela + 0.10) and not (nombre == "cazada" and arana.pegada):
		arana.salir_de_adentro(gekko)  # trepada no: sigue agarrada donde estaba
	return t < sale + _vuela + 0.75


## Parado en la superficie que toca, con la boca donde está ella. Contra un borde no entra entero: entonces llega de otro lado.
func _donde_cae(ella: Vector3) -> Transform3D:
	var normal := _superficie
	var va := (ella - _sale.origin).slide(normal)
	va = va.normalized() if va.length() > 0.5 else (_sale.basis.z.slide(normal)).normalized()
	if normal == Vector3.UP:
		return gekko.parado(gekko.sobre(Vector3(ella.x, 0, ella.z) - va * 4.3, normal), normal, va)
	var mejor := va
	var menos := INF
	for giro: float in [0.0, PI * 0.5, -PI * 0.5, PI]:
		var d := va.rotated(normal, giro)
		var p := ella - d * 3.8
		var falta := (gekko.sobre(p, normal) - p).slide(normal).length()
		if falta < menos - 0.3:
			menos = falta
			mejor = d
	return gekko.parado(gekko.sobre(ella - mejor * 3.8, normal), normal, mejor)


# ---- pegar

func _medio(arana: Arana) -> Vector3:
	return arana.global_position + arana.global_basis.y * 0.95


func _boca() -> Array[Vector3]:
	return [gekko.modelo.punto_cabeza(Vector3(0, 1.05, 3.1)), gekko.modelo.punto_cabeza(Vector3(0, 1.05, 4.4))]


## De dónde a dónde va lo que corta en este momento.
func _filo(con: String) -> Array[Vector3]:
	var farol := gekko.modelo.farol
	match con:
		"boca":
			return _boca()
		"cuerpo":
			return [gekko.to_global(Vector3(0, 0.7, -1.5)), gekko.to_global(Vector3(0, 0.7, 4.6))]
		"soga":
			var base := gekko.to_global(Vector3(0, 0.6, -3.6))
			return [base, farol.fondo() if farol.fondo().distance_to(base) > 1.0 else farol.centro()]
	return [farol.lugar, farol.fondo()]


## Cada golpe toca una sola vez, aunque no haya entrado: si lo esquivó, lo esquivó.
func _golpear(cual: String, g: Array, arana: Arana, sobra := 0.0) -> void:
	if _hecho.has(cual) or arana.vida.actual <= 0.0:
		return
	if g[1] == "cuerpo" or g[1] == "soga" and not (_media and t > 1.3):  # la vuelta al ras también se salta
		var d := (gekko.global_position - arana.global_position).slide(gekko.cara)
		var como := Respuesta.Cual.SALTAR if g[1] == "soga" else Respuesta.Cual.COSTADO
		if _le_pasa_cerca(g, arana) and Respuesta.acierta(arana, como, d, 0.0, 1.0):
			_hecho[cual] = true
			_anotar("otra")
			gekko.contestada(arana, g[4])
			return
	var filo := _filo(g[1])
	var medio := _medio(arana)
	var gordo: float = ARANA + sobra + {"boca": BOCA, "farol": FAROL, "soga": SOGA, "cuerpo": 0.8, "lengua": 0.5}[g[1]]
	var punto := donde_toca(medio, _antes, filo, gordo)
	var corte := filo[1] - (_antes[1] if _antes else gekko.global_position)
	_antes = filo
	if not punto.is_finite():
		return
	_hecho[cual] = true
	var golpe := Golpe.new(g[2], clampf(g[2] / 12.0, 0.7, 2.0), gekko)
	golpe.desviable = not g[3]
	golpe.remata = true
	golpe.punto = punto.lerp(medio, 0.5)
	golpe.direccion = corte.normalized()
	_pega = g
	arana.vida.recibir(golpe)
	Impacto.mostrar(gekko.get_parent(), golpe)
	_pega = []


## Dónde lo toca el filo, yendo de donde estaba a donde está. INF: no lo toca.
static func donde_toca(medio: Vector3, antes: Array[Vector3], filo: Array[Vector3], gordo: float) -> Vector3:
	var pasos := 4 if antes else 1
	for i in pasos:
		var s := float(i + 1) / pasos
		var a := antes[0].lerp(filo[0], s) if antes else filo[0]
		var b := antes[1].lerp(filo[1], s) if antes else filo[1]
		var punto := Geometry3D.get_closest_point_to_segment(medio, a, b)
		if punto.distance_to(medio) < gordo:
			return punto
	return Vector3.INF


## La respuesta vale solo si lo que pasa le iba a dar: que la soga ya esté de su lado, o él encima.
func _le_pasa_cerca(g: Array, arana: Arana) -> bool:
	var filo := _filo(g[1])
	var p := Geometry3D.get_closest_point_to_segment(_medio(arana), filo[0], filo[1])
	return (p - _medio(arana)).slide(gekko.cara).length() < (1.6 if g[1] == "soga" else 3.0)


## Lo llama gekko.gd cuando la vida de la araña avisa que lo desvió. Devuelve el golpe.
func anotar_desvio() -> Array:
	if _pega:
		_anotar("F")
		if _pega[1] in ["farol", "soga"]:
			_desviado = true
			for f in _reguero:
				if is_instance_valid(f):
					f.apagar()
	return _pega


func _anotar(con: String) -> void:
	contesto = con if contesto in ["", con] else "varias"


## El farol pega contra el piso: lo raja, salta fuego y queda prendido.
func estrellar(punto: Vector3) -> void:
	Sonidos.tocar(gekko, "sapo_aplasta", -4.0, 1.35)
	get_tree().call_group("camara_accion", "sacudir", 0.18)
	if gekko.cara.y > 0.5 or punto.y < 1.0:
		PisoRoto.golpear(gekko.get_parent(), punto, 2.2)
		_reguero.append(FuegoPiso.prender(gekko.get_parent(), punto))


# ---- avisar

func _avisar(g: Array, falta: float) -> void:
	if falta <= 0.0:
		return
	var con_farol: bool = g[1] in ["farol", "soga"]
	if con_farol and falta < CRECE:
		gekko.modelo.farol.llama = maxf(gekko.modelo.farol.llama, 1.0 - falta / CRECE)
	if g[3] and falta < CRECE_ROJO:
		_peligro(1.0 - falta / CRECE_ROJO)
	var antes := AVISA_ROJO if g[3] else AVISA
	if falta > antes:
		return
	if g[3] and _una_vez("rojo %s" % g[0]):
		Sonidos.tocar(gekko, "chispazo", 10.0, 0.5)
	_brillo_en(gekko.modelo.farol.centro() if con_farol else gekko.modelo.punto_cabeza(Vector3(0, 1.2, 4.3)), ROJO if g[3] else CREMA, 1.0 - falta / antes)


## Viene algo que no se desvía: el farol, la luz que tira y los ojos se le ponen rojos. Es lo único que se ve rojo.
func _peligro(cuanto: float) -> void:
	gekko.modelo.farol.peligro = smoothstep(0.0, 0.3, cuanto)
	gekko.modelo.farol.llama = maxf(gekko.modelo.farol.llama, cuanto)
	gekko.modelo.ojos.peligro = gekko.modelo.farol.peligro


func _brillo_en(lugar: Vector3, color: Color, avance: float) -> void:
	if avance > 0.0 and avance < 1.0:
		_brillo.mostrar(lugar, color, avance)


func _una_vez(que: String, si := true) -> bool:
	if not si or _hecho.has(que):
		return false
	_hecho[que] = true
	return true
