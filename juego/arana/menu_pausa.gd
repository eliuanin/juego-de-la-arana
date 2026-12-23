class_name MenuPausa
extends CanvasLayer
## Pausa: Esc o el botón Menú del mando congelan el juego y muestran Continuar, Reiniciar y Salir.
## Con el mando se elige con la cruceta o la palanca y A; B o Menú de nuevo siguen jugando.

const TINTA := Color(0.106, 0.071, 0.094)
const PAPEL := Color(1, 0.97, 0.88)

var _fondo := ColorRect.new()
var _continuar := Button.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_fondo.color = Color(TINTA, 0.6)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_CENTER)
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BOTH
	caja.add_theme_constant_override("separation", 14)
	_fondo.add_child(caja)
	var titulo := Label.new()
	titulo.text = "PAUSA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 56)
	titulo.add_theme_color_override("font_color", PAPEL)
	titulo.add_theme_color_override("font_outline_color", TINTA)
	titulo.add_theme_constant_override("outline_size", 12)
	caja.add_child(titulo)
	_boton(caja, _continuar, "Continuar", cerrar)
	_boton(caja, Button.new(), "Reiniciar", _reiniciar)
	if not OS.has_feature("web"):  # en el navegador no hay de dónde salir: se cierra la pestaña
		_boton(caja, Button.new(), "Salir", func() -> void: get_tree().quit())
	_fondo.hide()


var _atrapado := false


## En el navegador, Esc suelta el mouse antes de que el juego se entere: si se soltó solo, pausa.
func _process(_delta: float) -> void:
	if not OS.has_feature("web"):
		return
	var ahora := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if _atrapado and not ahora and not abierto():
		abrir()
	_atrapado = ahora


func _boton(caja: Control, b: Button, texto: String, al_apretar: Callable) -> void:
	b.text = texto
	b.custom_minimum_size = Vector2(320, 64)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(func() -> void: Sonidos.tocar(self, "boton", 3.0, 0.8))
	b.pressed.connect(al_apretar)
	b.focus_entered.connect(func() -> void: Sonidos.tocar(self, "boton"))
	caja.add_child(b)


func abierto() -> bool:
	return _fondo.visible


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		cerrar() if abierto() else abrir()
		get_viewport().set_input_as_handled()
	elif abierto() and evento.is_action_pressed("ui_cancel"):
		cerrar()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	_fondo.show()
	get_tree().paused = true
	_camara(false)
	_continuar.grab_focus()


func cerrar() -> void:
	_fondo.hide()
	get_tree().paused = false
	_camara(true)


func _reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


## Suelta el mouse en la pausa y lo vuelve a atrapar al seguir.
func _camara(atrapar: bool) -> void:
	var cam := get_tree().get_first_node_in_group("camara_accion")
	if cam and cam.has_method("_atrapar"):
		cam._atrapar(atrapar and cam.siguiendo)
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if atrapar else Input.MOUSE_MODE_VISIBLE
