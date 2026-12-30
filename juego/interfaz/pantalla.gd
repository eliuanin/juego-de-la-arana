extends Node
## Pone los ajustes gráficos al arrancar y muestra los cuadros por segundo si se pidieron.
## F11 pone y saca la pantalla completa en cualquier momento, también con el juego en pausa.

var _antes := DisplayServer.WINDOW_MODE_WINDOWED
var _cuadros := Label.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var capa := CanvasLayer.new()
	capa.layer = 60
	add_child(capa)
	_cuadros.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 4)
	_cuadros.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cuadros.add_theme_font_size_override("font_size", 16)
	_cuadros.add_theme_constant_override("outline_size", 5)
	_cuadros.add_theme_color_override("font_outline_color", Color.BLACK)
	capa.add_child(_cuadros)
	get_tree().node_added.connect(_nodo_nuevo)
	Graficos.aplicar.call_deferred()


func _process(_delta: float) -> void:
	_cuadros.visible = Graficos.valor("contador") > 0
	if _cuadros.visible:
		_cuadros.text = "%d cps" % Engine.get_frames_per_second()


## Sin sombras, también las de las luces que aparecen después. Se espera un momento porque algunas
## la prenden recién después de sumarse.
func _nodo_nuevo(nodo: Node) -> void:
	if nodo is Light3D and Graficos.valor("sombras") == 0:
		_sin_sombra.call_deferred(nodo.get_instance_id())


func _sin_sombra(id: int) -> void:
	if is_instance_id_valid(id):
		Graficos.sombra_de(instance_from_id(id) as Light3D)


func _input(evento: InputEvent) -> void:
	if not (evento is InputEventKey and evento.pressed and not evento.echo):
		return
	if evento.keycode != KEY_F11 and evento.physical_keycode != KEY_F11:
		return
	var modo := DisplayServer.window_get_mode()
	var completa := modo == DisplayServer.WINDOW_MODE_FULLSCREEN or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if completa:
		DisplayServer.window_set_mode(_antes if _antes != modo else DisplayServer.WINDOW_MODE_MAXIMIZED)
	else:
		_antes = modo
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	Graficos.anotar_completa(not completa)
	get_viewport().set_input_as_handled()
