class_name MenuPausa
extends CanvasLayer
## Pausa: Esc o el botón Menú del mando congelan el juego y muestran Continuar, Opciones, Reiniciar y
## Salir. Opciones tiene los volúmenes y la sensibilidad de la cámara (ver Ajustes).
## Con el mando se elige con la cruceta o la palanca y A, y los deslizadores se mueven a los costados;
## B vuelve atrás y Menú sigue jugando.

const TINTA := Trazo.TINTA
const PAPEL := Trazo.PAPEL
## Cada deslizador de Opciones: la clave en Ajustes, el nombre, el mínimo, el máximo y si se muestra
## como porcentaje (volumen) o como multiplicador (sensibilidad).
const OPCIONES := [
	["volumen_general", "Volumen general", 0.0, 1.0, true],
	["volumen_musica", "Música y ambiente", 0.0, 1.0, true],
	["volumen_efectos", "Efectos", 0.0, 1.0, true],
	["sensibilidad_mouse", "Sensibilidad del mouse", 0.25, 3.0, false],
	["sensibilidad_mando", "Sensibilidad del mando", 0.25, 3.0, false],
]

var _fondo := ColorRect.new()
var _continuar := Button.new()
var _principal := VBoxContainer.new()
var _opciones := VBoxContainer.new()
var _boton_opciones := Button.new()
var _primer_deslizador: HSlider
var _controles := MenuControles.new()
var _boton_controles := Button.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	Ajustes.valor("volumen_general")  # pone los volúmenes guardados desde el arranque
	_fondo.color = Color(TINTA, 0.72)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.theme = _tema()
	add_child(_fondo)
	for caja: VBoxContainer in [_principal, _opciones]:
		caja.set_anchors_preset(Control.PRESET_CENTER)
		caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
		caja.grow_vertical = Control.GROW_DIRECTION_BOTH
		caja.add_theme_constant_override("separation", 14)
		_fondo.add_child(caja)
	_titulo(_principal, "PAUSA")
	_boton(_principal, _continuar, "Continuar", cerrar)
	_boton(_principal, _boton_opciones, "Opciones", _ver_opciones.bind(true))
	_boton(_principal, Button.new(), "Reiniciar", _reiniciar)
	if not OS.has_feature("web"):  # en el navegador no hay de dónde salir: se cierra la pestaña
		_boton(_principal, Button.new(), "Salir", func() -> void: get_tree().quit())
	_armar_opciones()
	_opciones.hide()
	_controles.set_anchors_preset(Control.PRESET_CENTER)
	_controles.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_controles.grow_vertical = Control.GROW_DIRECTION_BOTH
	_controles.volver.connect(_ver_controles.bind(false))
	_fondo.add_child(_controles)
	_controles.hide()
	_fondo.hide()


func _titulo(caja: Control, texto: String) -> void:
	var titulo := Label.new()
	titulo.text = texto
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 52)
	titulo.add_theme_color_override("font_color", PAPEL)
	titulo.add_theme_color_override("font_outline_color", TINTA)
	titulo.add_theme_constant_override("outline_size", 8)
	caja.add_child(titulo)


func _armar_opciones() -> void:
	_titulo(_opciones, "OPCIONES")
	var grilla := GridContainer.new()
	grilla.columns = 3
	grilla.add_theme_constant_override("h_separation", 22)
	grilla.add_theme_constant_override("v_separation", 18)
	_opciones.add_child(grilla)
	for o: Array in OPCIONES:
		var nombre := Label.new()
		nombre.text = o[1]
		grilla.add_child(nombre)
		var desliza := HSlider.new()
		desliza.min_value = o[2]
		desliza.max_value = o[3]
		desliza.step = 0.05
		desliza.custom_minimum_size = Vector2(300, 32)
		desliza.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		desliza.value = Ajustes.valor(o[0])
		var numero := Label.new()
		numero.custom_minimum_size.x = 70
		numero.add_theme_font_override("font", Trazo.NUMEROS)
		var mostrar := func(v: float) -> void:
			numero.text = ("%d%%" % roundi(v * 100.0)) if o[4] else ("x%.2f" % v)
		mostrar.call(desliza.value)
		desliza.value_changed.connect(mostrar)
		desliza.value_changed.connect(func(v: float) -> void: Ajustes.poner(o[0], v))
		desliza.drag_ended.connect(func(_cambio: bool) -> void: Sonidos.tocar(self, "boton"))
		grilla.add_child(desliza)
		grilla.add_child(numero)
		if _primer_deslizador == null:
			_primer_deslizador = desliza
	for b: Array in [[_boton_controles, "Controles", _ver_controles.bind(true)], [Button.new(), "Volver", _ver_opciones.bind(false)]]:
		_boton(_opciones, b[0], b[1], b[2])
		b[0].size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _ver_controles(ver: bool) -> void:
	_opciones.visible = not ver
	_controles.visible = ver
	if ver:
		_controles.entrar()
	else:
		_boton_controles.grab_focus()


func _ver_opciones(ver: bool) -> void:
	_principal.visible = not ver
	_opciones.visible = ver
	if ver:
		_primer_deslizador.grab_focus()
	else:
		Ajustes.guardar()
		_boton_opciones.grab_focus()


## La pausa con la misma letra y los mismos colores que las barras: hierro, hueso y bordes finos.
func _tema() -> Theme:
	var t := Theme.new()
	t.default_font = Trazo.LETRA
	t.default_font_size = 26
	t.set_color("font_color", "Label", PAPEL)
	t.set_color("font_outline_color", "Label", TINTA)
	t.set_constant("outline_size", "Label", 4)
	var caja := func(fondo: Color, borde: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = fondo
		s.border_color = borde
		s.set_border_width_all(1)
		s.set_content_margin_all(8)
		return s
	t.set_stylebox("normal", "Button", caja.call(Color(0.11, 0.105, 0.11, 0.92), Color(PAPEL, 0.25)))
	t.set_stylebox("hover", "Button", caja.call(Color(0.17, 0.15, 0.14, 0.95), Color(PAPEL, 0.55)))
	t.set_stylebox("pressed", "Button", caja.call(Color(0.30, 0.08, 0.07, 0.95), Color(PAPEL, 0.7)))
	t.set_stylebox("focus", "Button", caja.call(Color(0, 0, 0, 0), Color(0.66, 0.54, 0.30)))
	for estado: String in ["font_color", "font_hover_color", "font_focus_color"]:
		t.set_color(estado, "Button", PAPEL)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	var riel := StyleBoxFlat.new()
	riel.bg_color = Color(0.05, 0.045, 0.05)
	riel.border_color = Color(PAPEL, 0.25)
	riel.set_border_width_all(1)
	riel.content_margin_top = 3
	riel.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", riel)
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = Color(0.55, 0.09, 0.08)
	t.set_stylebox("grabber_area", "HSlider", lleno)
	var lleno_foco := lleno.duplicate()
	lleno_foco.bg_color = Color(0.70, 0.15, 0.12)
	t.set_stylebox("grabber_area_highlight", "HSlider", lleno_foco)
	var foco := StyleBoxFlat.new()
	foco.draw_center = false
	foco.border_color = Color(0.66, 0.54, 0.30)
	foco.set_border_width_all(1)
	foco.set_expand_margin_all(4)
	t.set_stylebox("focus", "HSlider", foco)
	return t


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
	b.custom_minimum_size = Vector2(320, 58)
	b.add_theme_font_size_override("font_size", 28)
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
		if _controles.visible:
			if not _controles.esperando():
				_ver_controles(false)
		elif _opciones.visible:
			_ver_opciones(false)
		else:
			cerrar()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	_fondo.show()
	get_tree().paused = true
	_camara(false)
	_continuar.grab_focus()


func cerrar() -> void:
	if _controles.visible:
		_ver_controles(false)
	if _opciones.visible:
		_ver_opciones(false)
	_fondo.hide()
	get_tree().paused = false
	_camara(true)


func _reiniciar() -> void:
	get_tree().paused = false
	get_tree().call_group("pelea", "al_reiniciar")
	get_tree().reload_current_scene()


## Suelta el mouse en la pausa y lo vuelve a atrapar al seguir.
func _camara(atrapar: bool) -> void:
	var cam := get_tree().get_first_node_in_group("camara_accion")
	if cam and cam.has_method("_atrapar"):
		cam._atrapar(atrapar and cam.siguiendo)
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if atrapar else Input.MOUSE_MODE_VISIBLE
