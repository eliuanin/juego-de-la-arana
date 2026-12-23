extends Node3D
## Una pelea contra un jefe: muestra las dos vidas y cómo terminó. R empieza de nuevo; la pausa (Esc o Menú) también tiene Reiniciar.

const TINTA := Color("1b1218")

## El jefe: cualquier nodo con una "vida".
@export var jefe: Node3D
@export var nombre := "Escorpión"

@onready var arana: Arana = $Arana
@onready var texto: Label = $Textos/Vida

var cartel := Label.new()
var _barras := {}   # vida -> barra


func _ready() -> void:
	texto.text = "G: comer una mosca (cura)   R: empezar de nuevo   Esc o Menú: pausa"
	texto.position = Vector2(24, 62)
	texto.add_theme_font_size_override("font_size", 16)
	_barra(arana.vida, "Araña", Color("5fbf6a"), 0.0, 24.0, 344.0)
	_barra(jefe.vida, nombre, Color("e0563f"), 1.0, -544.0, -24.0)
	cartel.set_anchors_preset(Control.PRESET_FULL_RECT)
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra(cartel, 64)
	cartel.hide()
	$Textos.add_child(cartel)
	arana.vida.agotada.connect(_terminar.bind("TE VENCIÓ EL " + nombre.to_upper()))
	jefe.vida.agotada.connect(_terminar.bind("¡VENCISTE AL %s!" % nombre.to_upper()))


func _process(_delta: float) -> void:
	for v: Vida in _barras:
		_barras[v].value = v.actual
		_barras[v].get_node("Numero").text = "%s  %d / %d" % [_barras[v].name, ceili(v.actual), v.maxima]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("reiniciar"):
		get_tree().reload_current_scene()


func _terminar(mensaje: String) -> void:
	if cartel.visible:
		return
	cartel.text = mensaje + "\nR: empezar de nuevo"
	cartel.show()
	# después de que se oiga cómo cae el vencido
	create_tween().tween_callback(Sonidos.tocar.bind(self, "derrota" if arana.vida.actual <= 0.0 else "victoria")).set_delay(1.2)
	if arana.vida.actual <= 0.0:  # vencida: no responde más
		arana.controlada = false
		arana.direccion = Vector2.ZERO


func _barra(vida: Vida, nombre: String, color: Color, ancla: float, izquierda: float, derecha: float) -> void:
	var b := ProgressBar.new()
	b.name = nombre
	b.show_percentage = false
	b.max_value = vida.maxima
	b.step = 0.1
	b.anchor_left = ancla
	b.anchor_right = ancla
	b.offset_left = izquierda
	b.offset_right = derecha
	b.offset_top = 20
	b.offset_bottom = 52
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for parte: Array in [["background", Color(TINTA, 0.75)], ["fill", color]]:
		var e := StyleBoxFlat.new()
		e.bg_color = parte[1]
		e.border_color = TINTA
		e.set_border_width_all(3)
		e.set_corner_radius_all(4)
		b.add_theme_stylebox_override(parte[0], e)
	var n := Label.new()
	n.name = "Numero"
	n.set_anchors_preset(Control.PRESET_FULL_RECT)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_letra(n, 18)
	b.add_child(n)
	$Textos.add_child(b)
	_barras[vida] = b


func _letra(l: Label, tamano: int) -> void:
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	l.add_theme_color_override("font_outline_color", TINTA)
	l.add_theme_constant_override("outline_size", 8)
