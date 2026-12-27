class_name CombateGecko
extends Node3D
## Lleva los ataques de Yamori: los tiempos, a quién toca cada golpe, el camino del farol y lo que avisa. Los estados los
## lleva gecko.gd, y los números están en ataques_gecko.gd. El farol sale de donde esté colgando y vuela por acá: la llama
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
const BARRE := 11.0
## La cola va adelante y el farol atrás: cuánto en la barrida (radianes), cuánto antes en los del techo, y en el farolazo,
## cuándo sale el farol (la cola ya salió).
const ADELANTA := 0.50
const ATRASA := 0.30
const ANTES := 0.17
const SUELTA := 1.86
## Cada cuánto la vuelta de la barrida viene a media altura.
const CAMBIA := 0.5
## Aguanta el farol en lo alto un rato más, contra la que esquiva siempre antes de tiempo.
const TARDA := 0.38
const TARDA_EN := 1.80
const SOGA_LARGA := 12.5
const BAJO := 1.0

var gecko: Gecko
var nombre := ""
var t := 0.0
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
var _brillo := Destello.new()
var _sale: Transform3D
var _llega: Transform3D
var _vuela := 0.0


func _init(de: Gecko) -> void:
	gecko = de


func _ready() -> void:
	add_child(_brillo)


func empezar(cual: String) -> void:
	nombre = cual
	t = 0.0
	contesto = ""
	_hecho.clear()
	_antes.clear()
	_pega = []
	_vuela = 0.0
	_espera = 0.0
	_datos = AtaquesGecko.PISO.get(cual, {})
	_puesto = gecko.to_local(gecko.modelo.farol.centro())
	_media = cual == "barrida" and (fuerza_variante == "media" or fuerza_variante != "ras" and gecko.azar.randf() < CAMBIA)
	if cual == "ronda" and (fuerza_variante == "tarde" or fuerza_variante == "" and gecko.apura_esquive()):
		_espera = TARDA
	if _datos:
		gecko.modelo.hacer(cual, 0.08)
	elif cual in ["pendulo", "pesca"]:
		gecko.modelo.hacer("cuelga", 0.2)
	else:
		gecko.modelo.hacer("apunta" if cual == "salto" else "acecho", 0.12)


func cortar() -> void:
	nombre = ""
	_datos = {}
	_pega = []
	gecko.collision_layer = Gecko.CAPA
	quieta()


func quieta() -> void:
	_brillo.hide()
	gecko.modelo.farol.llama = 0.0


func pasar(delta: float, arana: Arana) -> bool:
	var farol := gecko.modelo.farol
	farol.llama = 0.0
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
			sigue = _tirarse(arana, AtaquesGecko.SALTO_PREPARA, AtaquesGecko.SALTO_VUELA, [0.0, "boca", AtaquesGecko.SALTO_DANO, false, AtaquesGecko.FUERTE])
		"chasquidos":
			t += delta
			sigue = _chasquear(arana)
		_:
			sigue = _en_el_piso(delta, arana)
	return sigue and nombre != ""


# ---- los del piso (y los de la pared, si las dos están en la misma)

func _en_el_piso(delta: float, arana: Arana) -> bool:
	gecko.modelo.rapidez = Gecko.RAPIDEZ
	if _espera > 0.0 and t >= TARDA_EN:
		_espera -= delta
		gecko.modelo.rapidez = 0.0
		_girar(delta, arana)
	else:
		var antes := t
		t += delta
		_girar(delta, arana)
		_mover(antes, delta, arana)
	if nombre == "ronda":
		_por_arriba(arana)
	elif nombre == "barrida":
		_al_ras()
	for i in _datos.golpes.size():
		var g: Array = _datos.golpes[i]
		if nombre == "barrida" and i == 1 and _media:
			g = [g[0], g[1], g[2] + 2.0, false, g[4]]
		var falta: float = (g[0] - t + frena(g[0])) / Gecko.RAPIDEZ
		_avisar(g, falta)
		var abre := ABRE_SOGA if g[1] == "soga" else (Vector2(0.17, 0.17) if g[1] == "cuerpo" else ABRE)
		if t > g[0] - abre.x and t < g[0] + abre.y:
			_golpear("golpe %d" % i, g, arana)
		elif _una_vez("fin %d" % i, t >= g[0] + abre.y):
			_antes.clear()
	return t < _datos.dura if _datos else false


## Cuánto le falta quedarse con el farol en alto antes de ese momento.
func frena(cuando: float) -> float:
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
	gecko.mirar_a(arana.global_position, delta, GIRO)


func _mover(antes: float, delta: float, arana: Arana) -> void:
	for g: Array in _datos.get("giros", []):
		if t > g[0] and antes < g[1]:
			gecko.rotate(gecko.cara, g[2] * (smoothstep(g[0], g[1], t) - smoothstep(g[0], g[1], antes)))
			gecko.orthonormalize()
	var d := (arana.global_position - gecko.global_position).slide(gecko.cara)
	for i in _datos.avances.size():
		var a: Array = _datos.avances[i]
		if t < a[0] or antes > a[1]:
			continue
		if _una_vez("avance %d" % i):
			_hecho["largo %d" % i] = a[2] if _datos.has("derecho") else clampf(d.length() - CERCA, 0.0, a[2])
			if _datos.has("derecho"):
				gecko.collision_layer = 0
				Sonidos.tocar(gecko, "dash", 5.0, 0.6)
		var paso: float = _hecho["largo %d" % i] * (smoothstep(a[0], a[1], t) - smoothstep(a[0], a[1], antes))
		gecko.andar(gecko.global_basis.z * paso / delta, delta)
		if _datos.has("derecho") and t >= a[1]:
			gecko.collision_layer = Gecko.CAPA
			arana.salir_de_adentro(gecko)


## El farolazo. La cola se para apuntando a la araña por atrás, con el farol colgando de la punta; pega el chicotazo para ese
## lado, y recién ahí sale el farol y cae adelante, donde está ella.
func _por_arriba(arana: Arana) -> void:
	if t < 1.2 or t > 2.35:
		return
	var farol := gecko.modelo.farol
	if t < 2.0 - FIJA:
		var ella := gecko.to_local(_medio(arana))
		_blanco = Vector3(clampf(ella.x, -3.0, 3.0), 0.75, clampf(ella.z, 4.4, 9.5))
	var atras := Vector3(-_blanco.x * 0.9, 9.5, -7.5)
	var sobre := Vector3(_blanco.x * 0.5, 14.0, 1.0)
	var adelante := Vector3(_blanco.x * 1.25, 6.5, _blanco.z)
	var s := smoothstep(1.76, 1.92, t)
	gecko.modelo.cola_a = gecko.to_global(atras.lerp(sobre, s).lerp(sobre.lerp(adelante, s), s))
	if t < SUELTA:
		if _una_vez("junta"):
			_puesto = gecko.to_local(farol.centro())
		var cuelga := gecko.global_basis * Vector3(0, lerpf(-1.6, 0.9, smoothstep(1.35, 1.76, t)), lerpf(-0.6, -2.6, smoothstep(1.3, 1.7, t)))
		farol.llevar(gecko.to_global(_puesto).lerp(farol.nace() + cuelga, smoothstep(1.2, 1.5, t)))
	else:
		if _una_vez("silba"):
			_visto = farol.centro() - farol.nace()
			Sonidos.tocar(gecko, "corte_cargado", 1.0, 0.75)
		farol.chicotear(_visto, gecko.to_global(_blanco), pow(clampf((t - SUELTA) / (2.0 - SUELTA), 0.0, 1.0), 1.5))
	if t >= 2.0 and _una_vez("cae"):
		estrellar(gecko.to_global(_blanco - Vector3(0, 0.7, 0)))


## La barrida: el farol atrás, al ras. La cola gira adelantada y lo arrastra; él viene más atrás, y la cadena hace la curva.
func _al_ras() -> void:
	if t < 0.2 or t > 2.05:
		return
	var alto := RAS
	if _media:
		alto = lerpf(RAS, MEDIA, smoothstep(1.15, 1.45, t))
	var tira := sin(clampf((t - 0.68) / 0.34, 0.0, 1.0) * PI) - sin(clampf((t - 1.58) / 0.34, 0.0, 1.0) * PI)
	var amaga := smoothstep(0.2, 0.5, t) * (1.0 - smoothstep(0.64, 0.74, t)) - smoothstep(1.15, 1.4, t) * (1.0 - smoothstep(1.54, 1.64, t))
	var cola := ADELANTA * tira - 0.45 * amaga  # se carga para el lado contrario, y sale primero
	gecko.modelo.cola_a = gecko.to_global(Vector3(-sin(cola) * BARRE, alto + 0.5, -cos(cola) * BARRE))
	var atrasa := -ATRASA * tira
	var medio := Vector3(-sin(atrasa) * BARRE, alto, -cos(atrasa) * BARRE)
	if t < 0.66:
		medio = _puesto.lerp(medio, smoothstep(0.32, 0.66, t))
	if t > 0.32:
		gecko.modelo.farol.llevar(_adentro(gecko.to_global(medio)))
	else:
		_puesto = gecko.to_local(gecko.modelo.farol.centro())
	for cuando: float in [0.72, 1.62]:
		if t >= cuando and _una_vez("gira %s" % cuando):
			Sonidos.tocar(gecko, "corte_cargado", 3.0, 0.6 if cuando < 1.0 or not _media else 0.85)


## El farol no atraviesa las paredes: en un rincón la soga se acorta.
func _adentro(p: Vector3) -> Vector3:
	var zona := Terrario.INTERIOR.grow(-0.6)
	return p.clamp(zona.position, zona.end)


# ---- los del techo

func _pendulo(delta: float, arana: Arana) -> bool:
	var farol := gecko.modelo.farol
	var ella := _medio(arana)
	var tiempos := AtaquesGecko.PENDULO
	if _una_vez("arranca"):
		_centro = ella
		_hacia = ((gecko.global_position - ella) * Vector3(1, 0, 1)).normalized()
		if _hacia.length() < 0.5:
			_hacia = gecko.global_basis.z
	var pasada := -1
	for i in 3:
		if t >= tiempos[i] and t < tiempos[i + 1]:
			pasada = i
	var medio_t: float = (tiempos[pasada] + tiempos[pasada + 1]) / 2.0 if pasada >= 0 else tiempos[0]
	if t < medio_t - FIJA or pasada < 0:
		_centro = _centro.lerp(ella, 1.0 - exp(-9.0 * delta))
	gecko.seguir_en_el_techo(_centro + _hacia * 3.0, delta)
	var lugar := _en_el_pendulo(t)
	if t < tiempos[-1] + 0.2:
		gecko.modelo.cola_a = _en_el_pendulo(t + ANTES * (1.0 if t > tiempos[0] else 3.0))
	if t < tiempos[0]:
		lugar = gecko.to_global(_puesto).lerp(lugar, smoothstep(0.1, tiempos[0], t))
	if t < tiempos[-1]:
		farol.llevar(lugar)
	for i in 3:
		var pega: float = (tiempos[i] + tiempos[i + 1]) / 2.0
		var g := [pega, "farol", AtaquesGecko.PENDULO_DANO, false, AtaquesGecko.CHICO * 1.4]
		_avisar(g, (pega - t) / Gecko.RAPIDEZ)
		if t > pega - 0.10 and t < pega + 0.10:
			_golpear("pasada %d" % i, g, arana)
		elif _una_vez("fin %d" % i, t >= pega + 0.10):
			_antes.clear()
		if t > pega - 0.18 and _una_vez("silba %d" % i):
			Sonidos.tocar(gecko, "corte_cargado", 2.0, 0.7 + 0.12 * i)
	return t < AtaquesGecko.PENDULO_DURA


## Dónde está el péndulo en ese momento.
func _en_el_pendulo(cuando: float) -> Vector3:
	var tiempos := AtaquesGecko.PENDULO
	var x := 1.0 if cuando < tiempos[0] else -1.0
	for i in 3:
		if cuando >= tiempos[i] and cuando < tiempos[i + 1]:
			x = cos(PI * (cuando - tiempos[i]) / (tiempos[i + 1] - tiempos[i])) * (1.0 if i % 2 == 0 else -1.0)
	var lejos := AtaquesGecko.PENDULO_LEJOS * x
	var lugar := _centro + _hacia * lejos
	lugar.y = BAJO + SOGA_LARGA - sqrt(SOGA_LARGA * SOGA_LARGA - lejos * lejos)
	return _adentro(lugar)


func _pesca(delta: float, arana: Arana) -> bool:
	var farol := gecko.modelo.farol
	var ella := _medio(arana)
	var vez := 0
	for i in AtaquesGecko.PESCA.size():
		if t > AtaquesGecko.PESCA[i] + AtaquesGecko.PESCA_CAE + AtaquesGecko.PESCA_QUEDA:
			vez = i + 1
	gecko.seguir_en_el_techo(ella + (gecko.global_position - ella) * Vector3(1, 0, 1).normalized() * 0.3, delta)
	if vez >= AtaquesGecko.PESCA.size():
		return t < AtaquesGecko.PESCA_DURA
	var cae: float = AtaquesGecko.PESCA[vez]
	var pega: float = cae + AtaquesGecko.PESCA_CAE
	if _una_vez("sube %d" % vez):
		_centro = farol.centro()
	if t < cae:
		var arriba := Vector3(ella.x, minf(AtaquesGecko.PESCA_ALTO, Terrario.INTERIOR.end.y - AtaquesGecko.PESCA_CUELGA), ella.z)
		_centro = _centro.lerp(arriba, 1.0 - exp(-11.0 * delta))
		# la cola la busca primero; antes de soltarlo lo recoge para el otro lado, y larga el tirón
		var recoge := smoothstep(cae - 0.40, cae - 0.16, t) * (1.0 - smoothstep(cae - 0.12, cae, t))
		var base := gecko.modelo.hueso("cola2")
		var atras := base + ((base - ella) * Vector3(1, 0, 1) - gecko.global_basis.z * 3.0).normalized() * 6.0 + Vector3.DOWN * 2.5
		gecko.modelo.cola_a = ella.lerp(atras, recoge * 0.8)
		_blanco = Vector3(_centro.x, 0.75, _centro.z)
		farol.llevar(_centro)
	else:
		gecko.modelo.cola_a = _blanco
		farol.llevar(_adentro(_centro.lerp(_blanco, pow(clampf((t - cae) / AtaquesGecko.PESCA_CAE, 0.0, 1.0), 1.6))))
	var g := [pega, "farol", AtaquesGecko.PESCA_DANO, false, AtaquesGecko.FUERTE]
	_avisar(g, (pega - t) / Gecko.RAPIDEZ)
	if t >= cae and _una_vez("silba %d" % vez):
		Sonidos.tocar(gecko, "corte_cargado", 3.0, 0.9)
	if t > pega - 0.06 and t < pega + 0.08:
		_golpear("cae %d" % vez, g, arana)
	if nombre and t >= pega and _una_vez("choca %d" % vez):
		_antes.clear()
		estrellar(_blanco - Vector3(0, 0.7, 0))
	return true


# ---- los de la pared: se le tira encima

func _chasquear(arana: Arana) -> bool:
	if t < AtaquesGecko.CHASQUIDOS_SALE:
		for i in 3:
			var cuando: float = AtaquesGecko.CHASQUIDOS[i]
			if t >= cuando and _una_vez("chasquido %d" % i):
				Sonidos.tocar(gecko, "escorpion_chasquido", 14.0, 1.0 + 0.16 * i)
			_brillo_en(gecko.modelo.punto_cabeza(Vector3(0, 1.75, 2.9)), ROJO if i == 2 else CREMA, (t - cuando) / 0.3)
	return _tirarse(arana, AtaquesGecko.CHASQUIDOS_SALE, AtaquesGecko.CHASQUIDOS_VUELA, [0.0, "boca", AtaquesGecko.CHASQUIDOS_DANO, true, AtaquesGecko.FUERTE])


## vez: si se tira más de una vez en el mismo ataque, cuál es.
func _tirarse(arana: Arana, sale: float, rapidez: float, g: Array, vez := "") -> bool:
	if t < sale:
		gecko.mirar_a(arana.global_position, get_physics_process_delta_time(), 6.0)
		if nombre != "chasquidos":
			_avisar([sale + 0.25, "boca", 0.0, false], (sale + 0.25 - t) / Gecko.RAPIDEZ)
			if t > sale - 0.35 and _una_vez("bufa" + vez):
				Sonidos.tocar(gecko, "escorpion_amenaza", 2.0, 1.7)
		return true
	if _una_vez("vuela" + vez):
		_sale = gecko.global_transform
		var ella := arana.global_position
		var va := (ella - _sale.origin) * Vector3(1, 0, 1)
		va = va.normalized() if va.length() > 0.5 else gecko.cara
		_llega = gecko.parado(gecko.sobre(Vector3(ella.x, 0, ella.z) - va * 4.3, Vector3.UP), Vector3.UP, va)
		_vuela = maxf(_sale.origin.distance_to(_llega.origin) / rapidez, 0.22)
		gecko.collision_layer = 0
		gecko.modelo.hacer("vuela", 0.04, 0.0, _vuela)
		Sonidos.tocar(gecko, "dash", 6.0, 0.55 if g[3] else 0.75)
	var s := clampf((t - sale) / _vuela, 0.0, 1.0)
	if s < 1.0:
		gecko.global_position = _sale.origin.lerp(_llega.origin, s) + Vector3.UP * 0.8 * sin(s * PI)
		gecko.global_basis = Basis(_sale.basis.get_rotation_quaternion().slerp(_llega.basis.get_rotation_quaternion(), smoothstep(0.0, 0.75, s)))
	elif _una_vez("llega" + vez):
		gecko.global_transform = _llega
		gecko.cara = Vector3.UP
		gecko.collision_layer = Gecko.CAPA
		gecko.modelo.hacer("cae_mordiendo", 0.03)
		Sonidos.tocar(gecko, "sapo_seco", 2.0, 1.1)
		PisoRoto.golpear(gecko.get_parent(), _llega.origin + _llega.basis.z * 3.6, 2.6 if g[3] else 1.8)
		get_tree().call_group("camara_accion", "sacudir", 0.16)
	if s > 0.8 and t < sale + _vuela + 0.10:
		if g[3] and not _hecho.has("tirado"):
			var d := arana.global_position - _llega.origin
			if Respuesta.acierta(arana, Respuesta.Cual.SALIR, -d, (_medio(arana) - _boca()[1]).length(), 1.6):
				_hecho["tirado"] = true
				_anotar("otra")
				gecko.contestada(arana, g[4])
		if not _hecho.has("tirado" + vez):
			_golpear("tirado" + vez, g, arana, 0.35)
	if _una_vez("afuera" + vez, t >= sale + _vuela + 0.10):
		arana.salir_de_adentro(gecko)
	return t < sale + _vuela + 0.75


# ---- pegar

func _medio(arana: Arana) -> Vector3:
	return arana.global_position + arana.global_basis.y * 0.95


func _boca() -> Array[Vector3]:
	return [gecko.modelo.punto_cabeza(Vector3(0, 1.05, 3.1)), gecko.modelo.punto_cabeza(Vector3(0, 1.05, 4.4))]


## De dónde a dónde va lo que corta en este momento.
func _filo(con: String) -> Array[Vector3]:
	var farol := gecko.modelo.farol
	match con:
		"boca":
			return _boca()
		"cuerpo":
			return [gecko.to_global(Vector3(0, 0.7, -1.5)), gecko.to_global(Vector3(0, 0.7, 4.6))]
		"soga":
			var base := gecko.to_global(Vector3(0, 0.6, -3.6))
			return [base, farol.fondo() if farol.fondo().distance_to(base) > 1.0 else farol.centro()]
	return [farol.lugar, farol.fondo()]


## Cada golpe toca una sola vez, aunque no haya entrado: si lo esquivó, lo esquivó.
func _golpear(cual: String, g: Array, arana: Arana, sobra := 0.0) -> void:
	if _hecho.has(cual) or arana.vida.actual <= 0.0:
		return
	if g[3] and g[1] in ["soga", "cuerpo"]:
		var d := (gecko.global_position - arana.global_position).slide(gecko.cara)
		var como := Respuesta.Cual.SALTAR if g[1] == "soga" else Respuesta.Cual.COSTADO
		if _le_pasa_cerca(g, arana) and Respuesta.acierta(arana, como, d, 0.0, 1.0):
			_hecho[cual] = true
			_anotar("otra")
			gecko.contestada(arana, g[4])
			return
	var filo := _filo(g[1])
	var medio := _medio(arana)
	var gordo: float = ARANA + sobra + {"boca": BOCA, "farol": FAROL, "soga": SOGA, "cuerpo": 0.8, "lengua": 0.5}[g[1]]
	var punto := donde_toca(medio, _antes, filo, gordo)
	var corte := filo[1] - (_antes[1] if _antes else gecko.global_position)
	_antes = filo
	if not punto.is_finite():
		return
	_hecho[cual] = true
	var golpe := Golpe.new(g[2], clampf(g[2] / 12.0, 0.7, 2.0), gecko)
	golpe.desviable = not g[3]
	golpe.remata = true
	golpe.punto = punto.lerp(medio, 0.5)
	golpe.direccion = corte.normalized()
	_pega = g
	arana.vida.recibir(golpe)
	Impacto.mostrar(gecko.get_parent(), golpe)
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
	return (p - _medio(arana)).slide(gecko.cara).length() < (1.6 if g[1] == "soga" else 3.0)


## Lo llama gecko.gd cuando la vida de la araña avisa que lo desvió. Devuelve el golpe.
func anotar_desvio() -> Array:
	if _pega:
		_anotar("F")
	return _pega


func _anotar(con: String) -> void:
	contesto = con if contesto in ["", con] else "varias"


## El farol pega contra el piso: lo raja, salta fuego y queda prendido.
func estrellar(punto: Vector3) -> void:
	Sonidos.tocar(gecko, "sapo_aplasta", -4.0, 1.35)
	get_tree().call_group("camara_accion", "sacudir", 0.18)
	if gecko.cara.y > 0.5 or punto.y < 1.0:
		PisoRoto.golpear(gecko.get_parent(), punto, 2.2)
		FuegoPiso.prender(gecko.get_parent(), punto)


# ---- avisar

func _avisar(g: Array, falta: float) -> void:
	if falta <= 0.0:
		return
	var con_farol: bool = g[1] in ["farol", "soga"]
	if con_farol and falta < CRECE:
		gecko.modelo.farol.llama = maxf(gecko.modelo.farol.llama, 1.0 - falta / CRECE)
	var antes := AVISA_ROJO if g[3] else AVISA
	if falta > antes:
		return
	if g[3] and _una_vez("rojo %s" % g[0]):
		Sonidos.tocar(gecko, "chispazo", 10.0, 0.5)
	_brillo_en(gecko.modelo.farol.centro() if con_farol else gecko.modelo.punto_cabeza(Vector3(0, 1.2, 4.3)), ROJO if g[3] else CREMA, 1.0 - falta / antes)


func _brillo_en(lugar: Vector3, color: Color, avance: float) -> void:
	if avance > 0.0 and avance < 1.0:
		_brillo.mostrar(lugar, color, avance)


func _una_vez(que: String, si := true) -> bool:
	if not si or _hecho.has(que):
		return false
	_hecho[que] = true
	return true
