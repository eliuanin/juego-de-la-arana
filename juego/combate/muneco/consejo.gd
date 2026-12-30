class_name ConsejoMuneco
extends CanvasLayer
## Lo que dice el muñeco cuando la araña se le acerca: con qué se hace el parry y qué no se puede desviar.
## Es un globo sobre su cabeza, del mismo tamaño se mire de cerca o de lejos.
## Lo dice una sola vez por visita: al volver a entrar al terrario la escena es nueva y lo repite.

## Desde qué distancia habla, y a cuál se calla (más lejos, para que no parpadee en el borde).
const HABLA := 6.0
const CALLA := 7.0
## Cuántos segundos queda el globo antes de irse solo.
const DURA := 5.0
## De dónde sale el globo: apenas arriba de los mechones de la cabeza.
const BOCA := Vector3(0, 2.75, 0)
const APARECE := 0.18
const PUNTA := 14.0
## Lo que se deja libre contra los bordes de la pantalla.
const MARGEN := 12.0
## El rincón de arriba a la izquierda, donde están la vida, las barras y las moscas: el globo no se mete ahí.
const BARRAS := Vector2(460, 205)
const ROJO := "ff6a5c"
const DORADO := "ffe45c"

var hablando := false
var _dicho := false
var _queda := 0.0
var _globo := PanelContainer.new()
var _texto := RichTextLabel.new()
var _tecla := ""
var _punta_x := 0.0

@onready var muneco: Node3D = get_parent()


func _ready() -> void:
	layer = 0  # debajo de las barras y de la pausa
	process_priority = 100  # después de la cámara, si no el globo tiembla
	var caja := StyleBoxFlat.new()
	caja.bg_color = EstiloMenu.LACA
	caja.border_color = Color(EstiloMenu.ORO, 0.8)
	caja.set_border_width_all(2)
	caja.set_corner_radius_all(6)
	caja.set_content_margin_all(12)
	caja.content_margin_left = 20
	caja.content_margin_right = 20
	_globo.add_theme_stylebox_override("panel", caja)
	_globo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_globo.modulate.a = 0.0
	_globo.hide()
	_globo.draw.connect(_dibujar_punta)
	_texto.bbcode_enabled = true
	_texto.fit_content = true
	_texto.autowrap_mode = TextServer.AUTOWRAP_OFF
	_texto.scroll_active = false
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.add_theme_font_override("normal_font", Trazo.LETRA)
	_texto.add_theme_font_size_override("normal_font_size", 24)
	_texto.add_theme_color_override("default_color", Trazo.PAPEL)
	_texto.add_theme_constant_override("line_separation", 6)
	_globo.add_child(_texto)
	add_child(_globo)


func _process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	var lejos := arana.global_position.distance_to(muneco.global_position) if arana else INF
	if not _dicho and lejos < HABLA:
		_dicho = true
		_queda = DURA
	# si se aleja antes de tiempo, también se termina
	_queda = maxf(_queda - delta, 0.0) if lejos < CALLA else 0.0
	hablando = _queda > 0.0
	_globo.modulate.a = move_toward(_globo.modulate.a, 1.0 if hablando else 0.0, delta / APARECE)
	var camara := get_viewport().get_camera_3d()
	var boca := muneco.to_global(BOCA)
	_globo.visible = _globo.modulate.a > 0.0 and camara != null and not camara.is_position_behind(boca)
	if not _globo.visible:
		return
	if arana:
		_escribir(Ajustes.nombre_control(Ajustes.control("desviar", arana.con_mando())))
	_ubicar(camara.unproject_position(boca))


## La tecla sale de Controles: si el jugador la cambió, o agarró el mando, dice la que va.
func _escribir(tecla: String) -> void:
	if tecla == _tecla:
		return
	_tecla = tecla
	_texto.text = "[center]Con [color=#%s]%s[/color] hacés parry, justo antes de que te pegue.\nLos ataques [color=#%s]rojos[/color] no se pueden desviar: esquivalos justo a tiempo y quedan abiertos.[/center]" % [DORADO, tecla, ROJO]
	_globo.reset_size()


func _ubicar(boca: Vector2) -> void:
	var libre := get_viewport().get_visible_rect().size - _globo.size - Vector2.ONE * MARGEN
	var lugar := boca - Vector2(_globo.size.x * 0.5, _globo.size.y + PUNTA)
	lugar.y = clampf(lugar.y, MARGEN, maxf(libre.y, MARGEN))
	# a la altura de las barras se corre a la derecha, de a poco para que no salte
	var desde := lerpf(BARRAS.x, MARGEN, smoothstep(BARRAS.y, BARRAS.y + 80.0, lugar.y))
	lugar.x = clampf(lugar.x, desde, maxf(libre.x, desde))
	_globo.position = lugar.round()
	var x := clampf(boca.x - _globo.position.x, PUNTA * 2.0, _globo.size.x - PUNTA * 2.0)
	if not is_equal_approx(x, _punta_x):
		_punta_x = x
		_globo.queue_redraw()


## El pico del globo, que señala al muñeco.
func _dibujar_punta() -> void:
	var y := _globo.size.y
	var pico := PackedVector2Array([Vector2(_punta_x - PUNTA, y - 2), Vector2(_punta_x, y + PUNTA - 2), Vector2(_punta_x + PUNTA, y - 2)])
	_globo.draw_colored_polygon(pico, Color(EstiloMenu.LACA, 1.0))
	_globo.draw_polyline(pico, EstiloMenu.ORO, 2.0, true)
