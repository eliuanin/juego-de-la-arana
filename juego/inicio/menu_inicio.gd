class_name MenuInicio
extends MenuPausa
## El menú de inicio: Jugar, Opciones y Salir. Opciones, Cámara y Controles son los mismos de la pausa.
## Mientras está en pantalla carga de fondo el terrario, la cueva, las peleas y los sonidos, así después
## no se espera al entrar a cada una. Jugar se habilita cuando termina.

const CASA := "res://terrarios/casa.tscn"
const INTRO := "res://intro/intro.tscn"
const LOGO := "res://interfaz/icono.png"
const AYUDA_INICIO := "A o Enter: elegir      B o Esc: volver"

## Lo ya cargado: mientras se guarde acá, Godot no lo vuelve a leer del disco.
static var _guardadas: Array[Resource] = []

var cargado := false

var _jugar := Button.new()
var _barra := ProgressBar.new()
var _faltan: Array[String] = []
var _total := 0
var _pidiendo := ""


func _ready() -> void:
	super()
	_fondo.color.a = 0.0
	_vineta.visible = true
	_fondo.show()
	_ayuda.text = AYUDA_INICIO
	_faltan = _lista()
	_total = _faltan.size() + 1  # y los sonidos
	_boton_opciones.grab_focus()


func _armar_principal() -> void:
	var logo := TextureRect.new()
	logo.texture = load(LOGO)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 170)
	_principal.add_child(logo)
	_principal.add_child(EstiloMenu.titulo("JUEGO DE LA ARAÑA", 46))
	_principal.add_child(EstiloMenu.Divisor.new(420))
	_espacio(_principal, 10)
	_boton(_principal, _jugar, "Cargando…", _empezar)
	_jugar.disabled = true
	_boton(_principal, _boton_opciones, "Opciones", _ver_opciones.bind(true))
	if not OS.has_feature("web"):
		_boton(_principal, Button.new(), "Salir", func() -> void: get_tree().quit())
	_espacio(_principal, 4)
	_barra.custom_minimum_size = Vector2(300, 6)
	_barra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_barra.show_percentage = false
	_barra.max_value = 1.0
	_barra.step = 0.0
	for parte: Array in [["background", Color(PAPEL, 0.15)], ["fill", EstiloMenu.ORO]]:
		var caja := StyleBoxFlat.new()
		caja.bg_color = parte[1]
		_barra.add_theme_stylebox_override(parte[0], caja)
	_principal.add_child(_barra)


func _lista() -> Array[String]:
	var lista: Array[String] = [CASA, "res://terrarios/cueva.tscn"]
	for archivo: String in ResourceLoader.list_directory("res://terrarios"):
		if archivo.begins_with("pelea_") and archivo.ends_with(".tscn"):
			lista.append("res://terrarios/" + archivo)
	return lista


## De a una: así la barra avanza, y en el navegador (sin hilos) no se congela todo junto.
func _process(_delta: float) -> void:
	if cargado:
		return
	var avance: Array = [0.0]
	if _pidiendo == "":
		if _faltan.is_empty():
			Sonidos.cargar_todos()
			_listo()
			return
		_pidiendo = _faltan.pop_front()
		ResourceLoader.load_threaded_request(_pidiendo)
	var estado := ResourceLoader.load_threaded_get_status(_pidiendo, avance)
	if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_barra.value = (_total - _faltan.size() - 2 + float(avance[0])) / _total
		return
	if estado == ResourceLoader.THREAD_LOAD_LOADED:  # si falló, se sigue: se intentará de nuevo al entrar
		_guardadas.append(ResourceLoader.load_threaded_get(_pidiendo))
	_pidiendo = ""
	_barra.value = float(_total - _faltan.size() - 1) / _total


func _listo() -> void:
	cargado = true
	_barra.modulate.a = 0.0  # sigue ocupando su lugar, para que la hoja no salte
	_jugar.text = "Jugar"
	_jugar.disabled = false
	if _principal.visible:
		_jugar.grab_focus()


func _empezar() -> void:
	_jugar.disabled = true
	get_tree().change_scene_to_file(INTRO if Ajustes.valor("laminas_historia") > 0.0 else CASA)


func _ver_opciones(ver: bool) -> void:
	super(ver)
	if not ver and cargado:
		_jugar.grab_focus()


## Acá no hay cámara que mirar: la hoja se queda en el medio.
func _ver_camara(ver: bool) -> void:
	_opciones.visible = not ver
	_pagina_camara.visible = ver
	if ver:
		_desliza_vista.grab_focus()
	else:
		_boton_camara.grab_focus()


## El menú de inicio no se cierra ni pausa nada: Esc y B solo vuelven atrás.
func _unhandled_input(evento: InputEvent) -> void:
	if not (evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("pausa")):
		return
	if _controles.visible:
		if not _controles.esperando():
			_ver_controles(false)
	elif _pagina_camara.visible:
		_ver_camara(false)
	elif _opciones.visible:
		_ver_opciones(false)
	get_viewport().set_input_as_handled()
