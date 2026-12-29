class_name MenuControles
extends VBoxContainer
## Controles, dentro de Opciones: cada acción con su tecla (o botón del mouse) y su botón del mando.
## Se elige una, se aprieta lo nuevo y queda. Si eso ya lo usaba otra acción, se intercambian.
## Esc cancela el cambio; "Restaurar" vuelve a los de siempre. Lo guarda Ajustes.

signal volver

## Lo que tarda en dejar de esperar una tecla si no se aprieta nada.
const ESPERA := 6.0

var _esperando := ""          # la acción que espera su control nuevo
var _de_mando := false
var _boton_esperando: Button
var _reloj := 0.0
var _desde_cuadro := 0
var _botones := {}            # acción -> [botón de teclado, botón de mando]
var _aviso := Label.new()
var _primero: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override("separation", 8)
	add_child(EstiloMenu.titulo("CONTROLES", 40))
	add_child(EstiloMenu.Divisor.new(460))
	var desliza := ScrollContainer.new()
	desliza.custom_minimum_size = Vector2(780, 330)
	desliza.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desliza.follow_focus = true
	add_child(desliza)
	var grilla := GridContainer.new()
	grilla.columns = 3
	grilla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grilla.add_theme_constant_override("h_separation", 18)
	grilla.add_theme_constant_override("v_separation", 7)
	desliza.add_child(grilla)
	for cabeza: String in ["", "Teclado y mouse", "Mando"]:
		var l := Label.new()
		l.text = cabeza
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", EstiloMenu.ORO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grilla.add_child(l)
	for c: Array in Ajustes.CONTROLES:
		var nombre := Label.new()
		nombre.text = c[1]
		nombre.add_theme_font_size_override("font_size", 22)
		nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grilla.add_child(nombre)
		var par := []
		for de_mando: bool in [false, true]:
			var b := Button.new()
			b.theme_type_variation = &"Tecla"
			b.custom_minimum_size = Vector2(180, 36)
			b.add_theme_font_size_override("font_size", 20)
			if de_mando and c[0] in Ajustes.SOLO_TECLA:
				b.text = "Palanca izq."
				b.disabled = true
				b.focus_mode = Control.FOCUS_NONE
			else:
				b.pressed.connect(_esperar.bind(c[0], de_mando, b))
				b.pressed.connect(func() -> void: Sonidos.tocar(self, "boton", 3.0, 0.8))
				b.focus_entered.connect(func() -> void: Sonidos.tocar(self, "boton"))
				b.mouse_entered.connect(b.grab_focus)
			grilla.add_child(b)
			par.append(b)
			if _primero == null and not b.disabled:
				_primero = b
		_botones[c[0]] = par
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 20)
	_aviso.add_theme_color_override("font_color", EstiloMenu.ORO.lightened(0.15))
	_aviso.custom_minimum_size.y = 28
	add_child(_aviso)
	var abajo := HBoxContainer.new()
	abajo.alignment = BoxContainer.ALIGNMENT_CENTER
	abajo.add_theme_constant_override("separation", 20)
	add_child(abajo)
	for t: Array in [["Restaurar", _restaurar], ["Volver", func() -> void: volver.emit()]]:
		var b := Button.new()
		b.text = t[0]
		b.custom_minimum_size = Vector2(240, 52)
		b.add_theme_font_size_override("font_size", 28)
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(func() -> void: Sonidos.tocar(self, "boton", 3.0, 0.8))
		b.pressed.connect(t[1])
		abajo.add_child(b)
	mostrar()


## Vuelve a escribir qué control tiene cada acción.
func mostrar() -> void:
	for accion: String in _botones:
		for i in 2:
			var b: Button = _botones[accion][i]
			if not b.disabled:
				b.text = Ajustes.nombre_control(Ajustes.control(accion, i == 1))


func entrar() -> void:
	_cancelar()
	_aviso.text = "Elegí una acción y apretá la tecla o el botón nuevo."
	mostrar()
	_primero.grab_focus()


func esperando() -> bool:
	return _esperando != ""


func _esperar(accion: String, de_mando: bool, b: Button) -> void:
	_esperando = accion
	_de_mando = de_mando
	_boton_esperando = b
	_reloj = 0.0
	_desde_cuadro = Engine.get_process_frames()
	b.text = "…"
	_aviso.text = ("Apretá un botón o un gatillo del mando." if de_mando else "Apretá una tecla o un botón del mouse.") + "  Esc cancela."


func _process(delta: float) -> void:
	if not esperando():
		return
	_reloj += delta
	if _reloj > ESPERA:
		_cancelar()
		_aviso.text = "No se cambió nada."


## Lo agarra antes que los botones del menú, así A, B o Esc también se pueden elegir.
func _input(evento: InputEvent) -> void:
	if not esperando() or not is_visible_in_tree():
		return
	if Engine.get_process_frames() <= _desde_cuadro:  # el mismo toque que abrió la espera
		get_viewport().set_input_as_handled()
		return
	var nuevo: InputEvent = null
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.physical_keycode == KEY_ESCAPE:
			_cancelar()
			_aviso.text = "No se cambió nada."
			get_viewport().set_input_as_handled()
			return
		if not _de_mando and evento.physical_keycode != KEY_F11:  # F11 es de la pantalla completa
			nuevo = InputEventKey.new()
			nuevo.physical_keycode = evento.physical_keycode
	elif evento is InputEventMouseButton and evento.pressed and not _de_mando \
			and evento.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		nuevo = InputEventMouseButton.new()
		nuevo.button_index = evento.button_index
	elif evento is InputEventJoypadButton and evento.pressed and _de_mando:
		nuevo = InputEventJoypadButton.new()
		nuevo.button_index = evento.button_index
	elif evento is InputEventJoypadMotion and _de_mando and evento.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] \
			and evento.axis_value > 0.6:
		nuevo = InputEventJoypadMotion.new()
		nuevo.axis = evento.axis
		nuevo.axis_value = 1.0
	if evento is InputEventMouseMotion or (evento is InputEventJoypadMotion and nuevo == null):
		return
	get_viewport().set_input_as_handled()
	if nuevo:
		_poner(nuevo)


func _poner(nuevo: InputEvent) -> void:
	var accion := _esperando
	var b := _boton_esperando
	_esperando = ""
	var otra := Ajustes.cambiar_control(accion, nuevo)
	Ajustes.guardar()
	mostrar()
	_aviso.text = ("Listo. %s se quedó con lo que tenía esta." % otra) if otra != "" else "Listo."
	Sonidos.tocar(self, "boton", 3.0, 0.8)
	b.grab_focus.call_deferred()


func _cancelar() -> void:
	_esperando = ""
	mostrar()


func _restaurar() -> void:
	_cancelar()
	Ajustes.restaurar_controles()
	mostrar()
	_aviso.text = "Volvieron los controles de siempre."
