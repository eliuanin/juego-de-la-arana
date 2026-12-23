class_name BarraEstamina
extends Control
## La barra de estamina, abajo a la izquierda, con los mismos colores de tinta y papel que los textos.
## Lo recién gastado queda un momento más claro y se va achicando, así se ve cuánto costó.

const ANCHO := 260.0
const ALTO := 14.0
const BORDE := 3.0
## Distancia al borde izquierdo y al de abajo de la pantalla.
const MARGEN := Vector2(24, 28)
const TINTA := Color(0.106, 0.071, 0.094)
const PAPEL := Color(1, 0.97, 0.88)
const LLENA := Color(0.96, 0.78, 0.26)
## Cuando no alcanza para un dash, se pone de este color.
const POCA := Color(0.86, 0.32, 0.24)

var estamina: EstaminaArana
var _atras := 1.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not estamina:
		return
	var parte := estamina.parte()
	_atras = parte if parte > _atras else move_toward(_atras, parte, 0.6 * delta)
	queue_redraw()


func _draw() -> void:
	if not estamina:
		return
	var parte := estamina.parte()
	var donde := Vector2(MARGEN.x, size.y - MARGEN.y - ALTO)
	draw_rect(Rect2(donde - Vector2.ONE * BORDE, Vector2(ANCHO, ALTO) + Vector2.ONE * BORDE * 2.0), TINTA)
	draw_rect(Rect2(donde, Vector2(ANCHO, ALTO)), TINTA.lerp(PAPEL, 0.25))
	draw_rect(Rect2(donde, Vector2(ANCHO * _atras, ALTO)), PAPEL)
	draw_rect(Rect2(donde, Vector2(ANCHO * parte, ALTO)), LLENA if estamina.actual >= EstaminaArana.DASH else POCA)
