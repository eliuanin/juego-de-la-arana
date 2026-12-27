class_name MuerteKiyohime
extends Node
## Cómo muere Kiyohime: volviendo a lo que cuidaba. Vencida, se olvida de la araña y se arrastra hasta la campana. Apoya la
## frente, la empuja y la voltea: quiere ver al que tiene encerrado. Adentro no hay nadie; nunca hubo. Igual se enrosca
## alrededor, apoya la cabeza arriba, y la luz de la campana se apaga con ella. Después, la lámpara.
##
## La cámara la maneja ella con toma(), menos al principio. En el primer corte se ahorra el camino, y la campana se
## adelanta un poco, así entra todo. Si la saltean antes de ese corte, se apaga ahí donde cayó.
## Todo en los ejes de Kiyohime.

## Los momentos, en segundos: tirada, levanta la cabeza y mira la campana, y lo que se la ve irse.
const TIRADA := 0.9
const LEVANTA := 1.5
const SE_VA := 2.1
## Llega, apoya la frente y se queda; empuja, la campana se hamaca y cae.
const LLEGA := 1.3
const FRENTE := 1.0
const EMPUJA := 0.75
const VOLTEA := 0.8
## Mira adentro: baja la cabeza, saca la lengua, y se queda. Desde cuándo se la ve desde el fondo de la campana.
const MIRA := 3.4
const DESDE_ADENTRO := 1.8
## Se enrosca y apoya la cabeza; y se apaga: los latidos que le quedan a la luz, cuándo titila la lámpara, y cuánto dura.
const ABRAZA := 3.3
const LATIDOS := [[0.2, 0.95], [1.1, 0.6], [2.1, 0.28]]
const LAMPARA := 2.7
const SE_APAGA := 3.6
## La campana: hasta dónde llega la boca desde el centro (gira sobre ese borde), y a cuánto queda el medio cuando está acostada.
const BORDE := 2.1
const MEDIO := 5.6
## La rosca del final: el radio al empezar y al terminar, y cuánto avanza a la vista.
const ROSCA := Vector2(7.4, 5.9)
const ULTIMO := 9.0
## En el corte la campana queda acá: un paso más adelante, para que la rosca no toque las piedras del fondo.
const LUGAR := Vector2(0, 2.5)

## Para dónde cae la campana, y para dónde está el medio del terrario.
const CAE := Vector2.RIGHT
const ADELANTE := Vector2.DOWN

const LEJOS := 16.0
const ALTO := 5.0

var jefe: Kiyohime
var lista := false
## La toma cambió de golpe. La cámara lo apaga cuando lo hizo.
var corta := false
## Ya no se mueve más.
var duro := false
## Desde acá la campana la mueve ella.
var con_campana := false

var _paso := "tirada"
var _t := 0.0
var _arena: ArenaSerpiente
var _o := Vector2.ZERO        # la campana
var _ruta: Curve2D
var _s := 0.0
var _salteada := false
var _hecho := {}


func empezar(de: Kiyohime) -> void:
	jefe = de
	_arena = get_tree().get_first_node_in_group("terrario") as ArenaSerpiente
	jefe.modelo.quietud = 0.0
	jefe.modelo.peligro = 0.0


## Un paso. Lo llama Kiyohime, en vez de pelear.
func pasar(delta: float) -> void:
	_t += delta
	call("_" + _paso, delta)


func _seguir_con(paso: String, otra_toma := false) -> void:
	_paso = paso
	_t = 0.0
	corta = corta or otra_toma and not _salteada


func _campana() -> Vector2:
	return Vector2(jefe.campana.position.x, jefe.campana.position.z)


func _llevar(p: Vector3, mira: Vector3, delta: float, rapidez := 4.0) -> void:
	var m := jefe.modelo
	var va := 1.0 - exp(-rapidez * delta)
	m.lleva = (m.lleva if m.lleva.is_finite() else m.cuerpo.cabeza_en).lerp(p, va)
	m.lleva_mira = m.lleva_mira.slerp(mira.normalized(), va).normalized()


static func _en(p: Vector2, alto: float) -> Vector3:
	return Vector3(p.x, alto, p.y)


# ---- hasta la campana

func _tirada(delta: float) -> void:
	var m := jefe.modelo
	var c := m.cuerpo
	m.boca = 0.35 * smoothstep(0.0, 0.3, _t) * smoothstep(LEVANTA, TIRADA, _t)
	m.ojos(lerpf(1.0, 0.5, smoothstep(0.0, 0.6, _t)))
	m.capucha = move_toward(m.capucha, 0.0, delta / 1.4)
	if _t < TIRADA:
		jefe._bajar_cabeza(delta, 5.0)
		return
	if _una("levanta"):
		Sonidos.tocar(jefe, "sapo_desinfla", -4.0, 1.3)
		m.cuerpo.rapidez_cuello = 12.0
	var frente := Vector3(jefe._mira.x, 0, jefe._mira.z).normalized()
	var a_ella := (_en(_campana(), 4.0) - c.cabeza.origin).normalized()
	_llevar(jefe._acostada + Vector3.UP * 2.6 - frente * 0.4, frente * 0.6 + a_ella, delta, 2.6)
	if _t > TIRADA + LEVANTA:
		_seguir_con("yendo")


func _yendo(delta: float) -> void:
	var c := jefe.modelo.cuerpo
	jefe.modelo.capucha = move_toward(jefe.modelo.capucha, 0.0, delta / 1.4)
	c.acelera = 9.0
	c.ondula = move_toward(c.ondula, 0.7, delta)
	var a := _campana()
	if c.guia.distance_to(a) > 13.0:  # a los tirones, sin fuerza
		c.avanzar(delta, a, 6.0 + 3.5 * sin(_t * 4.4))
	if _una("escamas%d" % int(_t / 0.9)):
		Sonidos.tocar(jefe, "serpiente_escamas", 4.0, 0.7)
	var va := Vector3(c.rumbo.x, 0, c.rumbo.y)
	# la cabeza dobla antes que el cuerpo, para el lado de la campana: si no, pegando la vuelta contra el vidrio lo pasaría
	var p := jefe.adentro(c.guia + c.rumbo.rotated(clampf(c.rumbo.angle_to(a - c.guia), -1.0, 1.0)) * 9.4, 4.0)
	_llevar(_en(p, 2.1 + 0.5 * sin(_t * 4.4)), va * 1.5 + (_en(a, 3.0) - c.cabeza.origin).normalized() + Vector3.DOWN * 0.2, delta, 3.0)
	_correr_a_la_arana()
	if _t > (SE_VA if c.guia.distance_to(a) > 13.0 else SE_VA * 0.5):  # si ya estaba al lado, no hay camino que mostrar
		_poner_la_escena()


## La araña le abre paso.
func _correr_a_la_arana() -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if arana.controlada:
		return
	var c := jefe.modelo.cuerpo
	var p := jefe.to_local(arana.global_position)
	var d := Vector2(p.x, p.z) - c.guia
	var costado := d - c.rumbo * d.dot(c.rumbo)
	arana.direccion = Vector2.ZERO
	if d.dot(c.rumbo) > -2.0 and d.dot(c.rumbo) < 18.0 and costado.length() < 5.0:
		arana.direccion = (costado if costado.length() > 0.3 else c.rumbo.orthogonal()).normalized()


# ---- con la campana

## El corte: la pone llegando a la campana, con el cuerpo dando la vuelta por atrás.
func _poner_la_escena() -> void:
	var m := jefe.modelo
	var medio := Vector2(jefe.position.x, jefe.position.z)
	con_campana = true
	jefe.campana.chocar(false)
	jefe.campana.rotation = Vector3.ZERO
	_o = LUGAR
	jefe.campana.position = _en(_o, 0.0)
	jefe.campana.destapar()
	if jefe.mascara:  # que no quede abajo de la rosca
		jefe.mascara.position = _en(_centro() + CAE * 7.5 + ADELANTE * 7.5, 0.35)
	# cruza por adelante, pega la vuelta y llega
	_ruta = Curve2D.new()
	var lejos := 23.0 * CAE
	for p: Vector2 in [lejos - CAE * 22.0 + ADELANTE * 21.5, lejos - CAE * 4.0 + ADELANTE * 21.5]:
		_ruta.add_point(_o + p)
	_curva(_o + lejos + ADELANTE * 17.5, ADELANTE, 4.0, -1.0)
	_ruta.add_point(_o + lejos - CAE * 4.0 + ADELANTE * 13.5)
	_curva(_o - CAE * 16.0 + ADELANTE * 6.75, ADELANTE, 6.75, 1.0)
	_ruta.add_point(_o - CAE * 10.0)
	_s = _ruta.get_baked_length() - 8.5
	m.capucha = 0.0
	m.tendida(_ruta, _s)
	m.cuerpo.rapidez_cuello = 14.0
	m.cuerpo.acelera = 7.0
	m.lleva = _en(_o - CAE * 9.6, 2.6)
	m.lleva_mira = _en(CAE, -0.05)
	m._acomodar_ya(m.lleva_mira)
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not arana.controlada:
		arana.direccion = Vector2.ZERO
		var zona := Terrario.INTERIOR.grow(-5.0)
		var p := _o - CAE * 4.0 + ADELANTE * 27.0 + medio
		arana.colocar(Vector3(clampf(p.x, zona.position.x, zona.end.x), 0, clampf(p.y, zona.position.z, zona.end.z)))
	_seguir_con("llega", true)


## Media vuelta, de un lado al otro de ese centro.
func _curva(centro: Vector2, lado: Vector2, r: float, para: float) -> void:
	for i in 13:
		var a := PI * i / 12.0
		_ruta.add_point(centro + lado * cos(a) * r + CAE * sin(a) * r * -para)


func _andar(delta: float, rapidez: float) -> void:
	var c := jefe.modelo.cuerpo
	var antes := c.recorrido
	c.avanzar(delta, _ruta.sample_baked(_s + 1.5), rapidez)
	_s += c.recorrido - antes


## Lo que queda de luz en la campana.
func _luz(cuanto: float) -> void:
	jefe.campana.calor = cuanto


func _llega(delta: float) -> void:
	var c := jefe.modelo.cuerpo
	c.ondula = 0.0
	if _s < _ruta.get_baked_length() - 5.0:
		_andar(delta, 3.6)
	var toca := smoothstep(0.0, LLEGA, _t)
	var empuja := smoothstep(LLEGA + FRENTE, LLEGA + FRENTE + EMPUJA, _t)
	var p := _o - CAE * (lerpf(9.6, 4.55, toca) - 1.1 * empuja)
	_llevar(_en(p, lerpf(2.6, 5.0, toca) + 0.3 * empuja), _en(CAE, lerpf(-0.05, -0.75, toca) + 0.45 * empuja), delta, 9.0)
	_luz(1.0 + 0.7 * smoothstep(LLEGA, LLEGA + 0.5, _t) * (1.0 - empuja))
	if _t > LLEGA and _una("toca"):
		Sonidos.tocar(jefe, "serpiente_campana", -14.0, 1.25)
	if _t > LLEGA + FRENTE and _una("empuja"):
		Sonidos.tocar(jefe, "madera_cruje", 4.0, 0.7)
	_acostar_campana(0.20 * empuja * empuja)
	if empuja >= 1.0:
		_seguir_con("voltea")


## La gira sobre el borde de la boca, hacia CAE.
func _acostar_campana(angulo: float) -> void:
	var gira := Basis(Vector3.UP.cross(_en(CAE, 0.0)).normalized(), angulo)
	var borde := _en(_o + CAE * BORDE, 0.0)
	jefe.campana.transform = Transform3D(gira, borde + gira * -_en(CAE * BORDE, 0.0))


func _voltea(delta: float) -> void:
	var s := minf(_t / VOLTEA, 1.0)
	var rebota := maxf(_t - VOLTEA, 0.0)
	_acostar_campana(lerpf(0.20, PI * 0.5, s * s) - 0.09 * exp(-5.0 * rebota) * absf(sin(11.0 * rebota)))
	_llevar(_en(_o - CAE * 4.2, 4.4), _en(CAE, -0.35), delta, 4.0)
	_luz(1.0)
	if s >= 1.0 and _una("cae"):
		Sonidos.tocar(jefe, "serpiente_campana", 8.0, 0.75)
		Sonidos.tocar(jefe, "golpe_caparazon", 2.0, 0.7)
		PisoRoto.golpear(jefe.get_parent(), jefe.to_global(_en(_o + CAE * 8.0, 0.0)), 2.6)
		get_tree().call_group("camara_accion", "sacudir", 0.3)
	if _t > VOLTEA + 0.55:
		_seguir_con("adentro", true)


## Mira adentro. No hay nadie.
func _adentro(delta: float) -> void:
	var m := jefe.modelo
	_acostar_campana(PI * 0.5)
	var mira := smoothstep(0.0, 1.2, _t)
	var baja := smoothstep(MIRA - 1.0, MIRA, _t)
	_llevar(_en(_o - CAE * lerpf(4.2, 2.9, mira), lerpf(4.4, 2.5, mira) - 0.9 * baja), _en(CAE, -0.12 - 0.5 * baja), delta, 5.0)
	_luz(lerpf(1.0, 0.75, baja))
	m.ojos(lerpf(0.5, 1.0, mira) - 0.45 * baja)
	if _t > DESDE_ADENTRO + 0.1 and _una("huele"):
		m.oler()
	if _t >= DESDE_ADENTRO and _una("corta"):
		corta = not _salteada
	if _t > MIRA - 0.9 and _una("suspira"):
		Sonidos.tocar(jefe, "serpiente_sisea", -8.0, 0.55)
	if _t > MIRA:
		_empezar_abrazo()


# ---- el final

## El centro de la rosca: el medio de la campana acostada.
func _centro() -> Vector2:
	return _o + CAE * MEDIO


## Dónde queda la cabeza: el cuello pasa por arriba de la campana, de atrás para adelante.
func _almohada(alto: float) -> Vector3:
	return _en(_centro() + ADELANTE * 2.4, alto)


func _empezar_abrazo() -> void:
	var m := jefe.modelo
	# de la cola a la cabeza, cada vuelta un poco más cerrada; el cuello sale de atrás
	_ruta = Curve2D.new()
	var fin := (-ADELANTE).angle()
	var largo := CuerpoSerpiente.LARGO + ULTIMO
	var medio := (ROSCA.x + ROSCA.y) * 0.5
	var gira := largo / medio
	for i in 121:
		var s := i / 120.0
		_ruta.add_point(_centro() + Vector2.from_angle(fin - gira * (1.0 - s)) * lerpf(ROSCA.x, ROSCA.y, s))
	_s = _ruta.get_baked_length() - ULTIMO
	m.tendida(_ruta, _s)
	m.cuerpo.rapidez_cuello = 12.0
	m.cuerpo.acelera = 5.0
	m.boca = 0.0
	m.lleva = _almohada(8.4) - _en(ADELANTE * 2.0, 0.0)
	m.lleva_mira = _en(ADELANTE, -0.2).normalized()
	m._acomodar_ya(m.lleva_mira)
	_seguir_con("abraza", true)


func _abraza(delta: float) -> void:
	var falta := _ruta.get_baked_length() - _s
	if falta > 0.4:
		_andar(delta, clampf(falta * 1.6, 0.6, 4.5))
	var baja := smoothstep(0.6, ABRAZA - 0.3, _t)
	_llevar(_almohada(lerpf(8.4, 5.35, baja)), _en(ADELANTE, lerpf(-0.2, -0.32, baja)), delta, 4.0)
	_luz(lerpf(0.75, 0.9, baja))
	jefe.modelo.ojos(lerpf(0.55, 0.45, baja))
	if _una("escamas_fin%d" % int(_t / 1.1)):
		Sonidos.tocar(jefe, "serpiente_escamas", 0.0, 0.65)
	if _t > ABRAZA:
		_seguir_con("se_apaga", true)


func _se_apaga(_delta: float) -> void:
	var m := jefe.modelo
	var late := 0.0
	for l: Array in LATIDOS:
		late = maxf(late, l[1] * smoothstep(l[0] - 0.25, l[0], _t) * smoothstep(l[0] + 0.95, l[0], _t))
	_luz(late)
	m.lleva = _almohada(5.35 + 0.16 * late)
	m.quietud = smoothstep(0.5, 2.4, _t)
	m.ojos(0.45 * smoothstep(2.3, 0.6, _t))
	if _t > LATIDOS[2][0] and _una("ultimo"):
		Sonidos.tocar(jefe, "sapo_desinfla", -8.0, 1.6)
	if _arena:
		var u := _t - LAMPARA
		_arena.lampara = 1.0 if u < 0.0 else (0.25 if u < 0.07 else (0.9 if u < 0.2 else (0.15 if u < 0.27 else (0.55 if u < 0.45 else 0.0))))
		if u > 0.45 and _una("lampara"):
			Sonidos.tocar(jefe, "madera_cruje", 0.0, 2.0)
	if _t > SE_APAGA:
		_dormir()


func _dormir() -> void:
	_luz(0.0)
	jefe.modelo.ojos(0.0)
	jefe.modelo.quietud = 1.0
	if _arena:
		_arena.lampara = 0.0
	if con_campana:
		jefe.campana.chocar(true)
		var arana := get_tree().get_first_node_in_group("aranas") as Arana
		if arana and arana.controlada:
			arana.salir_de_adentro.call_deferred(jefe.campana.cuerpo)
	duro = true
	lista = true
	_seguir_con("dormida")


func _dormida(_delta: float) -> void:
	pass


## La saltearon antes de que llegue a la campana: se apaga donde cayó.
func _ahi_nomas(delta: float) -> void:
	var m := jefe.modelo
	var s := smoothstep(0.0, 1.6, _t)
	jefe._bajar_cabeza(delta, 4.0)
	m.boca = 0.0
	m.capucha = move_toward(m.capucha, 0.0, delta / 1.4)
	m.ojos(0.5 * (1.0 - s))
	m.quietud = s
	con_campana = true
	_luz(1.0 - s)
	if _arena:
		_arena.lampara = 1.0 - s
	if _t > 2.0:
		_dormir()


# ---- las tomas

func mira() -> Vector3:
	var c := jefe.modelo.cuerpo
	return jefe.to_global((c.cabeza.origin * 0.7 + _en(c.guia, 2.0) * 0.3) + Vector3.UP * 0.6)


func frente() -> Vector3:
	var c := jefe.modelo.cuerpo.cabeza.basis.z
	return Vector3(c.x, 0, c.z).normalized()


## Dónde va la cámara en este momento. null: la de siempre, que la sigue.
func toma() -> Variant:
	match _paso:
		"llega", "voltea":
			var s := _t + (LLEGA + FRENTE + EMPUJA if _paso == "voltea" else 0.0)
			var cayo := smoothstep(0.0, VOLTEA + 0.2, _t) if _paso == "voltea" else 0.0
			return _desde(_en(_o - CAE * (1.0 - 1.6 * cayo) + ADELANTE * (12.6 - 0.35 * s + 2.6 * cayo), 3.4), _en(_o + CAE * (2.0 * cayo - 0.6), 3.5 - 0.5 * cayo))
		"adentro":
			if _t < DESDE_ADENTRO:  # por arriba del cuello: la boca de la campana, vacía
				return _desde(_en(_o - CAE * (6.6 - 0.4 * _t) + ADELANTE * 5.6, 4.6 - 0.3 * _t), _en(_o + CAE * 1.4, 2.1))
			return _desde(_en(_o + CAE * (6.6 + 0.12 * (_t - DESDE_ADENTRO)), 2.2), _en(_o - CAE * 2.0, 2.2))
		"abraza":
			return _desde(_en(_centro() + ADELANTE * (17.0 - 0.7 * _t) - CAE * 5.0, 7.5), _en(_centro(), 3.4))
		"se_apaga", "dormida":
			return _desde(_en(_centro() + ADELANTE * (12.2 + 0.25 * _t) - CAE * 4.0, 6.6), _en(_centro() + ADELANTE * 1.5, 4.2))
	return null


func salida() -> Transform3D:
	return toma() if toma() != null else (get_viewport().get_camera_3d().global_transform)


func sale_mirando() -> Vector3:
	return jefe.to_global(_en(_centro() + ADELANTE * 1.5, 4.2))


func _desde(p: Vector3, hacia: Vector3) -> Transform3D:
	var zona := Terrario.INTERIOR.grow(-0.6)
	return Transform3D(Basis.IDENTITY, jefe.to_global(p).clamp(zona.position, zona.end)).looking_at(jefe.to_global(hacia))


func volvio() -> void:
	_salteada = true
	corta = false
	if _paso in ["tirada", "yendo"]:
		jefe._acostar(0.0)
		_seguir_con("ahi_nomas")


func _una(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true
