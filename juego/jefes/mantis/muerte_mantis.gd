class_name MuerteMantis
extends Node3D
## Cómo muere la mantis: con honor. Se vence un momento y se repone, los ojos dejan de estar rojos, va caminando hasta la
## araña y le hace la reverencia más honda. Una de las hoces se le apaga; la otra se la apoya en el hombro a la araña y se
## deshace en luz, que se le mete a ella. Después se arrodilla y ahí se queda: no se cae.
## Si no tiene las hoces (murió en la primera fase) va directo de la reverencia a arrodillarse.

## Primero se vence y se repone. Después camina: a qué distancia de ella para, qué tan rápido (más si está lejos) y hasta cuándo.
const SE_REPONE := 1.5
const FRENTE_A := 4.2
const CAMINA := Vector2(2.6, 11.0)
const CAMINA_MAX := 5.0
const GIRA := 4.0
## Desde que llega: la reverencia, la hoz que se apaga, la que se apoya, la que se deshace, y cuando se arrodilla.
const REVERENCIA := 0.25
const REVERENCIA_DURA := 2.9
const APAGA := Vector2(2.9, 3.8)
const APOYA := Vector2(3.5, 4.6)
const DESHACE := Vector2(5.0, 6.5)
const ARRODILLA := Vector2(6.3, 8.0)
const LISTA := 8.7
## Sin hoces, se arrodilla acá.
const SIN_HOCES := 3.0

const LEJOS := 11.5
const ALTO := 1.4
## El hombro de la araña, respecto de ella y mirándola de frente.
const HOMBRO := Vector3(0.55, 1.35, 0.0)
const CHISPA := Color("c79bff")

var jefe: Mantis
var arana: Arana
var lista := false
var t := 0.0
var _llego := -1.0            # cuándo terminó de caminar
var _reloj := 0.0             # desde que llegó
var _hecho := {}
var _con_hoces := false
var _luz := OmniLight3D.new()
var _corriente: Array[MeshInstance3D] = []   # las astillas de luz que van de la hoz a la araña
var _estrellas: EstrellasTecho


func empezar(de: Mantis) -> void:
	jefe = de
	top_level = true
	arana = get_tree().get_first_node_in_group("aranas") as Arana
	var m := jefe.modelo
	_con_hoces = m.con_hoces()
	m.agazapada = 0.0
	m.inclinada = 0.0
	m.hoces_abiertas = 0.0
	m.temblor = 0.0
	m.atacar("reposo", 0.5)
	_luz.light_color = ModeloMantis.VIOLETA
	_luz.omni_range = 7.0
	_luz.light_energy = 0.0
	add_child(_luz)
	_estrellas = EstrellasTecho.new()
	add_child(_estrellas)
	var arena := get_tree().get_first_node_in_group("terrario") as Node3D
	_estrellas.global_transform = arena.global_transform if arena else Transform3D.IDENTITY
	Sonidos.tocar(jefe, "golpe_caparazon", 2.0, 0.7)


func mira() -> Vector3:
	var suyo := jefe.global_position + Vector3.UP * 2.3
	var medio := (jefe.global_position + arana.global_position) * 0.5 + Vector3.UP * 2.0
	return suyo.lerp(medio, 1.0 - smoothstep(FRENTE_A, FRENTE_A + 5.0, jefe.global_position.distance_to(arana.global_position)))


## De costado, para que se vean las dos.
func frente() -> Vector3:
	var d := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
	if d.length() < 0.1:
		return jefe.global_basis.x
	return d.normalized().cross(Vector3.UP)


func desde_afuera() -> void:
	_estrellas.prender()


## Un paso. La llama la mantis, en vez de pelear.
func pasar(delta: float) -> void:
	t += delta
	var m := jefe.modelo
	jefe.velocity = Vector3.ZERO
	if t < SE_REPONE:
		m.vencido = 0.9 * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.7, SE_REPONE, t))
		m.temblor = 1.0 - smoothstep(0.1, 1.0, t)
		if jefe.fase == 2:
			m.enrojecer(1.0 - smoothstep(0.5, SE_REPONE, t))
	elif _llego < 0.0:
		m.vencido = 0.0
		m.temblor = 0.0
		m.mirar_a = arana.global_position
		_caminar(delta)
	else:
		_reloj = t - _llego
		_despedirse(delta)
	m.velocidad = jefe.velocity
	lista = _llego >= 0.0 and _reloj > LISTA - (0.0 if _con_hoces else ARRODILLA.x - SIN_HOCES)


func _caminar(delta: float) -> void:
	var d := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
	var lejos := d.length()
	_girar(delta, d)
	var falta := lejos - FRENTE_A
	var de_frente := absf(angle_difference(jefe.rotation.y, atan2(d.x, d.z))) < 0.5
	if absf(falta) < 0.15 and de_frente or t > SE_REPONE + CAMINA_MAX:
		_llego = t
		return
	# si la tiene encima, retrocede un paso para saludarla
	var hacia := d.normalized() if lejos > 0.1 else -jefe.global_basis.z
	var rapidez := clampf(absf(falta) / 1.1, CAMINA.x, CAMINA.y) * smoothstep(0.0, 0.4, t - SE_REPONE)
	if de_frente or falta < 0.0:
		jefe._andar(hacia * signf(falta) * minf(rapidez, absf(falta) / delta), delta)


func _girar(delta: float, d: Vector3) -> void:
	if d.length() > 0.2:
		jefe.rotate_y(clampf(angle_difference(jefe.rotation.y, atan2(d.x, d.z)), -GIRA * delta, GIRA * delta))


func _despedirse(_delta: float) -> void:
	var m := jefe.modelo
	if _reloj > REVERENCIA and _una("reverencia"):
		m.mirar_a = Vector3.INF
		m.reverencia(1.25, REVERENCIA_DURA)
		Sonidos.tocar(jefe, "bambu", 4.0, 0.8)
	var arrodilla := ARRODILLA
	if _con_hoces:
		_entregar(m)
	else:
		arrodilla -= Vector2.ONE * (ARRODILLA.x - SIN_HOCES)
	var s := smoothstep(arrodilla.x, arrodilla.y, _reloj)
	if s > 0.0:
		m.mirar_a = Vector3.INF
		m.rendirse(s)
		if _una("rodilla"):
			Sonidos.tocar(jefe, "madera_cruje", 2.0, 0.8)


## Una hoz se apaga sola; la otra va hasta el hombro de la araña y se deshace.
func _entregar(m: ModeloMantis) -> void:
	var hombro := arana.global_position + Basis(Vector3.UP, jefe.rotation.y + PI) * HOMBRO
	m.hoz_mide["R"] = 1.0 - smoothstep(APAGA.x, APAGA.y, _reloj)
	if _reloj > APAGA.x and _una("apaga"):
		Sonidos.tocar(jefe, "chispazo", 6.0, 0.6)
	m.apoya_en = hombro
	m.apoya_hoz = smoothstep(APOYA.x, APOYA.y, _reloj) * (1.0 - smoothstep(DESHACE.y, DESHACE.y + 0.3, _reloj))
	if _reloj > APOYA.y - 0.1 and _una("apoya"):
		Sonidos.tocar(jefe, "chispazo", 8.0, 0.8)
	var deshace := smoothstep(DESHACE.x, DESHACE.y, _reloj)
	m.hoz_mide["L"] = 1.0 - deshace
	if deshace > 0.0 and _una("deshace"):
		Sonidos.tocar(jefe, "cargada", 1.0, 0.75)
		_armar_corriente()
	_luz.global_position = hombro + Vector3.UP * 0.3
	_luz.light_energy = 3.2 * sin(PI * clampf((_reloj - DESHACE.x + 0.4) / (DESHACE.y - DESHACE.x + 1.2), 0.0, 1.0))
	_luz.visible = _luz.light_energy > 0.01
	_mover_corriente(m, arana.global_position + Vector3.UP * 0.9)
	if _reloj > DESHACE.y + 0.2:
		m.apagar_hoces()


func _armar_corriente() -> void:
	var astilla := BoxMesh.new()
	astilla.size = Vector3(0.05, 0.05, 0.36)
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = CHISPA
	astilla.material = luz
	var azar := RandomNumberGenerator.new()
	azar.seed = 3
	for i in 54:
		var m := MeshInstance3D.new()
		m.mesh = astilla
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.set_meta("sale", DESHACE.x + azar.randf() * (DESHACE.y - DESHACE.x))
		m.set_meta("de", azar.randf())                # de qué parte de la hoz
		m.set_meta("curva", Vector3(azar.randf_range(-1.4, 1.4), azar.randf_range(0.5, 2.4), azar.randf_range(-1.4, 1.4)))
		m.hide()
		add_child(m)
		_corriente.append(m)


## Cada astilla se desprende de la hoz, hace una curva y se mete en la araña.
func _mover_corriente(modelo: ModeloMantis, meta: Vector3) -> void:
	for m in _corriente:
		var s: float = (_reloj - m.get_meta("sale")) / 0.75
		if s < 0.0 or s > 1.0:
			m.hide()
			continue
		if not m.visible:
			m.show()
			var filo := modelo.hoja("L", true)
			m.set_meta("nace", filo[0].lerp(filo[1], m.get_meta("de")))
		var nace: Vector3 = m.get_meta("nace")
		var curva: Vector3 = nace.lerp(meta, 0.45) + m.get_meta("curva")
		var a := nace.lerp(curva, s).lerp(curva.lerp(meta, s), s)
		var b := nace.lerp(curva, s + 0.05).lerp(curva.lerp(meta, s + 0.05), s + 0.05)
		if a.distance_to(b) > 0.001:
			m.look_at_from_position(a, b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
		m.scale = Vector3.ONE * sin(PI * clampf(s, 0.02, 0.98)) * 1.2


func _una(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true
