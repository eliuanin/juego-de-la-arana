class_name BarraEstamina
extends Control
## Las barras de seda y de estamina, colgadas abajo de la katana de la vida: dos trazos de pincel, cada
## uno con su dibujito. Las marcas muestran para cuántos dash o telarañas alcanza. Lo recién gastado
## queda un momento más claro y se va achicando.

enum Dibujo { RAYO, OVILLO }

## Donde empieza la primera, y cuánto baja la siguiente.
const LUGAR := Vector2(118, 86)
const BAJA := 24.0
const LARGO := 236.0
## Cuando no alcanza para un dash o una telaraña, la barra se pone de este color. Si se intenta igual, el borde parpadea.
const POCA := Color(0.86, 0.32, 0.24)

## [reserva, color, lo que cuesta usarla, dibujo], de arriba para abajo.
var barras: Array = []
var _atras: Array[float] = []
var _visto := []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func agregar(reserva: EstaminaArana, color: Color, costo: float, dibujo: Dibujo) -> void:
	barras.append([reserva, color, costo, dibujo])
	_atras.append(1.0)


func _process(delta: float) -> void:
	var ve := []
	for i in barras.size():
		var reserva: EstaminaArana = barras[i][0]
		var parte := reserva.parte()
		_atras[i] = parte if parte > _atras[i] else move_toward(_atras[i], parte, 0.6 * delta)
		ve.append_array([parte, _atras[i], _avisa(reserva)])
	if ve != _visto:  # se vuelve a dibujar solo si algo cambió
		_visto = ve
		queue_redraw()


func _avisa(reserva: EstaminaArana) -> bool:
	return fmod(maxf(reserva.falta, 0.0), 0.12) > 0.06


func _draw() -> void:
	for i in barras.size():
		var reserva: EstaminaArana = barras[i][0]
		var donde := LUGAR + Vector2(0, BAJA * i)
		var color: Color = barras[i][1] if reserva.alcanza(barras[i][2]) else POCA
		var entera := Trazo.tira(donde, LARGO, _borde)
		Trazo.forma_tira(self, entera, Trazo.VACIO, 2.5)
		Trazo.llenar(self, Trazo.tira(donde, LARGO, _borde, 0.0, _atras[i], 5.0), Trazo.PAPEL)
		var parte := reserva.parte()
		Trazo.llenar(self, Trazo.tira(donde, LARGO, _borde, 0.0, parte, 5.0), color)
		Trazo.llenar(self, Trazo.tira(donde, LARGO, _brillo, 0.02, parte - 0.01), color.lerp(Color.WHITE, 0.55))
		Trazo.llenar(self, Trazo.tira(donde, LARGO, _sombra, 0.0, parte), color.darkened(0.28))
		for n in range(1, ceili(EstaminaArana.MAXIMO / barras[i][2])):
			var x: float = barras[i][2] * n / EstaminaArana.MAXIMO
			var b := _borde(x)
			draw_line(donde + Vector2(x * LARGO + 2.0, b.x), donde + Vector2(x * LARGO - 2.0, b.y), Color(Trazo.TINTA, 0.75), 2.0, true)
		var avisa := _avisa(reserva)
		Trazo.contorno(self, entera, 4.0 if avisa else 2.0, Trazo.PAPEL if avisa else Trazo.TINTA)
		var c := donde + Vector2(-16, 0)
		if barras[i][3] == Dibujo.RAYO:
			_rayo(c, color)
		else:
			_ovillo(c, color)


## Una pincelada: arranca cargada y termina en punta.
func _borde(x: float) -> Vector2:
	var alto := 6.5 * (0.55 + 0.45 * minf(x / 0.04, 1.0)) * (1.0 - 0.35 * x)
	var punta := sqrt(clampf((1.0 - x) / 0.07, 0.0, 1.0))
	return Vector2(-alto + 0.7 * sin(x * 21.0), alto + 0.6 * sin(x * 17.0 + 1.0)) * punta


func _brillo(x: float) -> Vector2:
	var b := _borde(x)
	return Vector2(lerpf(b.x, b.y, 0.20), lerpf(b.x, b.y, 0.36))


func _sombra(x: float) -> Vector2:
	var b := _borde(x)
	return Vector2(lerpf(b.x, b.y, 0.74), b.y)


func _rayo(c: Vector2, color: Color) -> void:
	var puntos := PackedVector2Array()
	for p: Vector2 in [Vector2(3, -11), Vector2(-7, 2), Vector2(-1, 2), Vector2(-4, 11), Vector2(7, -3), Vector2(1, -3)]:
		puntos.append(c + p)
	Trazo.forma(self, puntos, color, 2.5)


func _ovillo(c: Vector2, color: Color) -> void:
	Trazo.forma(self, Trazo.ovalo(c, Vector2(8.5, 8.5)), color, 2.5)
	for r: Array in [[-4.0, 0.5], [0.0, 0.5], [4.0, 0.5]]:
		var medio: float = sqrt(72.0 - r[0] * r[0]) - 1.0
		var lado := Vector2.from_angle(-r[1])
		var corre: Vector2 = lado.orthogonal() * r[0]
		draw_line(c + corre - lado * medio, c + corre + lado * medio, Trazo.TINTA, 1.4, true)
