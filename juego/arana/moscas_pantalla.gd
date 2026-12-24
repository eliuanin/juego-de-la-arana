class_name MoscasPantalla
extends Control
## Las moscas que quedan, envueltas en seda y colgadas de un hilo debajo de las barras. Se hamacan
## apenas; las comidas dejan el hilo cortado.

const TAMANO := Vector2(12, 17)      # medio ancho y medio alto del capullo
## El hilo del que cuelgan: baja del mango de la katana, dobla en CODO y pasa por debajo de las barras.
const DESDE := Vector2(28, 66)
const CODO := Vector2(26, 150)
const HASTA := Vector2(258, 138)
const LUGARES := [0.50, 0.69, 0.85]
const CUELGA := [16.0, 12.0, 15.0]
const HILO := Color(0.55, 0.53, 0.56)
const CABEZA := Color(0.16, 0.15, 0.17)

var moscas: MoscasArana
var _reloj := 0.0
var _antes := MoscasArana.CUANTAS
var _empujon := 0.0
var _colgadas: Array[Colgada] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in MoscasArana.CUANTAS:
		var c := Colgada.new()
		c.cuelga = CUELGA[i]
		c.position = _en_hilo(LUGARES[i])
		_colgadas.append(c)
		add_child(c)


func _process(delta: float) -> void:
	_reloj += delta
	if moscas.quedan != _antes or moscas.falta > 0.0:
		_empujon = 1.0
	_antes = moscas.quedan
	_empujon = move_toward(_empujon, 0.0, delta * 0.7)
	var avisa := fmod(maxf(moscas.falta, 0.0), 0.12) > 0.06
	for i in _colgadas.size():
		# hamacarse es solo girar: no hace falta volver a dibujarlas
		_colgadas[i].rotation = 0.05 * sin(_reloj * 1.7 + i * 1.9) + 0.30 * _empujon * sin(_reloj * 6.7 + i * 1.9)
		_colgadas[i].poner(i < moscas.quedan, avisa)


func _draw() -> void:
	var hilo := PackedVector2Array()
	for i in 17:
		hilo.append(_en_hilo(i / 16.0))
	draw_polyline(hilo, Trazo.TINTA, 5.0, true)
	draw_polyline(hilo, Trazo.PAPEL, 2.0, true)
	_tecla(HASTA + Vector2(20, 0))


func _en_hilo(s: float) -> Vector2:
	return DESDE.lerp(CODO, s).lerp(CODO.lerp(HASTA, s), s)


func _tecla(c: Vector2) -> void:
	var caja := PackedVector2Array([c + Vector2(-11, -11), c + Vector2(11, -12), c + Vector2(12, 11), c + Vector2(-10, 12)])
	Trazo.forma(self, caja, Trazo.PAPEL, 2.0, 0.0)
	draw_string(Trazo.LETRA, c + Vector2(-Trazo.ancho("G", 16) * 0.5 + 0.5, 6), "G", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Trazo.TINTA)


## Una mosca con su pedacito de hilo, o el hilo cortado si ya se la comió.
class Colgada extends Node2D:
	var cuelga := 0.0
	var viva := true
	var avisa := false


	func poner(esta: bool, avisando: bool) -> void:
		if esta != viva or avisando != avisa:
			viva = esta
			avisa = avisando
			queue_redraw()


	func _draw() -> void:
		if viva:
			_mosca()
		else:
			_cortado()


	func _cortado() -> void:
		var resto := PackedVector2Array([Vector2.ZERO, Vector2(1, 5), Vector2(-2, 10), Vector2(2, 14)])
		draw_polyline(resto, Trazo.TINTA, 4.5, true)
		draw_polyline(resto, HILO, 1.8, true)


	## Cabeza abajo, como la deja una araña: el hilo sale de la punta del capullo.
	func _mosca() -> void:
		draw_line(Vector2.ZERO, Vector2(0, cuelga), Trazo.TINTA, 4.5, true)
		draw_line(Vector2.ZERO, Vector2(0, cuelga), Trazo.PAPEL, 1.8, true)
		var c := Vector2(0, cuelga + TAMANO.y)
		var cabeza := c + Vector2(0, TAMANO.y + 1)
		for lado: float in [-1.0, 1.0]:  # alas
			Trazo.forma(self, Trazo.ovalo(c + Vector2(11 * lado, 3), Vector2(5, 11), -0.45 * lado), Color(0.62, 0.66, 0.68), 2.0)
		Trazo.forma(self, Trazo.ovalo(cabeza, Vector2(7.5, 6.5)), CABEZA, 2.0)
		for lado: float in [-1.0, 1.0]:
			draw_colored_polygon(Trazo.ovalo(cabeza + Vector2(4.6 * lado, 1), Vector2(3.4, 4.2), 0.3 * lado), Trazo.ROJO)
			draw_circle(cabeza + Vector2(4.2 * lado, -0.6), 1.1, Trazo.PAPEL)
		var capullo := Trazo.ovalo(c, TAMANO)
		Trazo.forma(self, capullo, Trazo.PAPEL, 2.0, 0.0)
		draw_colored_polygon(Trazo.ovalo(c + Vector2(4.5, 2), Vector2(6, 13)), Trazo.PAPEL.lerp(HILO, 0.35))
		for h: float in [-0.62, -0.25, 0.12, 0.48, 0.78]:  # vueltas de hilo
			var medio := TAMANO.x * sqrt(1.0 - h * h) - 0.5
			var y := c.y + TAMANO.y * h
			draw_polyline(PackedVector2Array([Vector2(-medio, y - 2), Vector2(0, y + 2.4), Vector2(medio, y + 1)]), HILO.darkened(0.15), 1.6, true)
		Trazo.contorno(self, capullo, 4.0 if avisa else 2.0, Trazo.ROJO if avisa else Trazo.TINTA)
