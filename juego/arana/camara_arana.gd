class_name CamaraArana
extends CamaraTerrario
## Cámara que sigue a la araña. Con C se alterna con la vista de todo el terrario.
## Si queda del otro lado de un vidrio, esconde ese vidrio para que no tape.
##
## El mouse queda atrapado (sin flecha) y moverlo gira la cámara, sin apretar nada. La pausa (Esc) lo
## suelta; si se escapa, un clic en la ventana lo vuelve a atrapar. En la vista de todo el terrario se arrastra con clic derecho.
##
## Con Q se fija en el enemigo: queda siempre detrás de la araña mirándolo a él, así que al caminar
## para los costados gira a su alrededor. Se puede fijar a cualquiera que tenga zonas golpeables.
##
## Sin fijar, el jugador elige en Opciones > Cámara entre la vista normal y la misma de cuando fija ("vista_camara").

@export var objetivo: Node3D
@export var terrario: Terrario
## Desde dónde mira al empezar, si tiene que mostrar algo.
@export var giro_inicial := 155.0
@export var altura_inicial := 26.0

const VISTA_ARANA := {"centro": Vector3(0, 1.0, 0), "giro": 155.0, "altura": 26.0, "distancia": 8.5}

## Fijada: qué parte del camino hacia el enemigo se adelanta la mirada, y hasta cuánto.
const ADELANTO := 0.45
const ADELANTO_MAX := 4.0
const ALCANCE_FIJAR := 45.0
## Más cerca que esto casi no gira, para no dar latigazos si la araña le pasa por encima.
const CERCA := Vector2(0.8, 2.5)
const GIRO_MAX := 260.0
## A qué altura del enemigo mira, y dónde va la marca. Un jefe más alto trae su propio nodo "Pecho".
const PECHO := Vector3(0, 1.3, 0)
## Contra un jefe con el "Pecho" más alto que PECHO, por cada unidad de más se aleja y sube la mirada esto,
## así entra entero en la pantalla.
const ALEJA_GRANDE := 1.5
const SUBE_GRANDE := 0.45
const SENSIBILIDAD_MOUSE := 0.2
## Cuánto se puede mirar para arriba (negativo: la cámara baja y mira hacia arriba) y para abajo.
const ALTURA_MIN := -65.0
const ALTURA_MAX := 80.0
## Mirando para arriba, la cámara se acerca a la araña y baja, en vez de chocar con el piso.
const ACERCA_DESDE := 8.0
const ACERCA_MIN := 0.75
## Más abajo que esto la cámara ya no baja: solo inclina la mirada hacia arriba.
const ORBITA_MIN := 4.0
## Las dos colgadas del techo (la araña y el que tiene fijado, no más abajo que esto): los mira desde abajo, así la araña no lo
## tapa. Con qué altura, y hasta dónde puede bajar la cámara mientras tanto.
const TECHO_CERCA := 4.0
const ALTURA_TECHO := -24.0
const ORBITA_TECHO := -45.0
## Con qué altura queda la cámara después de mostrar a un jefe.
const VISTA_PRESENTADO := 16.0
## La palanca derecha del mando: grados por segundo.
const PALANCA := Vector2(160.0, 110.0)
const MIRA_LISTA := Color("9fd6ff")
const MIRA_NO := Color("fffaf0")
## Con el mouse atrapado, la telaraña sale hacia este punto de la pantalla (el centro, un poco arriba).
## Ahí se dibuja la mira.
const MIRA := Vector2(0.5, 0.45)
## Como en los juegos del Hombre Araña: la cámara va un poco al costado (sobre el hombro), así la araña
## queda a la izquierda y la mira del centro no la tapa.
const HOMBRO := 0.9
## "Seguir a la araña": si no se toca la cámara un rato, gira sola para quedar detrás de hacia donde
## camina (si ya va más o menos para adelante); pegada a una pared, de frente a la pared. Grados por segundo.
const SIGUE_DESPUES := 0.8
const SIGUE_RAPIDEZ := 100.0
## Campo de visión: más abierto que antes, y se abre un poco más volando con la telaraña o corriendo.
const FOV_BASE := 58.0
const FOV_RAPIDA := 70.0
## Cuánto se cierra el campo de visión con el ataque cargado lleno.
const FOV_TENSION := 9.0
## Cuánto se cierra y sube para mostrar la entrada de un jefe por encima de la araña. La cámara se sigue manejando igual.
const FOV_ENCUADRE := 19.0
const SUBE_ENCUADRE := 1.5

## Al apretar la rueda para fijar es fácil que además gire un poco. Lo que gire mientras está apretada, un
## rato antes o un rato después (segundos) no aleja ni acerca la cámara.
const RUEDA_ANTES := 0.3
const RUEDA_DESPUES := 0.4
## Siguiendo a la araña, cuánto puede salir la cámara para afuera del terrario.
const AFUERA_MAX := 6.5
## Fijada, lo más lejos que se va sumando todo: la rueda, el adelanto y lo que pide un jefe grande.
const LEJOS_FIJADA := 16.5

## Mostrando a un jefe que se presenta: la cámara va detrás de la araña, baja, y mira al jefe. Cuánto queda detrás de
## ella, cuánto al costado (para que no lo tape) y a qué altura; qué parte del "Pecho" del jefe queda en el centro;
## cuánto se cierra al empezar y al final, en cuántos segundos; y cuánto tarda en volver.
const TOMA := Vector3(3.6, 3.4, 9.0)
const TOMA_MIRA := 1.1
const TOMA_CIERRA := Vector2(0.9, 1.45)
const TOMA_DURA := 5.0
const TOMA_VUELVE := 1.3
## Cuando la filman desde afuera (la muerte de un jefe, terrarios/despedida.gd): cuánto tarda en ir hasta esa toma.
const FILMA_ENTRA := 1.5

## Cada cuánto busca al enemigo más grande de la pelea, para la vista libre (segundos).
const CADA_GRANDE := 0.5
## La vista libre sube la mirada como si el enemigo fijado estuviera a esta distancia.
const LEJOS_DE_PELEA := 12.0
## Con la araña vencida: hasta dónde se acerca, y entre qué alturas la mira.
const CAIDA_DISTANCIA := 6.0
const CAIDA_ALTURA := Vector2(24.0, 40.0)

## Un lugar cerrado del que la cámara no puede salir (la panza del sapo): recibe dónde iría y devuelve dónde puede estar.
static var encierro: Callable

var _bajo_techo := 0.0
var siguiendo := true
## A quién mira. null = cámara libre.
var fijado: Node3D
var _vida_fijado: Vida
var _marca := Label3D.new()
var _guardada: Dictionary
var _centro_meta: Vector3
## La pone el ataque cargado: de 0 a 1 se cierra sobre la araña; al soltar, negativa, se abre de golpe.
var tension := 0.0
var _tension := 0.0
## De 0 a 1, la pone la entrada del jefe.
var encuadre := 0.0
var _encuadre := 0.0
var _presentado: Node3D     # el jefe que se está presentando
var _toma := 0.0            # de 0 a 1: cuánto manda la toma que lo muestra
var _toma_lleva := 0.0
var _toma_desde: Transform3D
var _filmando := false      # la toma la mueve otro, con filmar()
var _toma_vuelve := TOMA_VUELVE
var _filma_entra := FILMA_ENTRA
var _sacudon := 0.0
var _mira := Control.new()
var _sin_tocar := 0.0
var _reloj := 0.0
var _rueda_apretada := false
var _rueda_soltada := -10.0
var _giro_rueda := -10.0          # cuándo giró por última vez
var _distancia_antes := 0.0       # la que había antes de ese giro
var _mira_color := MIRA_NO
## Cada cuánto se fija si la telaraña llega: son varios rayos, y a 20 veces por segundo ya se ve instantáneo.
const CADA_MIRA := 0.05
var _falta_mira := 0.0
## La vista libre que eligió el jugador, ya suavizada: cuánto se adelanta la mirada, y cuánto pide el enemigo más grande.
var _adelanto_libre := 0.0
var _grande_libre := 0.0
var _mas_grande := 0.0
var _falta_grande := 0.0


func _ready() -> void:
	_guardada = {"giro": giro, "altura": altura, "distancia": distancia, "min": distancia_min, "max": distancia_max, "centro": centro}
	_seguir()
	giro = giro_inicial
	altura = altura_inicial
	_centro_meta = objetivo.global_position + VISTA_ARANA.centro
	centro = _centro_meta
	arrastre = MOUSE_BUTTON_MASK_RIGHT  # el izquierdo es para atacar
	add_to_group("camara_accion")
	_armar_marca()
	_armar_mira()
	_atrapar(true)
	super()
	_pasar_vista_libre(INF)
	_ubicar()
	make_current()


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed and siguiendo and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
			and evento.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_atrapar(true)
	if _presentado or _filmando:  # hasta que termine de presentarse, la cámara es de él
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not fijado:  # fijada, el costado lo maneja sola; el mouse sigue subiendo y bajando
			giro -= evento.relative.x * SENSIBILIDAD_MOUSE * Ajustes.valor("sensibilidad_mouse")
		altura = clampf(altura + evento.relative.y * SENSIBILIDAD_MOUSE * Ajustes.valor("sensibilidad_mouse"), ALTURA_MIN, ALTURA_MAX)
		_sin_tocar = 0.0
		_al_instante()
		return
	if evento is InputEventMouseButton and _rueda(evento):
		return
	if evento.is_action_pressed("cambiar_camara"):
		_atrapar(not siguiendo)
		if siguiendo:
			soltar()
			siguiendo = false
			giro = _guardada.giro
			altura = _guardada.altura
			distancia = _guardada.distancia
			distancia_min = _guardada.min
			distancia_max = _guardada.max
		else:
			_seguir()
		return
	if evento.is_action_pressed("fijar"):
		if fijado:
			soltar()
		else:
			fijar(_mas_cercano())
		return
	if evento is InputEventMouseMotion and evento.button_mask & arrastre:  # sin atrapar: arrastrando
		if not fijado:
			giro -= evento.relative.x * SENSIBILIDAD
		altura = clampf(altura + evento.relative.y * SENSIBILIDAD, ALTURA_MIN, ALTURA_MAX)
		return
	var antes := giro
	super(evento)
	if fijado:  # el costado lo maneja sola; el mouse sigue subiendo, bajando y acercando
		giro = antes


## Lleva la cuenta de la rueda. Devuelve si este giro hay que ignorarlo, porque vino con el apretón.
func _rueda(evento: InputEventMouseButton) -> bool:
	if evento.button_index == MOUSE_BUTTON_MIDDLE:
		if evento.pressed and _reloj - _giro_rueda < RUEDA_ANTES:
			distancia = _distancia_antes
		if not evento.pressed:
			_rueda_soltada = _reloj
		_rueda_apretada = evento.pressed
	elif evento.pressed and evento.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if _rueda_apretada or _reloj - _rueda_soltada < RUEDA_DESPUES:
			return true
		if _reloj - _giro_rueda >= RUEDA_ANTES:
			_distancia_antes = distancia
		_giro_rueda = _reloj
	return false


## Deja la cámara y la araña mirando a este enemigo.
func fijar(enemigo: Node3D) -> void:
	if not enemigo:
		return
	soltar()
	if not siguiendo:
		_seguir()
	fijado = enemigo
	_vida_fijado = enemigo.get_node_or_null("Vida") as Vida
	_avisar()


func soltar() -> void:
	fijado = null
	_vida_fijado = null
	# descuenta las vueltas enteras que dio alrededor
	var vueltas := roundf(giro / 360.0) * 360.0
	giro -= vueltas
	_actual.x -= vueltas
	_avisar()


## La araña quedó sin vida: suelta al enemigo y se le acerca, sin dejar de ver a quien la venció.
func despedir() -> void:
	if fijado:
		soltar()
	if siguiendo:
		distancia = minf(distancia, CAIDA_DISTANCIA)
		altura = clampf(altura, CAIDA_ALTURA.x, CAIDA_ALTURA.y)


func _avisar() -> void:
	objetivo.set("fijado", fijado)
	if terrario:
		terrario.fijado = fijado
	_marca.visible = fijado != null


## Un enemigo que no se deja ver (el gekko camuflado) se suelta solo, y no se lo puede fijar.
func _escondido(enemigo: Node) -> bool:
	return enemigo.has_method("se_esconde") and enemigo.se_esconde()


func _mas_cercano() -> Node3D:
	var mejor: Node3D
	var lejos := ALCANCE_FIJAR
	for zona: ZonaGolpeable in get_tree().get_nodes_in_group("objetivos"):
		if objetivo.is_ancestor_of(zona) or not zona.vida or zona.vida.actual <= 0.0:
			continue
		if _escondido(zona.vida.get_parent()):
			continue
		var d := zona.global_position.distance_to(objetivo.global_position)
		if d < lejos:
			lejos = d
			mejor = zona.vida.get_parent() as Node3D
	return mejor


## Muestra a un jefe mientras se presenta. null: terminó, y la cámara vuelve detrás de la araña, mirando para su lado.
func presentar(quien: Node3D) -> void:
	_presentado = quien
	encuadre = TOMA_CIERRA.x if quien else 0.0
	_sin_tocar = 0.0
	if not quien:
		return
	if not siguiendo:
		_seguir()
	soltar()
	_toma = 1.0
	_toma_lleva = 0.0
	altura = VISTA_PRESENTADO
	_mirar_presentado()
	_actual = Vector3(giro, altura, distancia)
	centro = objetivo.global_position + VISTA_ARANA.centro
	_encuadre = encuadre
	fov = FOV_BASE - FOV_ENCUADRE * encuadre
	_pasar_toma(0.0)
	_ubicar()  # ya mismo: que no se vea ni un cuadro mirando para otro lado


## Por debajo, la cámara de siempre lo sigue teniendo de frente: así al volver no pega un giro.
func _mirar_presentado() -> void:
	var d := _presentado.global_position - objetivo.global_position
	if Vector2(d.x, d.z).length() > CERCA.x:
		giro += wrapf(rad_to_deg(atan2(-d.x, -d.z)) - giro, -180.0, 180.0)


## Otro maneja la cámara: la llama en cada cuadro con el lugar y cuánto se cierra (0 es lo normal). Va hasta ahí de a poco.
func filmar(desde: Transform3D, cierra: float, tarda := FILMA_ENTRA) -> void:
	_filma_entra = tarda
	if not _filmando:
		_filmando = true
		if not siguiendo:
			_seguir()
		soltar()
	_toma_desde = desde
	encuadre = cierra


## Pasa de una a esa toma, como un corte de cine: cuando yendo de a poco atravesaría al jefe.
func cortar_a_la_toma() -> void:
	_toma = 1.0
	_encuadre = encuadre
	fov = FOV_BASE - FOV_ENCUADRE * encuadre


## Vuelve con la araña en esos segundos, mirando para donde quedó.
func dejar_de_filmar(tarda: float) -> void:
	_filmando = false
	_toma_vuelve = tarda
	encuadre = 0.0
	_sin_tocar = 0.0


func _pasar_toma(delta: float) -> void:
	if _filmando:
		_toma = move_toward(_toma, 1.0, delta / _filma_entra)
		return
	if _presentado and not is_instance_valid(_presentado):
		presentar(null)
	if not _presentado:
		_toma = move_toward(_toma, 0.0, delta / _toma_vuelve)
		if _toma <= 0.0:
			_toma_vuelve = TOMA_VUELVE
		return
	_toma_lleva += delta
	encuadre = lerpf(TOMA_CIERRA.x, TOMA_CIERRA.y, smoothstep(0.0, TOMA_DURA, _toma_lleva))
	_mirar_presentado()
	var pecho := _presentado.get_node_or_null("Pecho") as Node3D
	var mira := _presentado.global_position + (pecho.position if pecho else PECHO) * TOMA_MIRA
	var atras := Basis(Vector3.UP, deg_to_rad(giro))
	_toma_desde.origin = objetivo.global_position + atras * TOMA
	_toma_desde = _toma_desde.looking_at(mira)


func sacudir(fuerza: float) -> void:
	_sacudon = maxf(_sacudon, fuerza)


## La araña cambió de lugar de golpe: la cámara también, sin recorrer el camino.
func plantar() -> void:
	centro = objetivo.global_position + VISTA_ARANA.centro
	if fijado:
		var d := _hacia_fijado()
		giro = rad_to_deg(atan2(-d.x, -d.z))
		centro += _adelanto()
	_actual = _meta()
	_ubicar()


func _seguir() -> void:
	siguiendo = true
	giro = VISTA_ARANA.giro
	altura = VISTA_ARANA.altura
	distancia = VISTA_ARANA.distancia
	distancia_min = 5.0
	distancia_max = 14.0


func _process(delta: float) -> void:
	var palanca := Input.get_vector("mirar_izquierda", "mirar_derecha", "mirar_arriba", "mirar_abajo")
	_sin_tocar += delta
	_reloj += delta
	_seguir_sola(delta)
	_pasar_toma(delta)
	if siguiendo and not _presentado and not _filmando and palanca != Vector2.ZERO:
		_sin_tocar = 0.0
		if not fijado:
			giro -= palanca.x * PALANCA.x * Ajustes.valor("sensibilidad_mando") * delta
		altura = clampf(altura + palanca.y * PALANCA.y * Ajustes.valor("sensibilidad_mando") * delta, ALTURA_MIN, ALTURA_MAX)
		_al_instante()
	_mira.visible = siguiendo and not _presentado and not _filmando and not _vencida()
	_falta_mira -= delta
	if _falta_mira <= 0.0:
		_falta_mira = CADA_MIRA
		_revisar_mira()
	if fijado and (not is_instance_valid(fijado) or (_vida_fijado and _vida_fijado.actual <= 0.0) or _escondido(fijado)):
		soltar()
	_centro_meta = objetivo.global_position + VISTA_ARANA.centro if siguiendo else _guardada.centro
	if fijado:
		_centro_meta += _adelanto() + Vector3.UP * SUBE_GRANDE * _grandote()
		_girar_alrededor(delta)
		_marca.global_position = _pecho()
	if siguiendo:
		_centro_meta.y += SUBE_ENCUADRE * encuadre
	centro = centro.lerp(_centro_meta, 1.0 - exp(-9.0 * delta))
	_pasar_vista_libre(delta)
	_bajo_techo = move_toward(_bajo_techo, float(_pelean_en_el_techo()), 3.0 * delta)
	super(delta)
	_sacudon = _sacudon * exp(-11.0 * delta)
	fov += (_tension - tension) * FOV_TENSION * (1.0 - exp(-9.0 * delta))
	_tension = lerpf(_tension, tension, 1.0 - exp(-9.0 * delta))
	fov += (_encuadre - encuadre) * FOV_ENCUADRE * (1.0 - exp(-4.0 * delta))
	_encuadre = lerpf(_encuadre, encuadre, 1.0 - exp(-4.0 * delta))
	h_offset = sin(Time.get_ticks_msec() * 0.071) * _sacudon
	v_offset = cos(Time.get_ticks_msec() * 0.093) * _sacudon
	if terrario:
		terrario.despejar_vista(global_position, siguiendo)


# ---- la vista libre, a gusto del jugador

## Sin fijar, lleva la mirada para adelante y la aleja como si hubiera un enemigo fijado enfrente, según "vista_camara".
func _pasar_vista_libre(delta: float) -> void:
	var cuanto := Ajustes.valor("vista_camara") if siguiendo and not fijado and not _vencida() else 0.0
	_falta_grande -= delta
	if cuanto > 0.0 and _falta_grande <= 0.0:
		_falta_grande = CADA_GRANDE
		_mas_grande = _grandote_cerca()
	var suave := 1.0 - exp(-9.0 * delta)
	_adelanto_libre = lerpf(_adelanto_libre, _lugar_adelante(ADELANTO_MAX * cuanto), suave)
	_grande_libre = lerpf(_grande_libre, _mas_grande * cuanto, suave)


func _vencida() -> bool:
	var suya := objetivo.get_node_or_null("Vida") as Vida
	return suya and suya.actual <= 0.0


## Lo más que se puede adelantar la mirada, hasta "cuanto", sin pasar del otro lado de una pared del terrario.
func _lugar_adelante(cuanto: float) -> float:
	var desde := terrario.to_local(centro) if terrario else centro
	if not Terrario.INTERIOR.has_point(desde):  # en otro lado, como el estómago del sapo
		return 0.0
	return _hasta_el_borde(Terrario.INTERIOR, desde, _adelante(), cuanto)


## Para dónde mira la cámara, sin contar si mira para arriba o para abajo.
func _adelante() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(_actual.x))


## Cuánto sube la mirada: lo mismo que fijada, donde se adelanta hacia el pecho del enemigo y no derecho para adelante.
func _sube_libre() -> float:
	var hacia_el_pecho := _adelanto_libre * (PECHO.y - VISTA_ARANA.centro.y) + ADELANTO_MAX * _grande_libre
	return hacia_el_pecho / LEJOS_DE_PELEA + SUBE_GRANDE * _grande_libre


func _grandote_cerca() -> float:
	var mayor := 0.0
	for zona: ZonaGolpeable in get_tree().get_nodes_in_group("objetivos"):
		if objetivo.is_ancestor_of(zona) or not zona.vida or zona.vida.actual <= 0.0:
			continue
		if zona.global_position.distance_to(objetivo.global_position) < ALCANCE_FIJAR:
			mayor = maxf(mayor, _grandote(zona.vida.get_parent() as Node3D))
	return mayor


## Con el juego en pausa, muestra cómo queda la vista libre elegida, aunque haya un enemigo fijado o se esté viendo
## el terrario de lejos. No cambia nada de eso: al seguir jugando, la cámara vuelve sola a donde estaba.
func mostrar_vista(delta: float) -> void:
	var antes := [siguiendo, fijado, _toma]
	var meta := Vector3(giro, altura, distancia) if siguiendo else Vector3(VISTA_ARANA.giro, VISTA_ARANA.altura, VISTA_ARANA.distancia)
	siguiendo = true
	fijado = null
	_toma = 0.0
	centro = centro.lerp(objetivo.global_position + VISTA_ARANA.centro, 1.0 - exp(-9.0 * delta))
	_actual = _actual.lerp(meta, 1.0 - exp(-SUAVIDAD * delta))
	_pasar_vista_libre(delta)
	_ubicar()
	if terrario:
		terrario.despejar_vista(global_position, true)
	siguiendo = antes[0]
	fijado = antes[1]
	_toma = antes[2]


# ---- fijada

func _pecho() -> Vector3:
	var propio := fijado.get_node_or_null("Pecho") as Node3D
	return propio.global_position if propio else fijado.global_position + PECHO


## Cuánto más alto que un enemigo común es el que está fijado.
func _grandote(quien := fijado) -> float:
	var propio := quien.get_node_or_null("Pecho") as Node3D
	return maxf(propio.position.y - PECHO.y, 0.0) if propio else 0.0


func _hacia_fijado() -> Vector3:
	return _pecho() - objetivo.global_position - VISTA_ARANA.centro


## Cuánto se corre la mirada desde la araña hacia el enemigo.
func _adelanto() -> Vector3:
	return (_hacia_fijado() * ADELANTO).limit_length(ADELANTO_MAX)


## Se pone detrás de la araña, en la línea que la une con el enemigo.
func _girar_alrededor(delta: float) -> void:
	var d := _hacia_fijado()
	var falta := wrapf(rad_to_deg(atan2(-d.x, -d.z)) - giro, -180.0, 180.0)
	var paso := GIRO_MAX * smoothstep(CERCA.x, CERCA.y, Vector2(d.x, d.z).length()) * delta
	giro += clampf(falta, -paso, paso)


func _lejos_fijada() -> float:
	return minf(distancia + _adelanto().length() + ALEJA_GRANDE * _grandote(), LEJOS_FIJADA)


## Fijada se aleja lo que se adelantó la mirada, así la araña se ve del mismo tamaño que siempre.
## Si la araña está trepada, sube para verlo por encima de ella.
func _meta() -> Vector3:
	if not fijado:
		return super()
	if altura < ORBITA_MIN:  # fijada también se puede mirar para arriba, para apuntar la telaraña
		return Vector3(giro, altura, _lejos_fijada())
	var d := _hacia_fijado()
	if _pelean_en_el_techo():
		return Vector3(giro, ALTURA_TECHO, _lejos_fijada())
	var bajada := rad_to_deg(atan2(-d.y, maxf(Vector2(d.x, d.z).length(), 1.0)))
	return Vector3(giro, clampf(maxf(altura, bajada + 8.0), 3.0, 70.0), _lejos_fijada())


func _pelean_en_el_techo() -> bool:
	var arana := objetivo as Arana
	return is_instance_valid(fijado) and arana and arana.pegada and arana.lugar_colgada().basis.y.y < -0.5 \
			and _hacia_fijado().y > -TECHO_CERCA


## Para abajo gira alrededor de la araña. Para arriba la cámara se queda atrás, baja casi al piso y se
## acerca un poco, y lo que falta lo inclina mirando hacia arriba: así se apunta al techo sin meterse
## adentro de la araña ni del piso.
func _ubicar() -> void:
	var g := deg_to_rad(_actual.x)
	var orbita := maxf(_actual.y, lerpf(ORBITA_MIN, ORBITA_TECHO, _bajo_techo))
	var a := deg_to_rad(orbita)
	var mirado := centro + _adelante() * _adelanto_libre + Vector3.UP * _sube_libre()
	var lejos := minf(_actual.z + _adelanto_libre + ALEJA_GRANDE * _grande_libre, maxf(_actual.z, LEJOS_FIJADA))
	if _actual.y < ACERCA_DESDE:
		lejos *= lerpf(1.0, ACERCA_MIN, smoothstep(ACERCA_DESDE, ALTURA_MIN, _actual.y))
	var dir := Vector3(sin(g) * cos(a), sin(a), cos(g) * cos(a))
	if siguiendo:
		lejos = _sin_irse(mirado, dir, lejos)
	var piso := _piso_bajo(mirado) + 0.5
	position = mirado + dir * lejos
	position.y = maxf(position.y, piso)
	if encierro.is_valid():
		position = encierro.call(position)
	look_at(mirado)
	if orbita > _actual.y:
		rotate_object_local(Vector3.RIGHT, deg_to_rad(orbita - _actual.y))
	if siguiendo:
		position += global_basis.x * HOMBRO
		if encierro.is_valid():
			position = encierro.call(position)
	if _toma > 0.0:
		global_transform = global_transform.interpolate_with(_toma_desde, smoothstep(0.0, 1.0, _toma))


## Hasta dónde puede ir la cámara para ese lado sin salir demasiado del terrario.
func _sin_irse(mirado: Vector3, dir: Vector3, lejos: float) -> float:
	if encierro.is_valid():
		return lejos
	var zona := Terrario.INTERIOR.grow(AFUERA_MAX)
	var desde := terrario.to_local(mirado) if terrario else mirado
	if not zona.has_point(desde):
		return lejos
	return _hasta_el_borde(zona, desde, dir, lejos)


func _hasta_el_borde(zona: AABB, desde: Vector3, dir: Vector3, lejos: float) -> float:
	for i in 3:
		if absf(dir[i]) > 0.001:
			var borde := zona.end[i] if dir[i] > 0.0 else zona.position[i]
			lejos = minf(lejos, (borde - desde[i]) / dir[i])
	return lejos


## Gira sola detrás de la araña cuando no se toca la cámara, y abre el campo de visión con la velocidad.
func _seguir_sola(delta: float) -> void:
	var arana := objetivo as Arana
	var cierra := _tension * FOV_TENSION + _encuadre * FOV_ENCUADRE
	if not arana or not siguiendo:
		fov = lerpf(fov, FOV_BASE - cierra, 1.0 - exp(-4.0 * delta))
		return
	var v := arana.get_real_velocity()
	var rapida := v.length() > 7.0 and not arana.pegada
	fov = lerpf(fov, (FOV_RAPIDA if rapida else FOV_BASE) - cierra, 1.0 - exp(-4.0 * delta))
	if fijado or _presentado or _filmando or _sin_tocar < SIGUE_DESPUES:
		return
	var hacia := Vector3.ZERO
	if arana.pegada and absf(arana._normal_pared.y) < 0.5:
		hacia = arana._normal_pared  # pegada a la pared: la cámara de este lado, mirando la pared
	elif Vector2(v.x, v.z).length() > 1.5:
		hacia = -Vector3(v.x, 0, v.z)  # detrás de hacia donde va
	if hacia == Vector3.ZERO:
		return
	var meta := rad_to_deg(atan2(hacia.x, hacia.z))
	var falta := wrapf(meta - giro, -180.0, 180.0)
	if not arana.pegada and absf(falta) > 70.0:
		return  # caminando de costado o hacia la cámara no la da vuelta: solo corrige de a poco
	var paso := SIGUE_RAPIDEZ * delta * smoothstep(SIGUE_DESPUES, SIGUE_DESPUES + 0.6, _sin_tocar)
	giro += clampf(falta, -paso, paso)


func _piso_bajo(punto: Vector3) -> float:
	if not is_inside_tree():
		return -INF
	var q := PhysicsRayQueryParameters3D.create(punto, punto + Vector3.DOWN * 30.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else -INF


## La mira se pinta de celeste cuando una telaraña tirada ahora engancharía en algo y hay seda.
func _revisar_mira() -> void:
	var color := MIRA_NO
	var arana := objetivo as Arana
	if _mira.visible and arana and arana.seda.alcanza(SedaArana.TELARANA) and arana.mira_engancha():
		color = MIRA_LISTA
	if color != _mira_color:
		_mira_color = color
		_mira.queue_redraw()


## Girar con el mouse o la palanca responde en el acto, sin el suavizado de los movimientos solos.
func _al_instante() -> void:
	if not fijado:
		_actual.x = giro
	if not fijado or altura < ORBITA_MIN:
		_actual.y = altura


func _atrapar(si: bool) -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if si else Input.MOUSE_MODE_VISIBLE



## Un circulito de tinta y papel donde apunta la telaraña.
func _armar_mira() -> void:
	var capa := CanvasLayer.new()
	_mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mira.draw.connect(func() -> void:
		var donde := _mira.get_viewport_rect().size * MIRA
		var radio := 7.0 if _mira_color == MIRA_LISTA else 5.0
		_mira.draw_arc(donde, radio, 0.0, TAU, 20, Color("1b1218"), 4.0, true)
		_mira.draw_arc(donde, radio, 0.0, TAU, 20, _mira_color, 1.8, true))
	get_viewport().size_changed.connect(_mira.queue_redraw)
	capa.add_child(_mira)
	add_child(capa)


func _armar_marca() -> void:
	_marca.text = "◆"
	_marca.font_size = 40
	_marca.outline_size = 14
	_marca.modulate = Color("fffaf0")
	_marca.outline_modulate = Color("1b1218")
	_marca.pixel_size = 0.0009
	_marca.fixed_size = true
	_marca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marca.no_depth_test = true
	_marca.render_priority = 10
	_marca.outline_render_priority = 9
	_marca.top_level = true
	_marca.hide()
	add_child(_marca)
