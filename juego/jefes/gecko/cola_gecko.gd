class_name ColaGecko
extends Node3D
## La cola de Yamori, que sigue peleando sola después de soltarse: parada como una cobra, con el farol. Él la hace atacar
## cuando le toca, y nunca los dos a la vez. Se aparta de la araña a los saltos; después de cada ataque queda con el farol
## enterrado un rato, y ahí se la alcanza. Muere con dos cortes, pero es la única luz.
## El origen está en el piso, al pie de la cola, y ataca para +Z.

const AGUANTA := 2
const LEJOS := 7.5
const PEGADA := 4.6
const VELOCIDAD := 8.0
const ESCAPA := 13.0
const BROTA := 0.7
## Los farolazos: cuándo pega cada uno. Y la barrida: cuándo pasa cada vuelta por donde está ella.
const FAROLAZOS := [1.0, 1.85]
const FAROLAZO_DANO := 18.0
const BARRIDAS := [1.0, 2.0]
const BARRIDA_DANO := 15.0
const RADIO := 8.0
## Cuánto queda clavada después de atacar, y si le desviaron.
const CLAVADA := 0.9
const BOBA := 1.6

var gecko: Gecko
var modelo := ModeloGecko.new()
var vida := Vida.new()
var estado := "nace"

var _t := 0.0
var _dura := BROTA
var _pivote := Node3D.new()
var _golpes := 0
var _dobla := 0.0           # cuánto se inclina para adelante
var _meta_dobla := 0.0
var _latigo := 0.0
var _floja := 0.0           # muerta, se cae de largo
var _salta := 0.0
var _hecho := {}
var _blanco := Vector3.ZERO
var _puesto := Vector3.ZERO
var _desde := Vector3.ZERO
var _antes: Array[Vector3] = []
var _gira := 0.0
var _brillo := CombateGecko.Destello.new()
var _ultimo := ""
var _zona := ZonaGolpeable.new()


func _init(de: Gecko) -> void:
	gecko = de


func _ready() -> void:
	add_child(_pivote)
	modelo.solo = ModeloGecko.DE_LA_COLA
	modelo.add_child(preload("res://jefes/gecko/gecko.glb").instantiate())
	_pivote.add_child(modelo)
	modelo.hacer("cola_suelta", 0.0)
	modelo.encima = _torcer
	modelo.pasar(0.001)
	_pivote.position = -to_local(modelo.hueso("cola1")) + Vector3.UP * 0.15
	modelo.farol.plantar()
	add_child(_brillo)
	vida.name = "Vida"
	vida.maxima = AGUANTA
	vida.defensa = _aguantar
	vida.suena = "golpe_carne"
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(morir)
	add_child(vida)
	_zona.vida = vida
	_zona.position = Vector3(0, 1.4, 0)
	var forma := CollisionShape3D.new()
	var tubo := CapsuleShape3D.new()
	tubo.radius = 0.95
	tubo.height = 3.2
	forma.shape = tubo
	_zona.add_child(forma)
	add_child(_zona)


func viva() -> bool:
	return estado != "muerta"


func ocupada() -> bool:
	return estado in ["nace", "farolazo", "barrida"]


func atacar(cual := "") -> void:
	if not viva():
		return
	if not cual:
		cual = "barrida" if _ultimo == "farolazo" else ("farolazo" if _ultimo else ["farolazo", "barrida"][gecko.azar.randi() % 2])
	_ultimo = cual
	_hecho.clear()
	_antes.clear()
	_puesto = modelo.farol.centro()
	_gira = 0.0
	_pasar(cual, INF)
	Sonidos.tocar(self, "madera_cruje", 4.0, 1.7)


func _physics_process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	_t += delta
	_brillo.hide()
	modelo.farol.llama = 0.0
	_meta_dobla = 0.0
	if arana and viva():
		match estado:
			"nace":
				_latigo = 1.0 - _t / _dura * 0.6
				if _t >= _dura:
					_pasar("ronda", INF)
			"ronda":
				_latigo = 0.35
				_rondar(delta, arana)
			"farolazo":
				_farolazo(delta, arana)
			"barrida":
				_barrer(delta, arana)
			"clavada":
				_latigo = 0.6
				_meta_dobla = 0.45
				if _t >= _dura:
					_pasar("ronda", INF)
	if not viva() and _floja > 0.0:  # el farol queda volcado al lado de la punta
		var punta := modelo.farol.nace()
		var volcado := punta + (punta - modelo.hueso("cola4")).slide(Vector3.UP).normalized() * (modelo.farol.corta + FarolGecko.CENTRO)
		volcado.y = 0.55
		modelo.farol.llevar(modelo.farol.centro().lerp(volcado, 1.0 - exp(-10.0 * delta)))
	_dobla = lerpf(_dobla, _meta_dobla, 1.0 - exp(-14.0 * delta))
	modelo.pasar(delta)


## Se menea entera y se inclina: lo que se le suma a la pose de cobra.
func _torcer() -> void:
	for i in 7:
		if _floja > 0.0:
			modelo.aflojar("cola%d" % (i + 1), _floja)
		modelo.torcer("cola%d" % (i + 1), Vector3.RIGHT, _dobla * (0.34 if i < 3 else 0.12))
		modelo.torcer("cola%d" % (i + 1), Vector3.BACK, _latigo * 0.16 * sin(Time.get_ticks_msec() * 0.009 - i * 0.9))


func _rondar(delta: float, arana: Arana) -> void:
	var d := (arana.global_position - global_position) * Vector3(1, 0, 1)
	var lejos := d.length()
	_mirar(d, delta, 7.0)
	var va := 0.0
	if lejos < PEGADA:
		va = -ESCAPA
	elif lejos > LEJOS + 1.0:
		va = VELOCIDAD
	elif lejos < LEJOS - 1.0:
		va = -VELOCIDAD * 0.6
	_salta = fposmod(_salta + delta * 3.4, 1.0) if va else 0.0
	_pivote.position.y = 0.15 - _base_y() + absf(sin(_salta * PI)) * 0.7
	if va:
		var rumbo := d / maxf(lejos, 0.01)
		var antes := global_position
		_ir(global_position + rumbo * va * delta * (0.4 + sin(_salta * PI)))
		if antes.distance_to(global_position) < absf(va) * delta * 0.15:  # contra una pared: sale de costado
			_ir(global_position + rumbo.cross(Vector3.UP) * absf(va) * delta)


func _base_y() -> float:
	return (modelo.hueso("cola1") - _pivote.global_position).y


func _ir(p: Vector3) -> void:
	var zona := Terrario.INTERIOR.grow(-2.0)
	global_position = Vector3(clampf(p.x, zona.position.x, zona.end.x), 0.0, clampf(p.z, zona.position.z, zona.end.z))


func _mirar(d: Vector3, delta: float, rapidez: float) -> void:
	if d.length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(d.x, d.z), rapidez * delta)


# ---- los dos ataques

## Levanta el farol y lo deja caer donde está ella, dos veces. Se desvía.
func _farolazo(delta: float, arana: Arana) -> void:
	var vez := 0 if _t < FAROLAZOS[0] + 0.25 else 1
	var pega: float = FAROLAZOS[vez]
	var ella := arana.global_position + Vector3.UP * 0.95
	if _t < pega - CombateGecko.FIJA:
		_mirar((ella - global_position) * Vector3(1, 0, 1), delta, 8.0)
		_blanco = Vector3(ella.x, 0.75, ella.z)
		var hasta := (_blanco - global_position) * Vector3(1, 0, 1)
		_blanco = global_position + hasta.limit_length(11.0) + Vector3.UP * 0.75
	if _una_vez("junta %d" % vez):
		_puesto = modelo.farol.centro()
	# la cola se echa para atrás y pega el chicotazo; el farol sale después, detrás de ella
	var sube := smoothstep(0.1 if vez == 0 else FAROLAZOS[0] + 0.25, pega - 0.34, _t)
	var tira := smoothstep(pega - 0.26, pega - 0.09, _t)
	var cae := pow(clampf((_t - pega + 0.15) / 0.15, 0.0, 1.0), 1.5)
	var atras := to_global(Vector3(0, 6.0, -5.0))
	var sobre := to_global(Vector3(0, 12.0, 1.5))
	modelo.cola_a = atras.lerp(sobre, tira).lerp(sobre.lerp(_blanco + Vector3.UP * 2.5, tira), tira)
	if cae <= 0.0:
		modelo.farol.llevar(_puesto.lerp(modelo.farol.nace() + global_basis * Vector3(0, lerpf(-1.6, 0.8, sube), -2.2 * sube), sube))
	else:
		if _una_vez("sale %d" % vez):
			_desde = modelo.farol.centro() - modelo.farol.nace()
		modelo.farol.chicotear(_desde, _blanco, cae)
	_avisar(pega - _t, false)
	if _t > pega - 0.17 and _una_vez("silba %d" % vez):
		Sonidos.tocar(self, "corte_cargado", 1.0, 0.85)
	if _t > pega - 0.05 and _t < pega + 0.12:
		_golpear("farolazo %d" % vez, arana, FAROLAZO_DANO, false, [modelo.farol.lugar, modelo.farol.fondo()], CombateGecko.FAROL)
	if estado == "farolazo" and _t >= pega and _una_vez("cae %d" % vez):
		_antes.clear()
		gecko.combate.estrellar(_blanco - Vector3(0, 0.7, 0))
	if estado == "farolazo" and _t > FAROLAZOS[-1] + 0.15:
		_pasar("clavada", CLAVADA)


## Se tumba y revolea el farol al ras, una vuelta para cada lado. Se salta.
func _barrer(delta: float, arana: Arana) -> void:
	var vez := 0 if _t < BARRIDAS[0] + 0.45 else 1
	var pega: float = BARRIDAS[vez]
	var para := 1.0 if vez == 0 else -1.0
	var d := (arana.global_position - global_position) * Vector3(1, 0, 1)
	if _t < pega - 0.45:  # arranca del lado de atrás, y le llega justo en su momento
		_mirar(d.rotated(Vector3.UP, -PI * 0.8 * para), delta, 9.0)
	_meta_dobla = 1.25
	var gira := TAU * 1.1 * para * smoothstep(pega - 0.32, pega + 0.36, _t)
	if _una_vez("arranca %d" % vez):
		_gira = 0.0
	rotate_y(gira - _gira)
	_gira = gira
	# la cola gira adelantada y arrastra al farol
	var tira := sin(clampf((_t - pega + 0.36) / 0.72, 0.0, 1.0) * PI) * para
	modelo.cola_a = to_global(Vector3(sin(CombateGecko.ADELANTA * tira) * RADIO, 1.2, cos(CombateGecko.ADELANTA * tira) * RADIO))
	var lugar := to_global(Vector3(-sin(CombateGecko.ATRASA * tira) * RADIO, CombateGecko.RAS, cos(CombateGecko.ATRASA * tira) * RADIO))
	var zona := Terrario.INTERIOR.grow(-0.6)
	lugar = lugar.clamp(zona.position, zona.end)
	modelo.farol.llevar(_puesto.lerp(lugar, smoothstep(0.05, 0.5, _t)))
	_avisar(pega - _t, true)
	if _t > pega - 0.3 and _una_vez("silba %d" % vez):
		Sonidos.tocar(self, "corte_cargado", 3.0, 0.65)
	if _t > pega - 0.32 and _t < pega + 0.30:
		_golpear("barrida %d" % vez, arana, BARRIDA_DANO, true, [to_global(Vector3(0, 0.6, 1.0)), modelo.farol.fondo()], CombateGecko.SOGA)
	elif _una_vez("fin %d" % vez, _t >= pega + 0.30):
		_antes.clear()
	if estado == "barrida" and _t > BARRIDAS[-1] + 0.5:
		_pasar("clavada", CLAVADA)


func _golpear(cual: String, arana: Arana, dano: float, rojo: bool, filo: Array[Vector3], gordo: float) -> void:
	if _hecho.has(cual) or arana.vida.actual <= 0.0:
		return
	var medio := arana.global_position + arana.global_basis.y * 0.95
	var antes := _antes
	_antes = filo
	if rojo and Geometry3D.get_closest_point_to_segment(medio, filo[0], filo[1]).slide(Vector3.UP).distance_to(medio.slide(Vector3.UP)) < 1.6 \
			and Respuesta.acierta(arana, Respuesta.Cual.SALTAR, global_position - arana.global_position, 0.0, 1.0):
		_hecho[cual] = true
		gecko.contestada(arana, AtaquesGecko.FUERTE)
		return
	var punto := CombateGecko.donde_toca(medio, antes, filo, CombateGecko.ARANA + gordo)
	if not punto.is_finite():
		return
	_hecho[cual] = true
	var golpe := Golpe.new(dano, 1.4, self)
	golpe.desviable = not rojo
	golpe.remata = true
	golpe.punto = punto.lerp(medio, 0.5)
	golpe.direccion = (filo[1] - (antes[1] if antes else global_position)).normalized()
	arana.vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)


## La araña le desvió el farol: queda boba, a mano.
func al_ser_desviado(_golpe: Golpe) -> void:
	gecko.gastar(AtaquesGecko.FUERTE)
	_pasar.call_deferred("clavada", BOBA)


func _avisar(falta: float, rojo: bool) -> void:
	if falta <= 0.0 or falta > CombateGecko.CRECE:
		return
	modelo.farol.llama = 1.0 - falta / CombateGecko.CRECE
	var antes := CombateGecko.AVISA_ROJO if rojo else CombateGecko.AVISA
	if falta < antes:
		if rojo and _una_vez("rojo %d" % int(_t > BARRIDAS[0])):
			Sonidos.tocar(self, "chispazo", 10.0, 0.5)
		_brillo.mostrar(modelo.farol.centro(), CombateGecko.ROJO if rojo else CombateGecko.CREMA, 1.0 - falta / antes)


# ---- que le peguen

## Cada corte cuenta uno, por más fuerte que sea.
func _aguantar(golpe: Golpe) -> int:
	if estado in ["nace", "muerta"]:
		return Golpe.Resultado.IGNORADO
	_golpes += 1
	vida.actual = 0.01 if _golpes >= AGUANTA else golpe.dano + 1.0
	return Golpe.Resultado.RECIBIDO


func _al_golpear(golpe: Golpe) -> void:
	if vida.actual <= 0.0 or not golpe.autor is Node3D:
		return
	Sonidos.tocar(self, "escorpion_chillido", -9.0, 2.0)
	var d := (global_position - (golpe.autor as Node3D).global_position) * Vector3(1, 0, 1)
	var hasta := global_position + (d.normalized() if d.length() > 0.05 else -global_basis.z) * 2.5
	create_tween().tween_method(_ir, global_position, hasta, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_dobla = -0.8


## Se apaga el farol, y con él la arena. Queda tirada, retorciéndose cada vez menos.
func morir() -> void:
	if not viva():
		return
	_pasar("muerta", INF)
	_zona.set_deferred("collision_layer", 0)
	_zona.remove_from_group("objetivos")
	modelo.farol.prendido = false
	Sonidos.tocar(self, "escorpion_chillido", -4.0, 1.9)
	Sonidos.tocar(self, "sapo_seco", 2.0, 0.9)
	_latigo = 2.4
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_floja", 1.0, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_pivote, "position:y", 0.4 - _base_y(), 0.35)
	tw.tween_property(self, "_latigo", 0.0, 4.5).set_ease(Tween.EASE_OUT)


func _una_vez(que: String, si := true) -> bool:
	if not si or _hecho.has(que):
		return false
	_hecho[que] = true
	return true


func _pasar(cual: String, dura: float) -> void:
	if estado == "muerta":
		return
	estado = cual
	_t = 0.0
	_dura = dura
