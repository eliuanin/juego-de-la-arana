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
## Lo que tarda una hoja en caer sobre la anterior, en segundos.
const PASAR := 0.9
## Cuánto se acerca la hoja mientras se la mira.
const ACERCAR := 0.03
## La hoja no llena la pantalla: alrededor se ve la mesa y las hojas de abajo.
const MARGEN := 0.87
## El borde de papel de cada hoja, en píxeles.
const BORDE := 14.0
## Cómo queda torcida cada una al apoyarse, en grados.
const GIROS: Array[float] = [-1.6, 1.3, -0.9, 0.0]

var hoja := -1
var saliendo := false

var _hojas := Control.new()
var _telon := ColorRect.new()
var _pasar: Tween
var _acercar: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0.07, 0.06, 0.06)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	_hojas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hojas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hojas)
	var ayuda := Label.new()
	ayuda.text = "Clic o Espacio: seguir      Esc: saltear"
	ayuda.add_theme_font_size_override("font_size", 14)
	ayuda.add_theme_color_override("font_color", Color(1, 0.96, 0.9, 0.45))
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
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


## Si la hoja todavía está cayendo, la apoya; si no, trae la siguiente.
func seguir() -> void:
	if saliendo:
		return
	if _pasar and _pasar.is_running():
		_pasar.custom_step(PASAR)
		return
	if hoja + 1 >= LAMINAS.size():
		salir()
		return
	hoja += 1
	_oscurecer_abajo()
	var nueva := _hacer_hoja(LAMINAS[hoja])
	_hojas.add_child(nueva)
	var pantalla := get_viewport_rect().size
	var lugar := (pantalla - nueva.size) / 2.0
	# entra desde un costado, por el aire: más grande y girada, y se apoya
	var lado := 1.0 if hoja % 2 == 0 else -1.0
	nueva.position = lugar + Vector2(lado * pantalla.x, -pantalla.y * 0.12)
	nueva.rotation_degrees = lado * 14.0
	nueva.scale = Vector2.ONE * 1.12
	_pasar = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pasar.tween_property(nueva, "position", lugar, PASAR)
	_pasar.tween_property(nueva, "rotation_degrees", GIROS[hoja % GIROS.size()], PASAR)
	_pasar.tween_property(nueva, "scale", Vector2.ONE, PASAR)
	if _acercar:
		_acercar.kill()
	_acercar = create_tween()
	_acercar.tween_interval(PASAR)
	_acercar.tween_property(nueva, "scale", Vector2.ONE * (1.0 + ACERCAR), 10.0)


func salir() -> void:
	if saliendo:
		return
	saliendo = true
	var fundido := create_tween()
	fundido.tween_property(_telon, "color:a", 1.0, 0.6)
	fundido.tween_callback(get_tree().change_scene_to_file.bind(DESPUES))


## La imagen con su borde de papel y su sombra.
func _hacer_hoja(imagen: Texture2D) -> Panel:
	var pantalla := get_viewport_rect().size
	var medida := imagen.get_size()
	var escala := minf(pantalla.x * MARGEN / medida.x, pantalla.y * MARGEN / medida.y)
	var papel := Panel.new()
	papel.size = medida * escala + Vector2.ONE * BORDE * 2.0
	papel.pivot_offset = papel.size / 2.0
	papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.92, 0.88, 0.79)
	estilo.shadow_color = Color(0, 0, 0, 0.55)
	estilo.shadow_size = 28
	estilo.shadow_offset = Vector2(0, 10)
	papel.add_theme_stylebox_override("panel", estilo)
	var dibujo := TextureRect.new()
	dibujo.texture = imagen
	dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dibujo.position = Vector2.ONE * BORDE
	dibujo.size = medida * escala
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	papel.add_child(dibujo)
	return papel


## Las hojas que quedan abajo se apagan, para que se mire la de arriba.
func _oscurecer_abajo() -> void:
	for vieja: Control in _hojas.get_children():
		create_tween().tween_property(vieja, "modulate", Color(0.4, 0.4, 0.4), PASAR)
