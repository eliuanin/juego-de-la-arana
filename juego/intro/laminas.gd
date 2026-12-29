class_name Laminas
extends Control
## Láminas de la historia que pasan como hojas sueltas: la intro del juego (intro.gd) y la leyenda de cada jefe,
## la primera vez que se entra a su pelea (pelea.gd).
## Pasan solas, cuando dio tiempo de leerlas; Clic, Espacio, Enter o A las adelantan. Esc (o Menú en el mando) las saltea enteras.

## Se saltearon o se vio la última, y la pantalla ya quedó en negro.
signal terminaron
## Lo que tarda una hoja en caer sobre la anterior, en segundos.
const PASAR := 0.9
## Cuánto se queda quieta cada hoja antes de que caiga la siguiente, en segundos, según lo largo de su frase
## (unos 2,5 más 0,055 por letra). Si cambia una frase, cambiar su tiempo.
const TIEMPOS := {
	"intro": [5.5, 7.0, 6.5, 5.5],
	"escorpion": [6.5, 6.5, 8.5],
	"sapo": [6.5, 6.5, 7.5],
	"mantis": [7.0, 6.5, 8.5],
	"gekko": [7.0, 6.5, 9.0],
	"serpiente": [7.0, 7.5, 9.0],
}
## Cuánto se acerca la hoja mientras se la mira.
const ACERCAR := 0.03
## La hoja no llena la pantalla: alrededor se ve la mesa y las hojas de abajo.
const MARGEN := 0.87
## El borde de papel de cada hoja, en píxeles.
const BORDE := 14.0
## Cómo queda torcida cada una al apoyarse, en grados.
const GIROS: Array[float] = [-1.6, 1.3, -0.9, 0.0]

## Las que ya se vieron desde que se abrió el juego: no se repiten. Volver a prender la opción las borra.
static var vistas := {}
## Las pruebas (--script) entran directo a las peleas, sin láminas.
static var apagadas := OS.get_cmdline_args().has("--script")

var hojas: Array[Texture2D] = []
## De quién son los tiempos (ver TIEMPOS).
var cuales := "intro"
var hoja := -1
var saliendo := false

var _hojas := Control.new()
var _telon := ColorRect.new()
var _pasar: Tween
var _acercar: Tween
var _sola: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0.07, 0.06, 0.06)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	_hojas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hojas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hojas)
	var ayuda := Label.new()
	ayuda.text = "Pasan solas      Clic o Espacio: adelantar      Esc: saltear"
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


## La leyenda de un jefe ("sapo", como está en Progreso), o nada si no tiene.
static func del_jefe(jefe: String) -> Array[Texture2D]:
	var suyas: Array[Texture2D] = []
	for i in range(1, 4):
		var ruta := "res://intro/jefes/%s%d.jpg" % [jefe, i]
		if ResourceLoader.exists(ruta):
			suyas.append(load(ruta))
	return suyas


## Si la hoja todavía está cayendo, la apoya; si no, trae la siguiente.
func seguir() -> void:
	if saliendo:
		return
	if _pasar and _pasar.is_running():
		_pasar.custom_step(PASAR)
		return
	if hoja + 1 >= hojas.size():
		salir()
		return
	hoja += 1
	_oscurecer_abajo()
	var nueva := _hacer_hoja(hojas[hoja])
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
	if _sola:
		_sola.kill()
	_sola = create_tween()
	_sola.tween_interval(PASAR + TIEMPOS[cuales][hoja])
	_sola.tween_callback(seguir)


func salir() -> void:
	if saliendo:
		return
	saliendo = true
	if _sola:
		_sola.kill()
	var fundido := create_tween()
	fundido.tween_property(_telon, "color:a", 1.0, 0.6)
	fundido.tween_callback(terminaron.emit)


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
