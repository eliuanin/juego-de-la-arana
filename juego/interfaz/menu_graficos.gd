class_name MenuGraficos
extends VBoxContainer
## Gráficos, dentro de Opciones: cada renglón es un botón que pasa al valor siguiente (o a los costados con
## las flechas, la cruceta o la palanca). El cambio se ve en el momento. Lo aplica y lo guarda Graficos.

signal volver

var _botones := {}  # clave -> botón
var _calidad: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override("separation", 8)
	add_child(EstiloMenu.titulo("GRÁFICOS", 46))
	add_child(EstiloMenu.Divisor.new(420))
	var grilla := GridContainer.new()
	grilla.columns = 2
	grilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grilla.add_theme_constant_override("h_separation", 22)
	grilla.add_theme_constant_override("v_separation", 6)
	add_child(grilla)
	_calidad = _renglon(grilla, "Calidad", _cambiar_calidad)
	for clave: String in Graficos.OPCIONES:
		if not (OS.has_feature("web") and clave in Graficos.SOLO_PC):
			_botones[clave] = _renglon(grilla, Graficos.OPCIONES[clave][0], _cambiar.bind(clave))
	var abajo := HBoxContainer.new()
	abajo.alignment = BoxContainer.ALIGNMENT_CENTER
	abajo.add_theme_constant_override("separation", 40)
	add_child(abajo)
	_abajo(abajo, "Restaurar", func() -> void:
		Graficos.restaurar()
		mostrar())
	_abajo(abajo, "Volver", func() -> void: volver.emit())
	mostrar()


func entrar() -> void:
	mostrar()
	_calidad.grab_focus()


## Pone en cada botón lo que está elegido.
func mostrar() -> void:
	var cual := Graficos.calidad()
	_calidad.text = "A medida" if cual < 0 else Graficos.CALIDADES[cual][0]
	for clave: String in _botones:
		var i := _lugar(clave)
		_botones[clave].text = "%d" % Graficos.valor(clave) if i < 0 else Graficos.OPCIONES[clave][1][i][1]


func _lugar(clave: String) -> int:
	var valores: Array = Graficos.OPCIONES[clave][1]
	for i in valores.size():
		if valores[i][0] == Graficos.valor(clave):
			return i
	return -1


func _cambiar(paso: int, clave: String) -> void:
	var valores: Array = Graficos.OPCIONES[clave][1]
	Graficos.poner(clave, valores[posmod(_lugar(clave) + paso, valores.size())][0])


func _cambiar_calidad(paso: int) -> void:
	var cual := Graficos.calidad()
	if cual < 0:  # desde una mezcla se arranca por una punta
		cual = -1 if paso > 0 else 0
	Graficos.poner_calidad(posmod(cual + paso, Graficos.CALIDADES.size()))


func _renglon(grilla: GridContainer, titulo: String, cambiar: Callable) -> Button:
	var nombre := Label.new()
	nombre.text = titulo
	nombre.add_theme_font_size_override("font_size", 22)
	grilla.add_child(nombre)
	var b := Button.new()
	b.theme_type_variation = &"Tecla"
	b.custom_minimum_size = Vector2(170, 34)
	b.add_theme_font_size_override("font_size", 20)
	var paso := func(cuanto: int) -> void:
		Sonidos.tocar(self, "boton", 3.0, 0.8)
		cambiar.call(cuanto)
		mostrar()
	b.pressed.connect(paso.bind(1))
	b.gui_input.connect(func(ev: InputEvent) -> void:
		for lado: int in [-1, 1]:
			if ev.is_action_pressed("ui_left" if lado < 0 else "ui_right", true):
				b.accept_event()
				paso.call(lado))
	b.focus_entered.connect(func() -> void: Sonidos.tocar(self, "boton"))
	b.mouse_entered.connect(b.grab_focus)
	grilla.add_child(b)
	return b


func _abajo(caja: Control, texto: String, al_apretar: Callable) -> void:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(190, 46)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(func() -> void: Sonidos.tocar(self, "boton", 3.0, 0.8))
	b.pressed.connect(al_apretar)
	b.focus_entered.connect(func() -> void: Sonidos.tocar(self, "boton"))
	b.mouse_entered.connect(b.grab_focus)
	caja.add_child(b)
