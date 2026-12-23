class_name CamaraArana
extends CamaraTerrario
## Cámara que sigue a la araña. Con C se alterna con la vista de todo el terrario.
## Si queda del otro lado de un vidrio, esconde ese vidrio para que no tape.
##
## Con Q se fija en el enemigo: queda siempre detrás de la araña mirándolo a él, así que al caminar
## para los costados gira a su alrededor. Se puede fijar a cualquiera que tenga zonas golpeables.

@export var objetivo: Node3D
@export var terrario: Terrario

const VISTA_ARANA := {"centro": Vector3(0, 1.0, 0), "giro": 155.0, "altura": 26.0, "distancia": 8.5}

## Fijada: qué parte del camino hacia el enemigo se adelanta la mirada, y hasta cuánto.
const ADELANTO := 0.45
const ADELANTO_MAX := 4.0
const ALCANCE_FIJAR := 45.0
## Más cerca que esto casi no gira, para no dar latigazos si la araña le pasa por encima.
const CERCA := Vector2(0.8, 2.5)
const GIRO_MAX := 260.0
## A qué altura del enemigo mira, y dónde va la marca.
const PECHO := Vector3(0, 1.3, 0)

var siguiendo := true
## A quién mira. null = cámara libre.
var fijado: Node3D
var _vida_fijado: Vida
var _marca := Label3D.new()
var _guardada: Dictionary
var _centro_meta: Vector3
var _sacudon := 0.0


func _ready() -> void:
	_guardada = {"giro": giro, "altura": altura, "distancia": distancia, "min": distancia_min, "max": distancia_max, "centro": centro}
	_seguir()
	_centro_meta = objetivo.global_position + VISTA_ARANA.centro
	centro = _centro_meta
	arrastre = MOUSE_BUTTON_MASK_RIGHT  # el izquierdo es para atacar
	add_to_group("camara_accion")
	_armar_marca()
	super()
	make_current()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("cambiar_camara"):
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
	var antes := giro
	super(evento)
	if fijado:  # el costado lo maneja sola; el mouse sigue subiendo, bajando y acercando
		giro = antes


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


func _avisar() -> void:
	objetivo.set("fijado", fijado)
	if terrario:
		terrario.fijado = fijado
	_marca.visible = fijado != null


func _mas_cercano() -> Node3D:
	var mejor: Node3D
	var lejos := ALCANCE_FIJAR
	for zona: ZonaGolpeable in get_tree().get_nodes_in_group("objetivos"):
		if objetivo.is_ancestor_of(zona) or not zona.vida or zona.vida.actual <= 0.0:
			continue
		var d := zona.global_position.distance_to(objetivo.global_position)
		if d < lejos:
			lejos = d
			mejor = zona.vida.get_parent() as Node3D
	return mejor


func sacudir(fuerza: float) -> void:
	_sacudon = maxf(_sacudon, fuerza)


func _seguir() -> void:
	siguiendo = true
	giro = VISTA_ARANA.giro
	altura = VISTA_ARANA.altura
	distancia = VISTA_ARANA.distancia
	distancia_min = 5.0
	distancia_max = 14.0


func _process(delta: float) -> void:
	if fijado and (not is_instance_valid(fijado) or (_vida_fijado and _vida_fijado.actual <= 0.0)):
		soltar()
	_centro_meta = objetivo.global_position + VISTA_ARANA.centro if siguiendo else _guardada.centro
	if fijado:
		_centro_meta += _adelanto()
		_girar_alrededor(delta)
		_marca.global_position = fijado.global_position + PECHO
	centro = centro.lerp(_centro_meta, 1.0 - exp(-9.0 * delta))
	super(delta)
	_sacudon = _sacudon * exp(-11.0 * delta)
	h_offset = sin(Time.get_ticks_msec() * 0.071) * _sacudon
	v_offset = cos(Time.get_ticks_msec() * 0.093) * _sacudon
	if terrario:
		terrario.despejar_vista(global_position, siguiendo)


# ---- fijada

func _hacia_fijado() -> Vector3:
	return fijado.global_position + PECHO - objetivo.global_position - VISTA_ARANA.centro


## Cuánto se corre la mirada desde la araña hacia el enemigo.
func _adelanto() -> Vector3:
	return (_hacia_fijado() * ADELANTO).limit_length(ADELANTO_MAX)


## Se pone detrás de la araña, en la línea que la une con el enemigo.
func _girar_alrededor(delta: float) -> void:
	var d := _hacia_fijado()
	var falta := wrapf(rad_to_deg(atan2(-d.x, -d.z)) - giro, -180.0, 180.0)
	var paso := GIRO_MAX * smoothstep(CERCA.x, CERCA.y, Vector2(d.x, d.z).length()) * delta
	giro += clampf(falta, -paso, paso)


## Fijada se aleja lo que se adelantó la mirada, así la araña se ve del mismo tamaño que siempre.
## Si la araña está trepada, sube para verlo por encima de ella.
func _meta() -> Vector3:
	if not fijado:
		return super()
	var d := _hacia_fijado()
	var bajada := rad_to_deg(atan2(-d.y, maxf(Vector2(d.x, d.z).length(), 1.0)))
	return Vector3(giro, clampf(maxf(altura, bajada + 8.0), 3.0, 70.0), distancia + _adelanto().length())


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
