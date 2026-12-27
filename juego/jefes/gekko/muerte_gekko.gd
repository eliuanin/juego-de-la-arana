class_name MuerteGekko
extends Node3D
## Cómo muere Yamori: cumpliendo la guardia. Con el último golpe deja de importarle la araña. Va rengo hasta la ventana
## redonda, trepa, se le despega una mano y resbala, y llega igual. Mirando la puerta de la casa pasa lista: tres
## chasquidos, cada vez más débiles. Lo único que le contesta es el farol, que parpadea y se apaga. Se le apagan los ojos,
## pero no se cae: queda pegado en su puesto. En el tablero, su tablita se da vuelta como las demás.
##
## La cámara la maneja él, por tomas, con toma(): entre una y otra hay cortes, y en el primero se ahorra el camino hasta la
## pared. Si la saltean (sin_cortes) lo camina entero.

## Los momentos, en segundos. Tirado, levanta la cabeza y mira la ventana; de ahí, lo que se lo ve irse.
const TIRADO := 0.85
const MIRA := 1.15
const SE_VA := 2.0
## Avanza a los tirones: cada cuánto, lo que anda siempre y lo que suma en lo mejor de cada tirón.
const TIRON := 0.85
const PASO := 2.0
const EMPUJE := 5.4
const GIRA := 2.6
## Por dónde sube: a qué costado de la ventana, desde qué tan lejos de la pared arranca la toma, y lo que mide apoyado con
## las manos en la pared y los pies en el piso.
const COSTADO := 4.4
const DESDE := 6.4
const ESCALERA := 5.6
## Más cerca que esto de la pared, en el piso no le entran los dedos: pisa la pared.
const DEDOS := 1.5
## Hasta dónde trepa, cuánto resbala y en cuánto tiempo, y cuánto queda colgado de una mano.
const ARRIBA := 7.4
const RESBALA := 2.5
const RESBALA_DURA := 0.5
const COLGADO := 0.8
## Su puesto: dónde queda, y cuánto inclinado hacia un costado.
const PUESTO := Vector2(0.35, 5.1)
const INCLINADO := 0.42
const ACOMODA := 0.5
## La lista: cuándo es cada chasquido, qué tan fuerte y qué tono tiene, y cuándo termina la espera.
const LISTA := [[0.5, 9.0, 1.15], [1.25, 3.0, 1.0], [2.15, -4.0, 0.82]]
const ESPERA := 2.75
## El farol: cuándo parpadea, por cuánto, y cuándo se apaga del todo. Después, los ojos y la tablita.
const PARPADEA := 0.45
const PARPADEO := 0.16
const SE_APAGA := 1.15
const FAROL_DURA := 1.75
const OJOS_DURA := 2.3
const OJOS_TARDAN := 1.5
const TABLITA := 0.45
const TABLITA_DURA := 1.3
## Cuánto se le hunde el cuerpo: tirado, y andando por el piso. En la pared la panza queda apoyada: más que PEGADO, y más
## al final, se mete en el vidrio (lo mide probar_despedida.gd). Y cuánto le cuelga la cabeza.
const HUNDE := Vector2(0.62, 0.40)
const PEGADO := Vector2(0.06, 0.14)
const CABEZA := 0.34
const NOCHE := 0.75

const LEJOS := 12.5
const ALTO := 3.4

var jefe: Gekko
var lista := false
## La salteó: nadie mira, así que nada de cortes.
var sin_cortes := false
## La toma cambió de golpe. La cámara lo apaga cuando lo hizo.
var corta := false
## Ya no se mueve más.
var duro := false

var _paso := "tirado"
var _t := 0.0
var _farol: FarolGekko
var _arena: ArenaGuardia
var _pared := 0.0             # la z de la pared de la ventana
var _tiron := 0.0
var _fuerza := 0.0
var _sube := 0.0              # apoyado entre el piso y la pared, el ángulo
var _dobla := 0.0             # cuánto levanta el pecho para apoyar las manos en la pared
var _hunde := 0.0
var _vencido := 0.0          # cuánto se aflojó contra el vidrio, al final
var _cuelga := 0.0
var _suelta := 0.0            # cuánto se le fue la mano, de 0 a 1
var _lado := 1.0
var _de := Vector2.ZERO       # de dónde sale en la pared, y para dónde miraba
var _rumbo := 0.0
var _chasquido := 0.0         # el sacudón del último, de 1 a 0
var _ojos := 1.0
var _van := 0
var _luz := OmniLight3D.new()
var _hecho := {}


func empezar(de: Gekko) -> void:
	jefe = de
	top_level = true
	_arena = get_tree().get_first_node_in_group("terrario") as ArenaGuardia
	_pared = Terrario.INTERIOR.position.z
	_farol = jefe.cola.modelo.farol if jefe.cola else jefe.modelo.farol
	_lado = 1.0 if jefe.global_position.x >= 0.0 else -1.0
	jefe.modelo.rendido = _posar


## Un paso. Lo llama el gekko, en vez de pelear.
func pasar(delta: float) -> void:
	_t += delta
	call("_" + _paso, delta)
	_correr_a_la_arana()
	_chasquido = move_toward(_chasquido, 0.0, delta * 3.2)
	var m := jefe.modelo
	m.ojos.fuerza = Gekko.OJOS * _ojos
	(m.malla("ojos").material_override as StandardMaterial3D).albedo_color = (ModeloGekko.OJOS * 0.3).lerp(ModeloGekko.OJOS_OSCUROS, _ojos)


func _seguir_con(paso: String, otra_toma := false) -> void:
	_paso = paso
	_t = 0.0
	corta = corta or otra_toma and not sin_cortes


# ---- hasta la pared

func _tirado(delta: float) -> void:
	_hunde = HUNDE.x
	_cuelga = CABEZA
	_ojos = lerpf(1.0, 0.45, smoothstep(0.0, 0.6, _t))
	if _t < TIRADO:
		return
	if _una("levanta"):
		jefe.modelo.descansar(0.7)
	# junta fuerza y mira la ventana
	var s := smoothstep(TIRADO, TIRADO + MIRA, _t)
	_hunde = lerpf(HUNDE.x, HUNDE.y, s)
	_cuelga = lerpf(CABEZA, 0.0, s)
	_ojos = lerpf(0.45, 0.7, s)
	jefe.modelo.mirar_a = _puerta()
	if _t > TIRADO + MIRA:
		_seguir_con("yendo")


func _yendo(delta: float) -> void:
	var meta := Vector3(COSTADO * _lado, 0, _pared + DESDE)
	_cuelga = lerpf(_cuelga, CABEZA * 0.7, 1.0 - exp(-3.0 * delta))
	var falta := (meta - jefe.global_position) * Vector3(1, 0, 1)
	if _t > SE_VA and not sin_cortes:
		jefe._poner(meta, Vector3.UP, Vector3.FORWARD)
		_llegar_al_pie()
		return
	if falta.length() > 0.6:
		jefe.mirar_a(meta, delta, GIRA)
		_andar(jefe.global_basis.z * _a_los_tirones(delta) * clampf(falta.normalized().dot(jefe.global_basis.z), 0.0, 1.0), delta)
	elif absf(angle_difference(jefe.rotation.y, PI)) > 0.05:
		jefe.mirar_a(jefe.global_position + Vector3.FORWARD * 5.0, delta, GIRA)
	else:
		_llegar_al_pie()


## La araña le abre paso: si está en el medio, se hace a un costado.
func _correr_a_la_arana() -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if arana.controlada:
		return
	arana.direccion = Vector2.ZERO
	if _paso not in ["tirado", "yendo"]:
		return
	var va := ((Vector3(COSTADO * _lado, 0, _pared + DESDE) - jefe.global_position) * Vector3(1, 0, 1)).normalized()
	var d := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
	var costado := d.slide(va)
	if d.dot(va) > -1.0 and d.dot(va) < 15.0 and costado.length() < 5.5:
		costado = costado.normalized() if costado.length() > 0.3 else va.cross(Vector3.UP)
		arana.direccion = Vector2(costado.x, costado.z)


## Que la araña no quede parada en el camino.
func _llegar_al_pie() -> void:
	_seguir_con("al_pie", true)
	if sin_cortes:
		return
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	var aca := arana.global_position
	if aca.z < _pared + 17.0 and absf(aca.x) < 14.0:
		arana.colocar(Vector3(COSTADO * _lado * 1.5, 0, _pared + 19.0))


func _andar(va: Vector3, delta: float) -> void:
	var antes := jefe.global_position
	jefe.global_position = antes + va * delta
	jefe.velocity = va


## Lo que avanza en este momento: un envión, y casi se queda.
func _a_los_tirones(delta: float) -> float:
	_tiron += delta / TIRON
	_fuerza = pow(maxf(sin(TAU * _tiron), 0.0), 0.7)
	if _fuerza > 0.5 and _una("tiron%d" % int(_tiron)):
		Sonidos.tocar(jefe, "paso_pared" if jefe.global_position.y > 0.5 else "paso_tierra", 6.0, 0.75)
	return PASO + EMPUJE * _fuerza


## Los últimos pasos en el piso: va levantando el pecho para apoyar las manos.
func _al_pie(delta: float) -> void:
	var llega := _pared + ESCALERA * 0.5
	jefe.modelo._patas.apoya = _al_piso_o_la_pared
	jefe.global_position.z = maxf(jefe.global_position.z - _a_los_tirones(delta) * delta, llega)
	jefe.velocity = Vector3.FORWARD * PASO
	_dobla = smoothstep(llega + 2.4, llega, jefe.global_position.z)
	if jefe.global_position.z <= llega:
		_seguir_con("subiendo")


## Como una escalera apoyada: las manos suben por la pared y los pies se acercan por el piso.
func _subiendo(delta: float) -> void:
	_sube = minf(_sube + _a_los_tirones(delta) / ESCALERA * 1.5 * delta, PI * 0.5)
	var medio := Vector3(jefe.global_position.x, sin(_sube) * ESCALERA * 0.5, _pared + cos(_sube) * ESCALERA * 0.5)
	jefe.velocity = (medio - jefe.global_position) / delta
	jefe.global_transform = jefe.parado(medio, Vector3(0, cos(_sube), sin(_sube)), Vector3(0, sin(_sube), -cos(_sube)))
	_dobla = cos(_sube)
	if _sube >= PI * 0.5:
		jefe.cara = Vector3.BACK
		_seguir_con("trepando")


## Dónde pisa esa pata, y hacia dónde mira lo que pisa.
func _al_piso_o_la_pared(p: Vector3) -> Array[Vector3]:
	if p.z - _pared < maxf(p.y, DEDOS):
		return [Vector3(p.x, maxf(p.y, 0.4), _pared), Vector3.BACK]
	return [Vector3(p.x, 0.0, p.z), Vector3.UP]


# ---- en la pared

## Lo pone en la pared: dónde, y cuánto inclinado (positivo, para la izquierda de la pantalla).
func _en_la_pared(p: Vector2, rumbo: float, delta: float) -> void:
	var lugar := Vector3(p.x, p.y, _pared)
	jefe.velocity = (lugar - jefe.global_position) / delta
	jefe.global_transform = jefe.parado(lugar, Vector3.BACK, Vector3(-sin(rumbo), cos(rumbo), 0))
	_rumbo = rumbo


func _aca() -> Vector2:
	return Vector2(jefe.global_position.x, jefe.global_position.y)


func _trepando(delta: float) -> void:
	_dobla = 0.0
	_en_la_pared(_aca() + Vector2.UP * -_a_los_tirones(delta) * delta, 0.0, delta)
	jefe.modelo.mirar_a = Vector3.INF
	if _aca().y >= ARRIBA:
		_de = _aca()
		jefe.modelo._patas.apoya = Callable()
		_seguir_con("resbalando")


## Se le va la mano de afuera: gira colgado de la otra, resbala con las tres que quedan y frena de golpe.
func _resbalando(delta: float) -> void:
	var patas := jefe.modelo._patas
	var mano := 2 if _lado > 0.0 else 0  # la que queda más lejos de la ventana
	var s := clampf((_t - 0.12) / RESBALA_DURA, 0.0, 1.0)
	var baja := s * s
	var frena := maxf(_t - 0.12 - RESBALA_DURA, 0.0)
	var golpe := exp(-6.0 * frena) * sin(19.0 * frena) * 0.22
	_suelta = smoothstep(0.0, 0.22, _t) * (1.0 - smoothstep(COLGADO + 0.35, COLGADO + 0.75, _t))
	var antes := _aca()
	_en_la_pared(_de + Vector2(0, -RESBALA * baja + golpe), -_lado * 0.38 * smoothstep(0.05, 0.5, _t) * (1.0 - 0.6 * smoothstep(COLGADO + 0.3, COLGADO + 0.8, _t)), delta)
	jefe.velocity = Vector3.ZERO  # no camina: lo arrastra el peso
	if s < 1.0:
		patas.arrastrar(Vector3(0, _aca().y - antes.y, 0))
	if _suelta > 0.02 and _t < COLGADO + 0.6:
		patas.sueltas[mano] = Vector3(-_lado * (2.5 + 0.12 * sin(_t * 9.0)), 1.15, 1.2 - 1.9 * smoothstep(0.1, 0.5, _t) + 2.4 * smoothstep(COLGADO + 0.25, COLGADO + 0.6, _t))
	else:
		patas.sueltas.clear()
	_cuelga = lerpf(_cuelga, CABEZA * (1.0 if _t < COLGADO else 0.2), 1.0 - exp(-7.0 * delta))
	if _una("se le va"):
		Sonidos.tocar(jefe, "tela_tira", 2.0, 0.6)
	if s >= 1.0 and _una("frena"):
		Sonidos.tocar(jefe, "madera_cruje", 8.0, 1.1)
		get_tree().call_group("camara_accion", "sacudir", 0.10)
	if _t > COLGADO + 0.6 and _una("agarra"):
		Sonidos.tocar(jefe, "tela_pega", 0.0, 0.8)
	if _t > COLGADO + 0.85:
		_suelta = 0.0
		_seguir_con("llegando")


func _llegando(delta: float) -> void:
	var va := _puesto() - _aca()
	var lejos := va.length()
	var rumbo := clampf(-angle_difference(PI * 0.5, va.angle()) * -1.0, -1.05, 1.05)
	var final := INCLINADO * _lado
	rumbo = lerpf(final, rumbo, smoothstep(0.6, 2.8, lejos))
	var gira := rotate_toward(_rumbo, rumbo, 1.7 * delta)
	_en_la_pared(_aca() + va.limit_length(1.0) * _a_los_tirones(delta) * 0.85 * delta, gira, delta)
	_cuelga = lerpf(_cuelga, 0.0, 1.0 - exp(-3.0 * delta))
	if lejos < 0.35:
		_seguir_con("de_guardia")


## Se acomoda mirando la puerta, y pasa lista.
func _de_guardia(delta: float) -> void:
	_fuerza = lerpf(_fuerza, 0.0, 1.0 - exp(-6.0 * delta))
	_en_la_pared(_aca().lerp(_puesto(), 1.0 - exp(-4.0 * delta)), lerpf(_rumbo, INCLINADO * _lado, 1.0 - exp(-5.0 * delta)), delta)
	jefe.modelo.mirar_a = _puerta()
	_ojos = lerpf(_ojos, 1.0 - 0.18 * _van, 1.0 - exp(-4.0 * delta))
	var s := _t - ACOMODA
	if _van < LISTA.size() and s >= LISTA[_van][0]:
		_chasquido = 1.0 - 0.28 * _van
		Sonidos.tocar(jefe, "escorpion_chasquido", LISTA[_van][1], LISTA[_van][2])
		_van += 1
	if s > ESPERA:
		_seguir_con("contesta", true)


## El farol: es lo único que queda para contestarle.
func _contesta(delta: float) -> void:
	_respirar_menos(delta)
	var titila := _t > PARPADEA and _t < PARPADEA + PARPADEO
	_farol.prendido = not titila and _t < SE_APAGA
	if _t > PARPADEA + PARPADEO:
		_farol.llama = -0.45 * smoothstep(PARPADEA + PARPADEO, SE_APAGA, _t)
	if _t > SE_APAGA and _una("farol"):
		Sonidos.tocar(jefe, "dash", 0.0, 0.55)
		if _arena:
			create_tween().tween_property(_arena, "noche", NOCHE, 0.5)
	if _t > FAROL_DURA:
		_farol.llama = 0.0
		_seguir_con("se_apaga", true)


func _se_apaga(delta: float) -> void:
	_respirar_menos(delta)
	var s := smoothstep(0.35, 0.35 + OJOS_TARDAN, _t)
	_ojos = lerpf(1.0 - 0.18 * LISTA.size(), 0.0, s)
	_vencido = s
	jefe.modelo.rapidez = 1.0 - s
	if _t > 0.5 and _una("suspira"):
		Sonidos.tocar(jefe, "sapo_desinfla", -8.0, 1.5)
	if _t > OJOS_DURA:
		_ojos = 0.0
		duro = true
		_seguir_con("tablita", true)


func _tablita(_delta: float) -> void:
	if not sin_cortes and _una("alumbra"):  # un poco de luna, para que se lea
		_luz.light_color = Color(0.66, 0.78, 1.0)
		_luz.light_energy = 1.5
		_luz.omni_range = 9.0
		_luz.omni_attenuation = 0.0
		add_child(_luz)
		_luz.global_position = ArenaGuardia.SU_TABLITA + Vector3(-4.0, 1.5, 1.0)
	if _t > TABLITA and _una("tablita") and _arena:
		_arena.dar_vuelta_la_suya()
	if _t > TABLITA + TABLITA_DURA:
		lista = true


func _respirar_menos(delta: float) -> void:
	_fuerza = 0.0
	_en_la_pared(_puesto(), INCLINADO * _lado, delta)
	jefe.velocity = Vector3.ZERO


func _puesto() -> Vector2:
	return PUESTO * Vector2(_lado, 1.0)


## La puerta de la casa, por la ventana. Con la cara contra el vidrio, mira derecho: si agachara la cabeza lo atravesaría.
func _puerta() -> Vector3:
	return ArenaGuardia.VENTANA + Vector3(0, 4.0, -30.0) if jefe.cara != Vector3.BACK else jefe.to_global(Vector3(1.5 * _lado, 1.1, 9.0))


## Lo que se le suma al cuerpo, antes de apoyar las patas.
func _posar() -> void:
	var m := jefe.modelo
	var renguea := (1.0 - _fuerza) if _paso in ["yendo", "al_pie", "subiendo", "trepando", "llegando"] else 0.0
	var pared := sin(_sube)
	m.hundir(lerpf(_hunde + 0.16 * renguea, PEGADO.x + (PEGADO.y - PEGADO.x) * _vencido, pared))
	m.torcer("cadera", Vector3.BACK, 0.10 * renguea * _lado)
	m.torcer("pecho", Vector3.RIGHT, (0.10 * renguea - 0.10 * _hunde) * (1.0 - pared))
	m.torcer("cuello", Vector3.RIGHT, (_cuelga * 0.6 + 0.12 * renguea) * (1.0 - pared) - 0.22 * _chasquido)
	m.torcer("cabeza", Vector3.RIGHT, _cuelga * 0.4 * (1.0 - pared) - 0.20 * _chasquido)
	m.torcer("mandibula", Vector3.RIGHT, 0.10 + 0.60 * _chasquido + 0.12 * renguea)
	m.torcer("cola0", Vector3.RIGHT, -0.22)
	if _dobla > 0.0:
		m.torcer("lomo", Vector3.RIGHT, -0.22 * _dobla)
		m.torcer("pecho", Vector3.RIGHT, -0.62 * _dobla)
		m.torcer("cuello", Vector3.RIGHT, -0.50 * _dobla)
	if _suelta > 0.0:
		m.torcer("pecho", Vector3.UP, -_lado * 0.22 * _suelta)
		m.torcer("lomo", Vector3.UP, _lado * 0.30 * _suelta)


# ---- las tomas

func mira() -> Vector3:
	return jefe.global_position + Vector3.UP * 1.6


## De atrás y al costado: se lo ve irse para la ventana.
func frente() -> Vector3:
	var d := (jefe.global_position - ArenaGuardia.VENTANA) * Vector3(1, 0, 1)
	return d.normalized().rotated(Vector3.UP, 0.25 * _lado)


## Dónde va la cámara en este momento. null: la de siempre, que lo sigue.
func toma() -> Variant:
	var yo := jefe.global_position
	match _paso:
		"al_pie", "subiendo", "trepando", "resbalando", "llegando":
			var alto := clampf(yo.y, 0.0, 6.0)
			return _desde(Vector3(-6.2 * _lado, 2.6 + alto * 0.25, _pared + 13.0), Vector3(yo.x * 0.62, 2.4 + alto * 0.62, _pared + 0.5))
		"de_guardia":
			var s := smoothstep(0.0, 4.0, _t)
			return _desde(Vector3(-6.2 * _lado, 4.1, _pared + 13.0).lerp(Vector3(-4.4 * _lado, 5.0, _pared + 9.6), s), Vector3(0.2 * _lado, 6.1, _pared))
		"contesta":
			return _al_farol()
		"se_apaga":
			var cabeza := jefe.modelo.punto_cabeza(Vector3(0, 1.3, 2.6))
			return _desde(cabeza + Vector3(-3.6 * _lado, 0.5 + 0.1 * _t, 4.6 + 0.35 * _t), cabeza + Vector3(0.3 * _lado, -0.6, 0))
		"tablita":
			var t: Vector3 = ArenaGuardia.SU_TABLITA
			return _desde(t + Vector3(-4.8 + 0.25 * _t, 0.35, 1.5), t + Vector3(0, -0.05, 0))
	return null


func _desde(p: Vector3, hacia: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, p).looking_at(hacia)


## Bajito y de costado, para que se vea el papel: del lado que da al medio de la arena.
func _al_farol() -> Transform3D:
	var f := _farol.centro()
	var va := (Terrario.INTERIOR.get_center() - f) * Vector3(1, 0, 1)
	var eje := _farol.hacia() * Vector3(1, 0, 1)
	var lado := eje.cross(Vector3.UP).normalized() if eje.length() > 0.2 else Vector3.BACK
	return _desde(f + (lado if lado.dot(va) >= 0.0 else -lado) * (5.2 - 0.3 * _t) + Vector3.UP * 1.7, f + Vector3.UP * 0.25)


## Ya afuera, pegada al vidrio del lado de la puerta: de ahí se aleja.
func salida() -> Transform3D:
	return _desde(Vector3(1.8 * _lado, 5.4, _pared - 9.5), sale_mirando())


func sale_mirando() -> Vector3:
	return Vector3(0.2 * _lado, 6.0, _pared)


func desde_afuera() -> void:
	_luz.hide()
	if _arena:
		_arena.con_paredes = true


func volvio() -> void:
	sin_cortes = true
	corta = false
	_luz.hide()
	if _arena:
		_arena.con_paredes = false


func _una(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true
