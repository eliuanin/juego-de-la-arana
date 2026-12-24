extends Node3D
## Una pelea contra un jefe: muestra la vida del jefe (la de la araña la pone ella) y cómo terminó. R empieza de nuevo; la pausa (Esc o Menú) también tiene Reiniciar.

## El jefe: cualquier nodo con una "vida".
@export var jefe: Node3D
@export var nombre := "Escorpión"
## La forma de su barra de vida.
@export var barra := BarraJefe.Forma.COLA

@onready var arana: Arana = $Arana
@onready var texto: Label = $Textos/Vida

var cartel := Label.new()


func _ready() -> void:
	texto.text = "G: comer una mosca (cura)   R: empezar de nuevo   Esc o Menú: pausa"
	_letra(texto, 15)
	texto.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	texto.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var de_jefe := BarraJefe.new()
	de_jefe.vida = jefe.vida
	de_jefe.nombre = nombre
	de_jefe.forma = barra
	$Textos.add_child(de_jefe)
	cartel.set_anchors_preset(Control.PRESET_FULL_RECT)
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra(cartel, 64)
	cartel.hide()
	$Textos.add_child(cartel)
	arana.vida.agotada.connect(_terminar.bind("TE VENCIÓ EL " + nombre.to_upper()))
	jefe.vida.agotada.connect(_terminar.bind("¡VENCISTE AL %s!" % nombre.to_upper()))


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("reiniciar"):
		get_tree().reload_current_scene()


func _terminar(mensaje: String) -> void:
	if cartel.visible:
		return
	cartel.text = mensaje + "\nR: empezar de nuevo"
	cartel.show()
	# después de que se oiga cómo cae el vencido
	create_tween().tween_callback(Sonidos.tocar.bind(self, "derrota" if arana.vida.actual <= 0.0 else "victoria")).set_delay(1.2)
	if arana.vida.actual <= 0.0:  # vencida: no responde más
		arana.controlada = false
		arana.direccion = Vector2.ZERO


func _letra(l: Label, tamano: int) -> void:
	l.add_theme_font_override("font", Trazo.LETRA)
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", Trazo.PAPEL)
	l.add_theme_color_override("font_outline_color", Trazo.TINTA)
	l.add_theme_constant_override("outline_size", 8)
