class_name Consejo
extends CanvasLayer
## Un cartel corto abajo que explica una jugada del jefe. Cada uno sale solo las primeras veces, y de a uno.

const VECES := 3

var _texto := Label.new()
var _dichos := {}


func _ready() -> void:
	layer = -1
	_texto.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 110)
	_texto.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_texto.add_theme_font_size_override("font_size", 36)
	_texto.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	_texto.add_theme_color_override("font_outline_color", Color("1b1218"))
	_texto.add_theme_constant_override("outline_size", 10)
	_texto.hide()
	add_child(_texto)


func decir(cual: String, texto: String, segundos := 2.2) -> void:
	if _texto.visible or _dichos.get(cual, 0) >= VECES:
		return
	_dichos[cual] = _dichos.get(cual, 0) + 1
	_texto.text = texto
	_texto.show()
	get_tree().create_timer(segundos, false).timeout.connect(_texto.hide)


func callar() -> void:
	_texto.hide()
