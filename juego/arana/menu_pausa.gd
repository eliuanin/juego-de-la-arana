class_name MenuPausa
extends CanvasLayer
## Pausa: Esc o el botón Menú del mando congelan el juego y muestran Continuar, Opciones, Reiniciar, Volver al terrario (en una pelea) y
## Salir, en una hoja de laca con el sello de la araña (el aspecto está en EstiloMenu). Opciones tiene los volúmenes y el modo inmortal, y de ahí
## se va a Gráficos (ver Graficos), a Cámara y a Controles (ver Ajustes). En Gráficos y en Cámara la hoja se corre a un costado y no oscurece, así se ve el cambio en el momento.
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
]
## Los de Cámara, iguales, y qué se lee en cada punta del deslizador.
const OPCIONES_CAMARA := [
	["vista_camara", "Vista", 0.0, 1.0, true, "Normal", "Como al fijar"],
	["sensibilidad_mouse", "Sensibilidad del mouse", 0.25, 3.0, false, "Lenta", "Rápida"],
	["sensibilidad_mando", "Sensibilidad del mando", 0.25, 3.0, false, "Lenta", "Rápida"],
]
const ANCHO_CAMARA := 340.0
const OSCURO := 0.62
const AYUDA := "A o Enter: elegir      B o Esc: volver      Menú: seguir jugando"
const AYUDA_CORTA := "B o Esc: volver"

var _fondo := ColorRect.new()
var _continuar := Button.new()
var _irse := Button.new()          # solo en las peleas: dejarla sin terminar
var _principal := VBoxContainer.new()
var _opciones := VBoxContainer.new()
var _boton_opciones := Button.new()
var _primer_deslizador: HSlider
var _pagina_camara := VBoxContainer.new()
var _boton_camara := Button.new()
var _boton_inmortal := Button.new()
var _boton_laminas := Button.new()
var _desliza_vista: HSlider
var _centro := CenterContainer.new()
var _vineta := EstiloMenu.vineta()
var _graficos := MenuGraficos.new()
var _boton_graficos := Button.new()
var _controles := MenuControles.new()
var _boton_controles := Button.new()
var _hoja := EstiloMenu.Hoja.new()
var _ayuda := Label.new()
var _aparecer: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	Ajustes.valor("volumen_general")  # pone los volúmenes guardados desde el arranque
	_fondo.color = Color(TINTA, OSCURO)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.theme = EstiloMenu.tema()
	add_child(_fondo)
	_fondo.add_child(_vineta)
	_centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.add_child(_centro)
	_centro.add_child(_hoja)
	var pagina := VBoxContainer.new()
	_hoja.add_child(pagina)
	for caja: VBoxContainer in [_principal, _opciones, _pagina_camara]:
		caja.add_theme_constant_override("separation", 8)
		pagina.add_child(caja)
	_armar_principal()
	_armar_opciones()
	_opciones.hide()
	_armar_camara()
	_pagina_camara.hide()
	_graficos.volver.connect(_ver_graficos.bind(false))
	pagina.add_child(_graficos)
	_graficos.hide()
	_controles.volver.connect(_ver_controles.bind(false))
	pagina.add_child(_controles)
	_controles.hide()
	_espacio(pagina, 12)
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.add_theme_font_size_override("font_size", 17)
	_ayuda.add_theme_color_override("font_color", Color(PAPEL, 0.5))
	_ayuda.add_theme_constant_override("outline_size", 0)
	_ayuda.text = AYUDA
	pagina.add_child(_ayuda)
	_fondo.hide()


## La primera página. El menú de inicio (inicio/menu_inicio.gd) pone la suya.
func _armar_principal() -> void:
	_principal.add_child(EstiloMenu.Sello.new())
	_principal.add_child(EstiloMenu.titulo("PAUSA"))
	_principal.add_child(EstiloMenu.Divisor.new(300))
	_espacio(_principal, 10)
	_boton(_principal, _continuar, "Continuar", cerrar)
	_boton(_principal, _boton_opciones, "Opciones", _ver_opciones.bind(true))
	_boton(_principal, Button.new(), "Reiniciar", _reiniciar)
	_boton(_principal, _irse, "Volver al terrario", _volver_a_casa)
	if not OS.has_feature("web"):  # en el navegador no hay de dónde salir: se cierra la pestaña
		_boton(_principal, Button.new(), "Salir", func() -> void: get_tree().quit())


func _espacio(caja: Control, alto: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = alto
	caja.add_child(c)


func _armar_opciones() -> void:
	_opciones.add_child(EstiloMenu.titulo("OPCIONES", 46))
	_opciones.add_child(EstiloMenu.Divisor.new(420))
	_espacio(_opciones, 14)
	var grilla := GridContainer.new()
	grilla.columns = 3
	grilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grilla.add_theme_constant_override("h_separation", 26)
	grilla.add_theme_constant_override("v_separation", 20)
	_opciones.add_child(grilla)
	for o: Array in OPCIONES:
		var nombre := Label.new()
		nombre.text = o[1]
		nombre.add_theme_font_size_override("font_size", 24)
		grilla.add_child(nombre)
		var numero := _numero()
		var desliza := _deslizador(o, numero)
		grilla.add_child(desliza)
		grilla.add_child(numero)
		if _primer_deslizador == null:
			_primer_deslizador = desliza
	_armar_inmortal(grilla)
	_armar_laminas(grilla)
	_espacio(_opciones, 16)
	var abajo := HBoxContainer.new()
	abajo.alignment = BoxContainer.ALIGNMENT_CENTER
	abajo.add_theme_constant_override("separation", 30)
	_opciones.add_child(abajo)
	_boton(abajo, _boton_graficos, "Gráficos", _ver_graficos.bind(true))
	_boton(abajo, _boton_camara, "Cámara", _ver_camara.bind(true))
	_boton(abajo, _boton_controles, "Controles", _ver_controles.bind(true))
	_boton(abajo, Button.new(), "Volver", _ver_opciones.bind(false))
	for b: Button in abajo.get_children():
		b.custom_minimum_size.x = 180


## Para probar el juego: la araña siente los golpes, pero no pierde vida.
func _armar_inmortal(grilla: GridContainer) -> void:
	_armar_si_no(grilla, _boton_inmortal, "inmortal", "Inmortal (desarrollador)", func(_si: bool) -> void:
		get_tree().call_group("aranas", "actualizar_inmortal"))


## Las láminas de la intro y de cada jefe. Volver a prenderlas hace que se vean de nuevo.
func _armar_laminas(grilla: GridContainer) -> void:
	_armar_si_no(grilla, _boton_laminas, "laminas_historia", "Láminas de la historia", func(si: bool) -> void:
		if si:
			Laminas.vistas.clear())


func _armar_si_no(grilla: GridContainer, boton: Button, clave: String, titulo: String, al_cambiar: Callable) -> void:
	var nombre := Label.new()
	nombre.text = titulo
	nombre.add_theme_font_size_override("font_size", 24)
	grilla.add_child(nombre)
	boton.theme_type_variation = &"Tecla"
	boton.toggle_mode = true
	boton.button_pressed = Ajustes.valor(clave) > 0.0
	boton.custom_minimum_size = Vector2(120, 36)
	boton.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	boton.add_theme_font_size_override("font_size", 20)
	var mostrar := func(prendido: bool) -> void: boton.text = "Sí" if prendido else "No"
	mostrar.call(boton.button_pressed)
	boton.toggled.connect(mostrar)
	boton.toggled.connect(func(prendido: bool) -> void:
		Sonidos.tocar(self, "boton", 3.0, 0.8)
		Ajustes.poner(clave, float(prendido))
		al_cambiar.call(prendido))
	boton.focus_entered.connect(func() -> void: Sonidos.tocar(self, "boton"))
	boton.mouse_entered.connect(boton.grab_focus)
	grilla.add_child(boton)
	grilla.add_child(Control.new())


## El número al costado de un deslizador.
func _numero() -> Label:
	var numero := Label.new()
	numero.custom_minimum_size.x = 70
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	numero.add_theme_font_override("font", Trazo.NUMEROS)
	numero.add_theme_font_size_override("font_size", 24)
	numero.add_theme_color_override("font_color", EstiloMenu.ORO.lightened(0.2))
	return numero


## Un deslizador que cambia el ajuste "o" (ver OPCIONES) y lo muestra en "numero".
func _deslizador(o: Array, numero: Label) -> HSlider:
	var desliza := HSlider.new()
	desliza.min_value = o[2]
	desliza.max_value = o[3]
	desliza.step = 0.05
	desliza.custom_minimum_size = Vector2(300, 28)
	desliza.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	desliza.value = Ajustes.valor(o[0])
	var mostrar := func(v: float) -> void:
		numero.text = ("%d%%" % roundi(v * 100.0)) if o[4] else ("x%.2f" % v)
	mostrar.call(desliza.value)
	desliza.value_changed.connect(mostrar)
	desliza.value_changed.connect(func(v: float) -> void: Ajustes.poner(o[0], v))
	desliza.drag_ended.connect(func(_cambio: bool) -> void: Sonidos.tocar(self, "boton"))
	desliza.mouse_entered.connect(desliza.grab_focus)
	return desliza


## Angosta y con el nombre arriba de cada deslizador, para tapar lo menos posible.
func _armar_camara() -> void:
	_pagina_camara.add_child(EstiloMenu.titulo("CÁMARA", 46))
	_pagina_camara.add_child(EstiloMenu.Divisor.new(300))
	_espacio(_pagina_camara, 6)
	for o: Array in OPCIONES_CAMARA:
		var nombre := Label.new()
		nombre.text = o[1]
		nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nombre.add_theme_font_size_override("font_size", 24)
		var numero := _numero()
		var arriba := HBoxContainer.new()
		arriba.add_child(nombre)
		arriba.add_child(numero)
		var desliza := _deslizador(o, numero)
		desliza.custom_minimum_size.x = ANCHO_CAMARA
		var puntas := HBoxContainer.new()
		for i in 2:
			var punta := Label.new()
			punta.text = o[5 + i]
			punta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			punta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if i else HORIZONTAL_ALIGNMENT_LEFT
			punta.add_theme_font_size_override("font_size", 17)
			punta.add_theme_color_override("font_color", Color(PAPEL, 0.6))
			puntas.add_child(punta)
		for c: Control in [arriba, desliza, puntas]:
			_pagina_camara.add_child(c)
		_espacio(_pagina_camara, 6)
		if o[0] == "vista_camara":
			_desliza_vista = desliza
	_boton(_pagina_camara, Button.new(), "Volver", _ver_camara.bind(false))


## La hoja va a la derecha y el fondo queda sin oscurecer, para ver la cámara mientras se la ajusta.
func _ver_camara(ver: bool) -> void:
	_opciones.visible = not ver
	_pagina_camara.visible = ver
	_correr_hoja(ver, ANCHO_CAMARA + 150.0)
	if ver:
		_desliza_vista.grab_focus()
	else:
		_boton_camara.grab_focus()


## Igual que Cámara: a un costado, para ver cómo queda cada cambio.
func _ver_graficos(ver: bool) -> void:
	_opciones.visible = not ver
	_graficos.visible = ver
	_correr_hoja(ver, 640.0)
	if ver:
		_graficos.entrar()
	else:
		Graficos.guardar()
		_boton_graficos.grab_focus()


func _correr_hoja(costado: bool, ancho: float) -> void:
	_vineta.visible = not costado
	_fondo.color.a = 0.0 if costado else OSCURO
	_centro.anchor_left = 1.0 if costado else 0.0
	_centro.offset_left = -ancho if costado else 0.0
	_ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD if costado else TextServer.AUTOWRAP_OFF
	_ayuda.text = AYUDA_CORTA if costado else AYUDA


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


var _atrapado := false


## En el navegador, Esc suelta el mouse antes de que el juego se entere: si se soltó solo, pausa.
func _process(delta: float) -> void:
	if _pagina_camara.visible:
		get_tree().call_group("camara_accion", "mostrar_vista", delta)
	if not OS.has_feature("web"):
		return
	var ahora := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if _atrapado and not ahora and not abierto():
		abrir()
	_atrapado = ahora


func _boton(caja: Control, b: Button, texto: String, al_apretar: Callable) -> void:
	b.text = texto
	b.custom_minimum_size = Vector2(300, 54)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(func() -> void: Sonidos.tocar(self, "boton", 3.0, 0.8))
	b.pressed.connect(al_apretar)
	b.focus_entered.connect(func() -> void: Sonidos.tocar(self, "boton"))
	b.mouse_entered.connect(b.grab_focus)  # una sola pincelada: la sigue el mouse o el mando
	caja.add_child(b)


func abierto() -> bool:
	return _fondo.visible


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		if abierto():
			cerrar()
		else:
			abrir()
		get_viewport().set_input_as_handled()
	elif abierto() and evento.is_action_pressed("ui_cancel"):
		if _controles.visible:
			if not _controles.esperando():
				_ver_controles(false)
		elif _graficos.visible:
			_ver_graficos(false)
		elif _pagina_camara.visible:
			_ver_camara(false)
		elif _opciones.visible:
			_ver_opciones(false)
		else:
			cerrar()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	_irse.visible = get_tree().get_first_node_in_group("pelea") != null
	_fondo.show()
	_fondo.modulate.a = 0.0
	if _aparecer:
		_aparecer.kill()
	_aparecer = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_aparecer.tween_property(_fondo, "modulate:a", 1.0, 0.14)
	get_tree().paused = true
	_camara(false)
	_continuar.grab_focus()


func cerrar() -> void:
	if _controles.visible:
		_ver_controles(false)
	if _graficos.visible:
		_ver_graficos(false)
	if _pagina_camara.visible:
		_ver_camara(false)
	if _opciones.visible:
		_ver_opciones(false)
	if _aparecer:
		_aparecer.kill()
	_fondo.modulate.a = 1.0
	_fondo.hide()
	get_tree().paused = false
	_camara(true)


func _reiniciar() -> void:
	get_tree().paused = false
	get_tree().call_group("pelea", "al_reiniciar")
	get_tree().reload_current_scene()


func _volver_a_casa() -> void:
	get_tree().paused = false
	Circulo.vengo_de = "Cueva"  # sale de su madriguera, como por la salida de cada jefe
	get_tree().change_scene_to_file("res://terrarios/casa.tscn")


## Suelta el mouse en la pausa y lo vuelve a atrapar al seguir.
func _camara(atrapar: bool) -> void:
	var cam := get_tree().get_first_node_in_group("camara_accion")
	if cam and cam.has_method("_atrapar"):
		cam._atrapar(atrapar and cam.siguiendo)
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if atrapar else Input.MOUSE_MODE_VISIBLE
