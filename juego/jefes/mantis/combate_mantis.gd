class_name CombateMantis
extends Node3D
## Lo que pasa mientras la mantis ataca: lleva la animación, avanza hacia la araña, barre con las hojas, avisa con el
## brillo (crema se desvía, rojo no) y suelta las medialunas y las hoces del piso. Qué ataque toca lo decide mantis.gd;
## los tiempos y los daños están en ataques_mantis.gd.

const Destello := preload("res://jefes/escorpion/destello.gd")
const CREMA := Color(1.0, 0.95, 0.72)
const ROJO := Color(1.0, 0.23, 0.18)
const VIOLETA := Color("c79bff")
## Cuánto antes del golpe brilla la hoja, en segundos de verdad; la roja avisa más.
const AVISA := 0.35
const AVISA_ROJA := 0.62
## La hoja corta desde un poco antes hasta un poco después del momento del golpe.
const CORTA := Vector2(0.06, 0.09)
## Hasta qué distancia de su centro alcanza la tijera, para saber si el salto la pasó de verdad (fase 1).
const TIJERA_LLEGA := 3.5
## Lo mismo para el gancho, que se esquiva con un dash al costado.
const GANCHO_LLEGA := 7.0
## Dónde se le tocan las hoces al cruzarlas, y cuánto le brillan cuando ya le dieron los tres cortes.
const CRUZA_HOJAS := Vector3(0, 2.6, 1.4)
const HARTA := 0.45
## Hasta dónde se acerca, y cuánto puede estirar cada avance si la araña quedó lejos.
const CERCA := 2.0
const CERCA_FASE2 := 5.2
const ESTIRA := 2.8
## Sus hojas pasan a la altura de la cabeza de la araña: cortan también un poco más abajo.
const GRUESO := 0.7
## Con la punta a menos de esto del piso, un golpe fuerte lo raja.
const ROZA := 0.9
## Cuánto gira por segundo para seguirla. Desde FIJA antes de pegar ya no corrige: ahí se la esquiva.
const GIRO := 7.0
const FIJA := 0.13
## El desenvaine pasa de largo: cuánto más allá de ella, y entre qué distancias.
const PASA := 5.0
const CRUZA := Vector2(7.0, 20.0)
## El golpe de adentro de un combo la aturde menos, así llega a desviar el que sigue.
const ATURDE := 0.25
## Desde este rato antes de un golpe (en tiempo del ataque) ya no lo suelta para parar un corte.
const NO_PARA := 0.35
## Cuánto se queda en la pose que anuncia una cadena, en tiempo del ataque: al arrancar, y al pasar de una a otra.
const POSA := 0.75
const POSA_CAMBIO := 0.55
## En la fase 1 las hojas son finas y oscuras: mientras anuncia se le encienden enteras, así la pose se lee de lejos. En las
## que no tienen pose aparte, los primeros ENCIENDE del ataque.
const ENCIENDE := 0.75
const APAGA := 0.2
const ENCENDIDA := Color(0.93, 1.0, 0.90)
const ENCENDIDA_ANCHO := 0.17
## Las fintas (ataques_mantis.gd): cuánto se frena, en segundos de verdad, cuánto antes del golpe (en tiempo del ataque), a
## qué parte de su rapidez queda mientras, y cuánto dura el brillo del amague. Se frena siempre lo mismo, así se aprende.
const AMAGA := 0.5
const AMAGA_ANTES := 0.55
const AMAGA_LENTO := 0.06
const AMAGA_BRILLA := 0.16
## El gancho: con qué fuerza la sube, y cuánto tarda en poder moverse en el aire para salvarse del segundo golpe.
const SUBE := 11.0
const SUBE_ATURDE := 0.25
## El empujón: con qué fuerza la tira, para atrás y para arriba.
const EMPUJA := Vector2(15.0, 4.0)
## No depende de por dónde pasen las hojas: alcanza a la que esté así de cerca, de frente (en grados, para cada lado) y no
## más arriba que esto.
const EMPUJA_CERCA := 4.2
const EMPUJA_FRENTE := 75.0
const EMPUJA_ALTO := 2.6
## A qué altura del cuerpo nace lo que cortan las hoces de la fase 2 (Filo.cuerpo).
const CUERPO := 0.8

signal pego(golpe: Golpe)

var mantis: Mantis
var nombre := ""
var t := 0.0
## Cuántos golpes de este ataque le desviaron, y si fue el último.
var desviados := 0
var remate_desviado := false
var _datos := {}
var _dura := 0.0
var _hecho := {}
var _filos := {}
var _brillos := {}
var _luces := {}            # las hojas encendidas
var _enciende := 0.0
var _harta := 0.0
var _brasas := CPUParticles3D.new()
var _carril := MeshInstance3D.new()
var _largo := {}            # cuánto avanza cada tramo, medido cuando arranca
## De 0 a 1, qué tan seguido amaga y cambia el final, por fase.
var fintas := [0.3, 0.4]
var finales := [0.2, 0.3]
var _posa := 0.0            # cuánto le queda en la pose que anuncia
## Cuántas veces hizo cada ataque en esta pelea. Las primeras LIMPIAS va limpio y entero: ni amaga ni cambia el final.
const LIMPIAS := 2
var mostrados := {}
var _finta := INF           # en qué momento de este ataque amaga
var _aguanta := 0.0         # cuánto le queda quieta en el amague
var _final := []            # en qué momento deja la cadena, y con cuál sigue
var _golpe: Golpe
var _cual := -1
var _avisos := []           # lo que brilla antes de salir: [cuándo, con qué hoja, si es rojo, si va al ras]
## El último cruce: cuánto le falta quieta. La cuenta no corre si la araña está arriba de algo (mantis.gd).
var espera := 0.0


func _init(de: Mantis) -> void:
	mantis = de


func _ready() -> void:
	for lado: String in ["L", "R"]:
		_filos[lado] = Filo.new()
		_filos[lado].grueso = GRUESO
		add_child(_filos[lado])
		_filos[lado].impacto.connect(_al_tocar)
		_brillos[lado] = Destello.new()
		add_child(_brillos[lado])
		_luces[lado] = _hoja_de_luz()
		add_child(_luces[lado])
	_armar_senales()


func empezar(cual: String) -> void:
	espera = 0.0
	desviados = 0
	remate_desviado = false
	_cargar(cual, -1.0)
	_anunciar(POSA)
	var ya_lo_vio: bool = mostrados.get(cual, 0) >= LIMPIAS
	mostrados[cual] = mostrados.get(cual, 0) + 1
	_final = []
	if ya_lo_vio and AtaquesMantis.FINALES.has(cual) and mantis.azar.randf() < finales[mantis.fase - 1]:
		_final = AtaquesMantis.FINALES[cual][mantis.azar.randi() % AtaquesMantis.FINALES[cual].size()]
	if _datos.has("empuja"):
		_final = _datos.sigue[mantis.azar.randi() % _datos.sigue.size()]
	_finta = INF
	if ya_lo_vio and AtaquesMantis.FINTAS.has(cual) and mantis.azar.randf() < fintas[mantis.fase - 1]:
		var puede: Array = AtaquesMantis.FINTAS[cual].filter(func(g: float) -> bool: return not _final or g < _final[0])
		if puede:
			var golpe: float = puede[mantis.azar.randi() % puede.size()]
			_finta = golpe - AMAGA_ANTES
			for a: Array in _avisos:
				if a[0] < golpe:
					_finta = maxf(_finta, a[0] + CORTA.y + 0.02)


## Se clava en la pose de esa cadena. Al arrancar saltea lo que tardaba en prepararse, así no se hace mucho más lenta.
func _anunciar(cuanto: float) -> void:
	var a: Dictionary = AtaquesMantis.ANUNCIOS.get(nombre, {})
	if a:
		_enciende = APAGA + (cuanto if a.has("posa") else ENCIENDE)
		Sonidos.tocar(mantis, a.suena[0], a.suena[1], a.suena[2])
	if a.has("posa"):
		_posa = cuanto
		t = maxf(t, a.posa)
		mantis.modelo.atacar("pose_" + nombre, 0.08)


## Pone un ataque, desde el principio o ya empezado: los golpes que quedaron atrás no salen.
func _cargar(cual: String, desde: float) -> void:
	_terminar_golpe()
	_aguanta = 0.0
	_posa = 0.0
	_harta = 0.0
	nombre = cual
	_datos = AtaquesMantis.datos(cual)
	var anima: String = _datos.get("anima", cual)
	_dura = _datos.get("dura", mantis.modelo.dura(anima))
	_avisos = []
	for g: Array in _datos.get("golpes", []):
		_avisos.append([g[0], g[1], _roja(g)])
	for s: Array in _datos.get("suelta", []):
		if s.size() > 3:
			_avisos.append([s[0], s[3], s[1] == "baja", s[1] == "baja"])
	_avisos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	t = desde if desde >= 0.0 else _datos.get("desde", 0.0)
	_hecho.clear()
	_largo.clear()
	_cual = -1
	for i in _datos.golpes.size():
		if _datos.golpes[i][0] - CORTA.x < t:
			_hecho["golpe %d" % i] = true
	for s: Array in _datos.get("suelta", []):
		if s[0] < t:
			_hecho[s[1] + str(s[0])] = true
	mantis.modelo.atacar(anima, 0.08 if desde < 0.0 else 0.15, t)


## Amagando va casi quieta: por cuánto se multiplica su rapidez.
func freno() -> float:
	return AMAGA_LENTO if _aguanta > 0.0 else 1.0


## Está por pegar o pegando: ahí no para un corte.
func pegando() -> bool:
	return _cual >= 0 or _posa <= 0.0 and _datos.get("golpes", []).any(func(g: Array) -> bool: return g[0] > t and g[0] - t < NO_PARA)


## Un paso del ataque. Devuelve si todavía sigue.
func pasar(delta: float, arana: Arana) -> bool:
	_enciende -= delta
	if _posa > 0.0:
		_posa -= delta
		_girar(delta, arana)
		_mover_hojas()
		mantis._andar(Vector3.ZERO, delta)
		if _posa <= 0.0:
			mantis.modelo.atacar(_datos.get("anima", nombre), 0.12, t)
		return true
	if espera > 0.0 and t >= _datos.get("quieta", INF):
		mantis.modelo.ajustar(t)
		_girar(delta, arana)
		_mover_hojas()
		mantis._andar(Vector3.ZERO, delta)
		if arana.global_position.y - mantis.global_position.y < Mantis.ALTURA:
			espera -= delta / Mantis.RAPIDEZ
		return true
	if _aguanta > 0.0:
		var de_verdad := delta / (Mantis.RAPIDEZ * AMAGA_LENTO)
		_aguanta -= de_verdad
		_girar(de_verdad, arana)  # la sigue: esquivar el amague no alcanza
		if _aguanta <= 0.0:
			mantis.modelo.ajustar(t)
	elif t >= _finta:
		_finta = INF
		_aguanta = AMAGA
		Sonidos.tocar(mantis, "dash", -2.0, 1.3)
	if _final and t >= _final[0]:
		var sigue := _final
		_final = []
		_cargar(sigue[1], sigue[2])
		_anunciar(POSA_CAMBIO)
		if _posa > 0.0:
			return true
	var antes := t
	t += delta
	_girar(delta, arana)
	_avanzar(antes, delta, arana)
	for i in _datos.golpes.size():
		var g: Array = _datos.golpes[i]
		if _toca("golpe %d" % i, g[0] - _datos.get("abre", CORTA.x)):
			_empezar_golpe(i, g)
		if _cual == i and t >= g[0] and _datos.has("empuja"):
			_empujar(arana)
		if _cual == i and nombre == "gancho" and _roja(g):
			var hacia := mantis.global_position - arana.global_position
			if Respuesta.acierta(arana, Respuesta.Cual.COSTADO, hacia, Vector2(hacia.x, hacia.z).length(), GANCHO_LLEGA):
				mantis.contestada(arana)
				_terminar_golpe()
		if _cual == i and nombre == "tijera" and _roja(g):  # se le salta por arriba
			var d := mantis.global_position - arana.global_position
			if Respuesta.acierta(arana, Respuesta.Cual.SALTAR, d, Vector2(d.x, d.z).length(), TIJERA_LLEGA):
				Respuesta.premiar(arana, mantis)
				return false
		if _cual == i and t > g[0] + CORTA.y:
			_terminar_golpe()
	for s: Array in _datos.get("suelta", []):
		if _toca(s[1] + str(s[0]), s[0]):
			_soltar(s, arana)
	if not _datos.is_empty():  # un desvío lo puede haber cortado recién
		_mover_hojas()
		_romper_piso()
	return not _datos.is_empty() and t < _dura


## Lo corta por la mitad y vuelve a la guardia.
func cortar() -> void:
	_terminar_golpe()
	nombre = ""
	_datos = {}
	for lado: String in _brillos:
		_brillos[lado].hide()
		_luces[lado].hide()
	_senalar(false, 0.0)
	mantis.modelo.atacar("reposo", 0.2)


## Aunque no ataque: las estelas se borran solas.
func quieta() -> void:
	for lado: String in _filos:
		_filos[lado].terminar()
		var h := mantis.modelo.hoja(lado, true)
		_filos[lado].mover(h[0], h[1])
		_brillos[lado].hide()
		_luces[lado].hide()
	if _harta > 0.0:
		_harta -= mantis.get_physics_process_delta_time()
		for lado: String in _filos:
			_brillos[lado].mostrar(mantis.modelo.hoja(lado, true)[1], CREMA, _harta / HARTA)
	_senalar(false, 0.0)


## Un golpe fuerte que termina con las hojas abajo raja el piso.
func _romper_piso() -> void:
	var golpes: Array = _datos.get("golpes", [])  # vacío si un desvío lo cortó en este mismo paso
	for i in golpes.size():
		var g: Array = golpes[i]
		if t > g[0] + CORTA.y or not AtaquesMantis.fuerte(g) or t < g[0]:
			continue
		for lado: String in _filos:
			var punta: Vector3 = _filos[lado]._punta
			if lado in g[1] and punta.y - mantis.global_position.y < ROZA and _toca("piso %d" % i, g[0]):
				PisoRoto.golpear(mantis.get_parent(), punta, 2.6)


func _toca(que: String, cuando: float) -> bool:
	if t < cuando or _hecho.has(que):
		return false
	_hecho[que] = true
	return true


func _levanta(g: Array) -> bool:
	return is_equal_approx(_datos.get("levanta", -1.0), g[0])


func _roja(g: Array) -> bool:
	return is_equal_approx(_datos.get("roja", -1.0), g[0])


func _girar(delta: float, arana: Arana) -> void:
	var apunta := 0.0
	for g: Array in _datos.golpes:
		if t > g[0] - FIJA and t < g[0] + CORTA.y:
			return
		if t < g[0]:
			apunta = g[3] if g.size() > 3 else 0.0
			break
	if _datos.has("cruza") and t > _datos.avances[0][0] - FIJA:  # ya se tiró, y termina de espaldas
		return
	if not _datos.golpes.is_empty() and t > _datos.golpes[-1][0]:  # terminó: queda descubierta hacia donde pegó
		return
	var d := mantis.to_local(arana.global_position)
	var falta := angle_difference(apunta, atan2(d.x, d.z))
	mantis.rotate_y(clampf(falta, -GIRO * delta, GIRO * delta))


func _avanzar(antes: float, delta: float, arana: Arana) -> void:
	var paso := 0.0
	var cerca := CERCA_FASE2 if mantis.fase == 2 else CERCA
	var d := (arana.global_position - mantis.global_position) * Vector3(1, 0, 1)
	for a: Array in _datos.avances:
		if t < a[0] or antes > a[1]:
			continue
		if not _largo.has(a):
			if _datos.has("cruza"):
				_largo[a] = clampf(d.length() + PASA, CRUZA.x, CRUZA.y)
				Sonidos.tocar(mantis, "dash", 3.0, 0.7)
			else:
				_largo[a] = a[2] if a[2] < 0.0 else clampf(d.length() - cerca, 0.0, a[2] * ESTIRA)
		paso += _largo[a] * (smoothstep(a[0], a[1], t) - smoothstep(a[0], a[1], antes))
	if paso > 0.0 and not _datos.has("cruza"):  # por si ella se le vino encima
		paso = minf(paso, maxf(d.length() - cerca, 0.0))
	mantis.collision_layer = 0 if _datos.has("cruza") and t > _datos.avances[0][0] and d.length() < 6.0 and t < _datos.avances[0][1] + 0.1 else Mantis.CAPA
	mantis._andar(mantis.global_basis.z * paso / delta, delta)


func _empezar_golpe(i: int, g: Array) -> void:
	_terminar_golpe()
	_cual = i
	_golpe = Golpe.new(AtaquesMantis.cuanto_saca(g[2], mantis.fase), clampf(g[2] / 12.0, 0.7, 2.0), mantis)
	_golpe.desviable = not _roja(g)
	_golpe.remata = i == _datos.golpes.size() - 1 or _levanta(g)
	for lado: String in _filos:
		if lado in g[1]:
			_filos[lado].tono = VIOLETA if mantis.fase == 2 else Color(1.0, 0.97, 0.88)
			_filos[lado].empezar(_golpe)
	var pesado: bool = AtaquesMantis.fuerte(g)
	Sonidos.tocar(mantis, "corte_cargado" if pesado else "corte_fuerte", 0.0, (0.8 if pesado else 0.95) * (0.85 if mantis.fase == 2 else 1.0))


func _terminar_golpe() -> void:
	_cual = -1
	for lado: String in _filos:
		_filos[lado].terminar()


func _mover_hojas() -> void:
	var zonas := mantis.zonas
	if _cual >= 0:  # las suyas taparían a la araña
		for z in zonas:
			z.collision_layer = 0
	var raspa := false
	var carril := 0.0
	var tuerce := 0.0
	for lado: String in _filos:
		var h := mantis.modelo.hoja(lado, true)
		if mantis.fase == 2:
			_filos[lado].cuerpo = mantis.global_position + Vector3.UP * CUERPO
		_filos[lado].mover(h[0], h[1])
		_encender(lado)
		if _datos.is_empty():
			break
		var brilla := 0.0
		var color := CREMA
		for a: Array in _avisos:
			var antes := (AVISA_ROJA if a[2] else AVISA) * Mantis.RAPIDEZ
			var falta: float = a[0] - t + maxf(_posa, 0.0) + maxf(espera, 0.0) * Mantis.RAPIDEZ
			if lado in a[1] and falta > 0.05 and falta < antes:
				brilla = 1.0 - falta / antes
				color = ROJO if a[2] else CREMA
				if a[2] and _toca("aviso rojo", 0.0):
					Sonidos.tocar(mantis, "chispazo", 10.0, 0.5)
				if a.size() > 3 and a[3]:
					raspa = true
				elif a[2] and nombre == "gancho":
					carril = brilla
					for g: Array in _datos.golpes:
						if g[0] == a[0] and g.size() > 3:
							tuerce = g[3]
		if _aguanta > 0.0:  # el amague: brilla y se apaga
			brilla = 0.0
			for a: Array in _avisos:
				if a[0] > t:
					if lado in a[1]:
						color = ROJO if a[2] else CREMA
						brilla = 0.75 * maxf(1.0 - (AMAGA - _aguanta) / AMAGA_BRILLA, 0.0)
					break
		_brillos[lado].mostrar(h[1], color, brilla)
	_senalar(raspa, carril, tuerce)
	for z in zonas:
		z.collision_layer = Mantis.CAPA_ZONAS


## Lo rojo dice en el piso cómo se contesta. La medialuna baja: una hilera de brasas al ras, del ancho que va a barrer.
## El gancho: una franja angosta hacia adelante, por donde va a pasar.
func _senalar(raspa: bool, carril: float, tuerce := 0.0) -> void:
	_brasas.emitting = raspa
	if raspa and _toca("raspa", 0.0):
		Sonidos.tocar(mantis, "guardia", 6.0, 0.45)
	_carril.visible = carril > 0.0
	var largo := maxf(carril, 0.01) * GANCHO_LLEGA
	var hacia := Basis(Vector3.UP, tuerce)
	_carril.transform = Transform3D(hacia * Basis.from_scale(Vector3(1.0, 1.0, largo)), hacia * Vector3(0, 0.04, 0.8 + largo / 2.0))


func _armar_senales() -> void:
	var brasa := SphereMesh.new()
	brasa.radius = 0.5
	brasa.height = 1.6
	brasa.radial_segments = 6
	brasa.rings = 3
	var fuego := StandardMaterial3D.new()
	fuego.albedo_color = Color(0.9, 0.2, 0.1)
	fuego.emission_enabled = true
	fuego.emission = ROJO
	fuego.emission_energy_multiplier = 1.4
	brasa.material = fuego
	_brasas.mesh = brasa
	_brasas.amount = 110
	_brasas.lifetime = 0.4
	_brasas.local_coords = false
	_brasas.emitting = false
	_brasas.direction = Vector3.UP
	_brasas.spread = 75.0
	_brasas.initial_velocity_min = 1.5
	_brasas.initial_velocity_max = 4.0
	_brasas.gravity = Vector3(0, -14, 0)
	_brasas.scale_amount_min = 0.09
	_brasas.scale_amount_max = 0.24
	_brasas.particle_flag_align_y = true
	_brasas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_brasas.emission_box_extents = Vector3(EfectoHoz.LUNA.x, 0.03, 0.12)
	_brasas.position = Vector3(0, 0.1, 2.2)
	_brasas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_brasas)
	var franja := BoxMesh.new()
	franja.size = Vector3(1.5, 0.01, 1.0)
	var rojo := StandardMaterial3D.new()
	rojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rojo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rojo.albedo_color = Color(EfectoHoz.ROJO, 0.55)
	_carril.mesh = franja
	_carril.material_override = rojo
	_carril.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carril.hide()
	add_child(_carril)


## Cruza las hoces delante de la cara: chispazo donde se tocan.
func chocar_hojas() -> void:
	var golpe := Golpe.new(0.0, 1.0, mantis)
	golpe.resultado = Golpe.Resultado.GUARDIA
	golpe.punto = mantis.to_global(CRUZA_HOJAS)
	Impacto.mostrar(mantis.get_parent(), golpe)


## Las hojas se le encienden un momento.
func encender_hojas() -> void:
	_harta = HARTA
	Sonidos.tocar(mantis, "guardia", 2.0, 1.7)


func _hoja_de_luz() -> MeshInstance3D:
	var forma := CylinderMesh.new()  # termina en punta
	forma.top_radius = 0.0
	forma.bottom_radius = 0.5
	forma.height = 1.0
	forma.radial_segments = 6
	forma.rings = 1
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = ENCENDIDA
	var m := MeshInstance3D.new()
	m.mesh = forma
	m.material_override = luz
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	m.hide()
	return m


func _encender(lado: String) -> void:
	var luz: MeshInstance3D = _luces[lado]
	luz.visible = _enciende > 0.0 and mantis.fase == 1
	if not luz.visible:
		return
	var h := mantis.modelo.hoja(lado)
	var largo := h[0].distance_to(h[1])
	var ancho := ENCENDIDA_ANCHO * smoothstep(0.0, APAGA, _enciende)
	luz.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (h[1] - h[0]).normalized())) * Basis.from_scale(Vector3(ancho, largo, ancho)), (h[0] + h[1]) * 0.5)


## El primer toque resuelve el golpe, aunque venga con las dos hojas.
func _al_tocar(zona: ZonaGolpeable, golpe: Golpe) -> void:
	_resolver(zona.vida.get_parent() as Arana, golpe)


func _empujar(arana: Arana) -> void:
	var d := mantis.to_local(arana.global_position)
	if Vector2(d.x, d.z).length() > EMPUJA_CERCA or d.y > EMPUJA_ALTO or absf(atan2(d.x, d.z)) > deg_to_rad(EMPUJA_FRENTE):
		return
	var golpe := _golpe
	golpe.punto = arana.global_position + Vector3.UP * CUERPO
	golpe.direccion = mantis.global_basis.z
	arana.vida.recibir(golpe)
	_resolver(arana, golpe)


func _resolver(arana: Arana, golpe: Golpe) -> void:
	var levanta := _cual >= 0 and _levanta(_datos.golpes[_cual])
	var empuja := _datos.has("empuja")
	_terminar_golpe()
	Impacto.mostrar(mantis.get_parent(), golpe)
	if golpe.resultado == Golpe.Resultado.IGNORADO:
		return
	pego.emit(golpe)
	if arana and golpe.resultado == Golpe.Resultado.RECIBIDO and not golpe.remata:
		arana._aturdida = minf(arana._aturdida, ATURDE)
	if levanta and arana and golpe.resultado == Golpe.Resultado.RECIBIDO and arana.vida.actual > 0.0:
		arana.agarrar()
		arana.lanzar(mantis.global_basis.z * 1.5 + Vector3.UP * SUBE, mantis, false)
		arana._aturdida = SUBE_ATURDE
	elif empuja and arana and golpe.resultado == Golpe.Resultado.RECIBIDO and arana.vida.actual > 0.0:
		var hacia := (arana.global_position - mantis.global_position) * Vector3(1, 0, 1)
		hacia = hacia.normalized() if hacia.length() > 0.05 else mantis.global_basis.z
		arana.agarrar()
		arana.lanzar(hacia * EMPUJA.x + Vector3.UP * EMPUJA.y, mantis, false)
		arana._aturdida = ATURDE


## Lo llama la vida de la araña, antes de _al_tocar. Devuelve cuánta postura le gasta.
func anotar_desvio() -> float:
	if _cual < 0:
		return 0.0
	desviados += 1
	var g: Array = _datos.golpes[_cual]
	remate_desviado = _cual == _datos.golpes.size() - 1
	return AtaquesMantis.POSTURA_FUERTE if AtaquesMantis.fuerte(g) else AtaquesMantis.POSTURA_CHICO


func _soltar(que: Array, arana: Arana) -> void:
	var golpe := Golpe.new(AtaquesMantis.cuanto_saca(que[2], mantis.fase), 1.2, mantis)
	golpe.de_lejos = true
	if que[1] == "piso":
		golpe.desviable = false
		var piso := Vector3(arana.global_position.x, mantis.global_position.y, arana.global_position.z)
		EfectoHoz.del_piso(mantis.get_parent(), piso).lleva(golpe, arana)
	else:
		var baja: bool = que[1] == "baja"
		golpe.desviable = not baja
		var lejos := ((arana.global_position - mantis.global_position) * Vector3(1, 0, 1)).length()
		var desde := mantis.global_position + mantis.global_basis.z * clampf(lejos - 1.6, 0.3, 2.0)  # pegada, le nace adelante igual
		var hacia := arana.global_position
		hacia.y = mantis.global_position.y
		if (hacia - desde).dot(mantis.global_basis.z) < 0.5:
			hacia = desde + mantis.global_basis.z
		EfectoHoz.medialuna(mantis.get_parent(), desde, hacia, baja).lleva(golpe, arana)
		Sonidos.tocar(mantis, "rafaga", 10.0, 0.8 if baja else 1.3)
