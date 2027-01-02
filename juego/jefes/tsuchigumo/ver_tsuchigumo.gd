extends Node3D
## Para mirar a la tsuchigumo con F6, en la pecera vacía. Todavía no pelea ni hace daño.
## 1: camina o se queda quieta. 2: la katana sale del lomo y la agarra (fase 2). 3: tajo. 4: vuelve a la fase 1.

const TECLAS := "1 caminar    2 sacar la katana    3 tajo    4 volver a la fase 1"

@onready var jefe: ModeloTsuchigumo = $Tsuchigumo


func _ready() -> void:
	_mostrar_teclas()


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if not tecla.pressed or tecla.echo:
		return
	match tecla.physical_keycode:
		KEY_1:
			jefe.caminando = not jefe.caminando
		KEY_2:
			jefe.arrancar()
		KEY_3:
			if jefe.fase == 2:
				jefe.hacer("tajo")
		KEY_4:
			jefe.poner_fase(1)


## Abajo, qué hace cada tecla. Es solo para mirar el modelo: en la pelea no va ningún texto.
func _mostrar_teclas() -> void:
	var letras := Label.new()
	letras.text = TECLAS
	letras.add_theme_font_override("font", Trazo.LETRA)
	letras.add_theme_font_size_override("font_size", 20)
	letras.add_theme_color_override("font_color", Trazo.PAPEL)
	letras.add_theme_color_override("font_outline_color", Trazo.TINTA)
	letras.add_theme_constant_override("outline_size", 6)
	letras.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	letras.grow_horizontal = Control.GROW_DIRECTION_BOTH
	letras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var capa := CanvasLayer.new()
	capa.name = "Teclas"
	capa.add_child(letras)
	add_child(capa)
