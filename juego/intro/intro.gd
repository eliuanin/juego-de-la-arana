extends Control
## La historia del comienzo, en láminas. Es lo primero que se ve al abrir el juego; después entra al terrario.
## Clic, Espacio, Enter o A pasan de hoja. Esc (o Menú en el mando) la saltea entera.

const LAMINAS: Array[Texture2D] = [
	preload("res://intro/intro1.jpg"),
	preload("res://intro/intro2.jpg"),
	preload("res://intro/intro3.jpg"),
	preload("res://intro/intro4.jpg"),
]
const DESPUES := "res://terrarios/casa.tscn"
## Lo que tarda en pintarse una hoja, en segundos.
const PINTAR := 1.8
## Cuánto se acerca la lámina mientras se la mira.
const ACERCAR := 0.035

var hoja := -1
var saliendo := false

var _lamina := TextureRect.new()
var _telon := ColorRect.new()
var _material := ShaderMaterial.new()
var _pintar: Tween
var _acercar: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	_material.shader = preload("res://intro/pintado.gdshader")
	_lamina.material = _material
	_lamina.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lamina.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lamina.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lamina)
	var ayuda := Label.new()
	ayuda.text = "Clic o Espacio: seguir      Esc: saltear"
	ayuda.add_theme_font_size_override("font_size", 14)
	ayuda.add_theme_color_override("font_color", Color(0.1, 0.08, 0.07, 0.55))
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	add_child(ayuda)
	_telon.color = Color(0, 0, 0, 0)
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_telon)
	seguir()


func _input(evento: InputEvent) -> void:
	if evento.is_echo() or not evento.is_pressed():
		return
	if evento.is_action("ui_cancel") or evento.is_action("pausa"):
		salir()
	elif evento.is_action("ui_accept") or (evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT):
		seguir()
	else:
		return
	get_viewport().set_input_as_handled()


## Si la hoja todavía se está pintando, la completa; si no, pasa a la siguiente.
func seguir() -> void:
	if saliendo:
		return
	if _pintar and _pintar.is_running():
		_pintar.kill()
		_avance(1.0)
		return
	if hoja + 1 >= LAMINAS.size():
		salir()
		return
	hoja += 1
	_lamina.texture = LAMINAS[hoja]
	_avance(0.0)
	_pintar = create_tween()
	_pintar.tween_method(_avance, 0.0, 1.0, PINTAR)
	if _acercar:
		_acercar.kill()
	_lamina.pivot_offset = get_viewport_rect().size / 2.0
	_lamina.scale = Vector2.ONE
	_acercar = create_tween()
	_acercar.tween_property(_lamina, "scale", Vector2.ONE * (1.0 + ACERCAR), 12.0)


func salir() -> void:
	if saliendo:
		return
	saliendo = true
	var fundido := create_tween()
	fundido.tween_property(_telon, "color:a", 1.0, 0.6)
	fundido.tween_callback(get_tree().change_scene_to_file.bind(DESPUES))


func _avance(valor: float) -> void:
	_material.set_shader_parameter("avance", valor)
