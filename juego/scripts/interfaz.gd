extends CanvasLayer
## Ayuda en pantalla y panel (Tab) para ajustar los controles mientras se juega. Se guarda solo.

const ARCHIVO := "user://controles.cfg"
## [nodo, variable, texto, mínimo, máximo, paso]
const AJUSTES := [
	["arana", "velocidad_caminar", "Velocidad al caminar", 1.5, 7.0, 0.1],
	["arana", "velocidad_correr", "Velocidad al correr", 3.0, 12.0, 0.1],
	["arana", "aceleracion", "Aceleración", 6.0, 80.0, 1.0],
	["arana", "giro", "Rapidez para girar", 2.0, 20.0, 0.5],
	["arana", "fuerza_salto", "Fuerza del salto", 4.0, 13.0, 0.1],
	["arana", "gravedad", "Gravedad", 8.0, 45.0, 1.0],
	["arana", "velocidad_esquive", "Fuerza del esquive", 5.0, 20.0, 0.5],
	["arana", "ritmo_katana", "Rapidez de la katana", 0.4, 2.0, 0.05],
	["arana", "empuje_ataque", "Empuje al atacar", 0.0, 10.0, 0.5],
	["camara", "sensibilidad", "Sensibilidad de la cámara", 0.2, 3.0, 0.05],
	["camara", "distancia", "Distancia de la cámara", 3.5, 10.0, 0.1],
	["camara", "altura", "Altura de la cámara", 0.5, 3.0, 0.05],
]

@export var arana: Node3D
@export var camara: Node3D

var _originales := {}
var _barras := {}

@onready var panel: PanelContainer = $Panel
@onready var lista: GridContainer = $Panel/Caja/Lista
@onready var ayuda: Label = $Ayuda


func _ready() -> void:
	var guardado := ConfigFile.new()
	guardado.load(ARCHIVO)
	for a: Array in AJUSTES:
		var nodo: Node3D = get(a[0])
		_originales[a[1]] = nodo.get(a[1])
		nodo.set(a[1], guardado.get_value("controles", a[1], nodo.get(a[1])))
		var texto := Label.new()
		texto.text = a[2]
		var barra := HSlider.new()
		barra.min_value = a[3]
		barra.max_value = a[4]
		barra.step = a[5]
		barra.value = nodo.get(a[1])
		barra.custom_minimum_size = Vector2(220, 28)
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barra.focus_mode = Control.FOCUS_NONE
		var numero := Label.new()
		numero.custom_minimum_size.x = 56
		numero.text = str(barra.value)
		barra.value_changed.connect(func(v: float) -> void:
			nodo.set(a[1], v)
			numero.text = str(v)
			_guardar())
		_barras[a[1]] = barra
		for c: Control in [texto, barra, numero]:
			lista.add_child(c)
	$Panel/Caja/Originales.pressed.connect(func() -> void:
		for clave: String in _originales:
			_barras[clave].value = _originales[clave])
	panel.hide()


func _guardar() -> void:
	var c := ConfigFile.new()
	for clave: String in _barras:
		c.set_value("controles", clave, _barras[clave].value)
	c.save(ARCHIVO)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("panel"):
		if not panel.visible:
			_barras["distancia"].value = camara.distancia # pudo cambiar con la rueda
		panel.visible = not panel.visible
		_mouse(not panel.visible)
	elif evento.is_action_pressed("ayuda"):
		ayuda.visible = not ayuda.visible
	elif evento.is_action_pressed("reiniciar"):
		arana.reiniciar()
	elif evento.is_action_pressed("ui_cancel"):
		panel.hide()
		_mouse(false)
	elif evento is InputEventMouseButton and evento.pressed and not panel.visible and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_mouse(true)


func _mouse(atrapado: bool) -> void:
	arana.usa_mouse = atrapado
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if atrapado else Input.MOUSE_MODE_VISIBLE
