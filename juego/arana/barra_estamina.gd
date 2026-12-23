class_name BarraEstamina
extends Control
## Las barras de estamina (abajo) y de seda (arriba de esa), abajo a la izquierda, con la misma
## tinta que los textos. Lo recién gastado queda un momento más claro y se va achicando.
## Se mide con el tamaño de la ventana, así no se va de la pantalla con ninguna resolución.

const ANCHO := 260.0
const ALTO := 14.0
const BORDE := 3.0
const ENTRE := 10.0
## Distancia al borde izquierdo y al de abajo de la pantalla.
const MARGEN := Vector2(24, 28)
const TINTA := Color(0.106, 0.071, 0.094)
const PAPEL := Color(1, 0.97, 0.88)
## Cuando no alcanza para un dash o una telaraña, la barra se pone de este color. Si se intenta igual, el borde parpadea.
const POCA := Color(0.86, 0.32, 0.24)

## [reserva, color, lo que cuesta usarla], de abajo para arriba.
var barras: Array = []
var _atras: Array[float] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func agregar(reserva: EstaminaArana, color: Color, costo: float) -> void:
	barras.append([reserva, color, costo])
	_atras.append(1.0)


func _process(delta: float) -> void:
	for i in barras.size():
		var parte: float = (barras[i][0] as EstaminaArana).parte()
		_atras[i] = parte if parte > _atras[i] else move_toward(_atras[i], parte, 0.6 * delta)
	queue_redraw()


func _draw() -> void:
	var pantalla := get_viewport_rect().size
	for i in barras.size():
		var reserva: EstaminaArana = barras[i][0]
		var donde := Vector2(MARGEN.x, pantalla.y - MARGEN.y - ALTO - i * (ALTO + BORDE * 2.0 + ENTRE))
		draw_rect(Rect2(donde - Vector2.ONE * BORDE, Vector2(ANCHO, ALTO) + Vector2.ONE * BORDE * 2.0), PAPEL if fmod(maxf(reserva.falta, 0.0), 0.12) > 0.06 else TINTA)
		draw_rect(Rect2(donde, Vector2(ANCHO, ALTO)), TINTA.lerp(PAPEL, 0.25))
		draw_rect(Rect2(donde, Vector2(ANCHO * _atras[i], ALTO)), PAPEL)
		draw_rect(Rect2(donde, Vector2(ANCHO * reserva.parte(), ALTO)), barras[i][1] if reserva.alcanza(barras[i][2]) else POCA)
