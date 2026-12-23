class_name MoscasPantalla
extends Control
## Las moscas que quedan, arriba de las barras de seda y estamina. Las comidas quedan como una sombra.

const TAMANO := Vector2(15, 21)      # medio ancho y medio alto del capullo
const PASO := 46.0
## Desde el borde izquierdo y desde el de abajo hasta el centro de la primera.
const LUGAR := Vector2(46, 122)
const TINTA := BarraEstamina.TINTA
const PAPEL := BarraEstamina.PAPEL
const HILO := Color(0.62, 0.58, 0.68)

var moscas: MoscasArana


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var y := get_viewport_rect().size.y - LUGAR.y
	var avisa := fmod(maxf(moscas.falta, 0.0), 0.12) > 0.06
	for i in MoscasArana.CUANTAS:
		_mosca(Vector2(LUGAR.x + i * PASO, y), i < moscas.quedan, avisa)
	var letra := Vector2(LUGAR.x + MoscasArana.CUANTAS * PASO - 14.0, y + 8.0)
	var fuente := get_theme_default_font()
	draw_string_outline(fuente, letra, "G", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, TINTA)
	draw_string(fuente, letra, "G", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PAPEL)


func _mosca(c: Vector2, queda: bool, avisa: bool) -> void:
	var borde := PAPEL if avisa else TINTA
	if not queda:
		_ovalo(c, TAMANO + Vector2(3, 3), 0.0, Color(borde, 0.55))
		_ovalo(c, TAMANO, 0.0, Color(PAPEL, 0.18))
		return
	for lado: float in [-1.0, 1.0]:  # alas
		_ovalo(c + Vector2(13 * lado, -7), Vector2(13, 7), 0.6 * lado, borde)
		_ovalo(c + Vector2(13 * lado, -7), Vector2(10, 4), 0.6 * lado, Color(0.81, 0.89, 0.93))
	var cabeza := c + Vector2(0, -TAMANO.y - 1)
	draw_circle(cabeza, 11, borde)
	draw_circle(cabeza, 8, Color(0.23, 0.20, 0.27))
	for lado: float in [-1.0, 1.0]:
		draw_circle(cabeza + Vector2(5 * lado, -2), 4, Color(0.78, 0.20, 0.17))
	_ovalo(c, TAMANO + Vector2(3, 3), 0.0, borde)
	_ovalo(c, TAMANO, 0.0, PAPEL)
	for h: float in [-0.55, -0.1, 0.35, 0.72]:  # vueltas de hilo
		var ancho := TAMANO.x * sqrt(1.0 - h * h) - 1.0
		var alto := c.y + TAMANO.y * h
		draw_line(Vector2(c.x - ancho, alto + 3), Vector2(c.x + ancho, alto - 3), HILO, 2.0, true)


func _ovalo(c: Vector2, medio: Vector2, giro: float, color: Color) -> void:
	var puntos := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		puntos.append(c + (Vector2(cos(a), sin(a)) * medio).rotated(giro))
	draw_colored_polygon(puntos, color)
