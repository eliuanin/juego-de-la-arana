class_name EntradaKiyohime
extends Node
## La presentación de Kiyohime, como en su leyenda: la que encuentra algo, lo rodea. A oscuras, con la campana brillando sola
## al fondo, pasa por delante de la araña; se prende la lámpara y ya le dio la vuelta entera con el cuerpo. No es a ella a la
## que quiere: se va a la campana, se enrosca, y recién ahí se alza y la mira.
## Son cuatro tomas con cortes, y en cada corte se ahorra camino. Mientras tanto la araña no se maneja. Enter la saltea.
## Todo en los ejes de Kiyohime, con la campana en el origen. La arranca kiyohime.entrar().

## Cuánto dura cada toma.
const A_OSCURAS := 2.7
const LA_VUELTA := 2.3
const LA_ROSCA := 3.0
const SE_ALZA := 2.9
## Dónde espera la araña, y el radio de la vuelta que le da.
const ARANA := Vector2(0, 32)
const VUELTA := 12.5
## A cuánto va en cada una.
const PASA := 13.0
const RODEA := 9.0
const ENROSCA := 27.0
## Por dónde llega, antes de la vuelta.
const LLEGA: Array[Vector2] = [Vector2(-24, 46), Vector2(-28, 30), Vector2(-26, 17), Vector2(-17, 16.5)]
## La guía en cada corte, en metros desde que empieza la vuelta: cruzando, con la vuelta casi cerrada, y yendo a la campana.
const CRUZA := -24.0
const CERRADA := 41.0
const SE_VA := 84.0
## Cuándo se prende la lámpara en la segunda toma: los titileos, y cuánto alumbra desde cada uno.
const TITILA := [[0.0, 0.0], [0.30, 0.7], [0.38, 0.0], [0.55, 0.35], [0.62, 0.0], [0.74, 1.0]]
## En la última: hasta cuándo sube, cuánto se queda quieta, y cuándo sisea.
const SUBE := 1.15
const SISEA := 1.65
const CIERRA := 0.35

var jefe: Kiyohime
var _arana: Arana
var _camara: CamaraArana
var _arena: ArenaSerpiente
var _paso := 0
var _t := 0.0
var _ruta := Curve2D.new()
var _empieza := 0.0          # a cuántos metros de la ruta empieza la vuelta
var _s := 0.0
var _hecho := {}
var _escondidas: Array[CanvasLayer] = []   # la vida de cada uno, hasta que se presenta


func empezar(de: Kiyohime, arana: Arana) -> void:
	jefe = de
	_arana = arana
	_camara = get_viewport().get_camera_3d() as CamaraArana
	_arena = get_tree().get_first_node_in_group("terrario") as ArenaSerpiente
	arana.controlada = false
	arana.direccion = Vector2.ZERO
	arana.colocar(jefe.to_global(Vector3(ARANA.x, 0, ARANA.y)))
	arana.rotation.y = PI
	arana.mirar_hacia(Vector2(0, -1))
	if _arena:
		_arena.lampara = 0.0
	_trazar()
	jefe.modelo.mirar_a = Vector3.INF
	_empezar_toma(0)
	Despedida.aviso(self)
	for capa: Node in [jefe.get_parent().get_node_or_null("Textos"), arana.get_node_or_null("Pantalla")]:
		if capa is CanvasLayer and capa.visible:
			capa.hide()
			_escondidas.append(capa)


## Llega por la izquierda, le da la vuelta por adelante, y sale derecho para la campana.
func _trazar() -> void:
	for i in LLEGA.size():
		var antes := LLEGA[maxi(i - 1, 0)]
		var sigue := LLEGA[mini(i + 1, LLEGA.size() - 1)]
		var va := (sigue - antes) / 6.0
		_ruta.add_point(LLEGA[i], -va, va)
	var primero := true
	var a := deg_to_rad(-100.0)
	while a < PI:
		var p := ARANA + Vector2.from_angle(a) * VUELTA
		if primero:
			_empieza = 0.0
			_ruta.add_point(p, Vector2(-3, 0), Vector2.ZERO)
			_empieza = _ruta.get_baked_length()
			primero = false
		else:
			_ruta.add_point(p)
		a += 0.12
	for p: Vector2 in [Vector2(-12.4, 28), Vector2(-11.0, 21), Vector2(-8.0, 14), Vector2(-6.0, 8)]:
		_ruta.add_point(p)


## Un paso. Devuelve si todavía sigue.
func pasar(delta: float) -> bool:
	_t += delta
	match _paso:
		0:
			_andar(delta, PASA)
			if _t > A_OSCURAS:
				_empezar_toma(1)
		1:
			_andar(delta, RODEA)
			_prender()
			if _t > LA_VUELTA:
				_empezar_toma(2)
		2:
			var c := jefe.modelo.cuerpo
			if _s < _ruta.get_baked_length() - 4.0:
				_andar(delta, ENROSCA * 0.7)
			else:
				jefe.modelo.enroscar(delta, Vector2.ZERO, ENROSCA * smoothstep(CuerpoSerpiente.VUELTAS * TAU + 1.2, CuerpoSerpiente.VUELTAS * TAU - 3.0, c.enroscado))
			if _t > LA_ROSCA:
				_empezar_toma(3)
		3:
			_alzarse()
			if _t > SE_ALZA:
				_terminar(1.2)
				return false
	if _t > 0.05 and _paso < 3 and _una("escamas%d_%d" % [_paso, int(_t / 0.85)]):
		Sonidos.tocar(jefe, "serpiente_escamas", 5.0, 0.8 + 0.1 * _paso)
	_camara.filmar(_toma(), CIERRA)
	return true


func _empezar_toma(cual: int) -> void:
	_paso = cual
	_t = 0.0
	var m := jefe.modelo
	match cual:
		0:
			_poner_en(CRUZA)
		1:
			_poner_en(CERRADA)
		2:
			_poner_en(SE_VA)
			if _arena:
				_arena.lampara = 1.0
		3:
			m.enroscada(Vector2.ZERO)
			m.cuerpo.rapidez_cuello = 30.0
			m.lleva = Vector3(-3.6, 6.4, 3.4)
			m.lleva_mira = Vector3(-0.7, -0.35, 0.7).normalized()
			m._acomodar_ya(m.lleva_mira)
	_camara.filmar(_toma(), CIERRA)
	_camara.cortar_a_la_toma()


func _poner_en(desde_la_vuelta: float) -> void:
	_s = _empieza + desde_la_vuelta
	jefe.modelo.tendida(_ruta, _s)


func _andar(delta: float, rapidez: float) -> void:
	_s += rapidez * delta
	jefe.modelo._enroscada = false
	jefe.modelo.cuerpo.ondula = 0.0
	jefe.modelo.cuerpo.avanzar(delta, _ruta.sample_baked(_s + 1.5), rapidez)


func _prender() -> void:
	if not _arena:
		return
	for paso: Array in TITILA:
		if _t >= paso[0]:
			_arena.lampara = paso[1]
			if paso[1] > 0.0 and _una("luz%.2f" % paso[0]):
				Sonidos.tocar(jefe, "madera_cruje", -4.0 if paso[1] < 1.0 else 2.0, 2.0)


## Saca la cabeza de atrás de la campana, la mira de arriba, se queda quieta, y sisea.
func _alzarse() -> void:
	var m := jefe.modelo
	var ella := jefe.to_local(_arana.global_position) + Vector3.UP
	var s := smoothstep(0.0, SUBE, _t)
	m.lleva = Vector3(-3.6, 6.4, 3.4).lerp(Vector3(0, 11.2, 3.2), s) + Vector3(-1.4, 0, 0.6) * sin(PI * s)
	m.lleva_mira = Vector3(-0.7, -0.35, 0.7).normalized().slerp((ella - m.lleva).normalized(), smoothstep(SUBE * 0.3, SUBE, _t))
	m.quietud = 1.0 if _t > SUBE and _t < SISEA else 0.0
	m.boca = smoothstep(SISEA, SISEA + 0.15, _t) * smoothstep(SE_ALZA, SE_ALZA - 0.35, _t)
	m.lleva += (ella - m.lleva).normalized() * 1.6 * m.boca
	if _t > SISEA and _una("sisea"):
		Sonidos.tocar(jefe, "serpiente_sisea", 10.0, 0.75)
		Sonidos.tocar(jefe, "serpiente_campana", 2.0, 0.85)
		jefe.sonar_campana()
		OndaCalor.largar(jefe.get_parent(), jefe.to_global(Vector3(0, 5, 0)), 15.0)
		get_tree().call_group("camara_accion", "sacudir", 0.2)
		_presentar()


func _presentar() -> void:
	for capa in _escondidas:
		capa.show()
	jefe.se_presento.emit()


## La deja lista para pelear, y a la araña también.
func _terminar(tarda: float) -> void:
	var m := jefe.modelo
	m.boca = 0.0
	m.quietud = 0.0
	m.lleva = Vector3.INF
	if _arena:
		_arena.lampara = 1.0
	_arana.controlada = true
	_camara.giro = 0.0
	_camara.altura = CamaraArana.VISTA_PRESENTADO
	_camara.dejar_de_filmar(tarda)
	queue_free()


func _unhandled_input(evento: InputEvent) -> void:
	if (_paso == 0 and _t < Despedida.SALTEA_DESDE) or not evento.is_pressed() or evento.is_echo() or not Despedida.saltea(evento) or is_queued_for_deletion():
		return
	get_viewport().set_input_as_handled()
	if _paso < 3:
		jefe.modelo.enroscada(Vector2.ZERO)
	if _una("sisea"):
		_presentar()
	_terminar(Despedida.SALTEA)
	jefe.entrada = null
	jefe._pasar("vigila", Kiyohime.ESPERA.x)


func _una(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true


# ---- las tomas

func _toma() -> Transform3D:
	match _paso:
		0:  # detrás de la araña, bajito: la campana al fondo, y ella que cruza por adelante
			return _desde(Vector3(2.4 - 0.25 * _t, 2.5, 41.5 - 0.3 * _t), Vector3(0, 4.0, 14))
		1:  # de arriba: la vuelta entera
			return _desde(Vector3(3.0, 31.0 + 1.0 * _t, 49.0), Vector3(-0.5, 0, 32.5))
		2:  # al lado de la campana, subiendo con la rosca
			return _desde(Vector3(10.5 - 0.6 * _t, 2.6 + 1.3 * _t, 15.5 + 0.7 * _t), Vector3(-0.8, 3.0 + 0.8 * _t, 0))
	return _desde(Vector3(4.6 - 0.4 * _t, 2.2, 20.5 - 0.5 * _t), Vector3(0, 7.4, 0))


func _desde(p: Vector3, hacia: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, jefe.to_global(p)).looking_at(jefe.to_global(hacia))
