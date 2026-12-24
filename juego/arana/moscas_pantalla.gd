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
const HILO := Color(0.62, 0.60, 0.58)
const SEDA := Color(0.66, 0.62, 0.54)      # seda vieja, color hueso
const CABEZA := Color(0.10, 0.09, 0.10)
const OJO := Color(0.26, 0.03, 0.04)
const MANCHA := Color(0.24, 0.12, 0.08, 0.55)   # seda manchada, vieja
const ALA := Color(0.42, 0.44, 0.46, 0.55)
const PATA := Color(0.07, 0.06, 0.07)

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
	draw_polyline(hilo, Trazo.TINTA, 3.0, true)
	draw_polyline(hilo, HILO, 1.2, true)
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
		var resto := PackedVector2Array([Vector2.ZERO, Vector2(1, 5), Vector2(-2, 10), Vector2(1, 13), Vector2(-1, 16)])
		draw_polyline(resto, Trazo.TINTA, 3.0, true)
		draw_polyline(resto, HILO, 1.2, true)
		for lado: float in [-1.0, 1.0]:  # hebras sueltas
			draw_line(Vector2(0, 13), Vector2(3.5 * lado, 18), Color(HILO, 0.6), 1.0, true)


	## Cabeza abajo, como la deja una araña: un capullo de seda vieja, ajustado y en punta arriba, con
	## la mosca asomando abajo: ojos rojos grandes, alas rotas y patitas dobladas que se escapan.
	func _mosca() -> void:
		draw_line(Vector2.ZERO, Vector2(0, cuelga), Trazo.TINTA, 3.0, true)
		draw_line(Vector2.ZERO, Vector2(0, cuelga), HILO, 1.2, true)
		var c := Vector2(0, cuelga + TAMANO.y)
		var abajo := c.y + TAMANO.y
		var cabeza := Vector2(0, abajo + 3)
		for lado: float in [-1.0, 1.0]:
			_ala(Vector2(5 * lado, abajo - 5), lado)
		for lado: float in [-1.0, 1.0]:  # patitas dobladas
			for k in 3:
				var base := Vector2(4.5 * lado, abajo - 3 - k * 3.5)
				var codo := base + Vector2((5 + k) * lado, -2 + k)
				draw_polyline(PackedVector2Array([base, codo, codo + Vector2(2 * lado, 4 - k)]), PATA, 1.2, true)
		var capullo := _gota(c)
		Trazo.forma(self, capullo, SEDA, 2.0, 0.0)
		draw_colored_polygon(_gota(c + Vector2(4, 1), 0.45), SEDA.darkened(0.25))  # sombra de un costado
		draw_colored_polygon(Trazo.ovalo(c + Vector2(-2.5, TAMANO.y * 0.55), Vector2(5.5, 4.0), 0.4), MANCHA)
		draw_colored_polygon(Trazo.ovalo(c + Vector2(3.0, -TAMANO.y * 0.2), Vector2(2.0, 3.0), -0.3), MANCHA)
		_vueltas(c)
		Trazo.contorno(self, capullo, 3.0 if avisa else 1.5, Trazo.ROJO.lightened(0.2) if avisa else Trazo.TINTA)
		# la cabeza: casi todo ojo
		draw_colored_polygon(Trazo.ovalo(cabeza, Vector2(6.5, 5.5)), CABEZA)
		for lado: float in [-1.0, 1.0]:
			var ojo := Trazo.ovalo(cabeza + Vector2(3.8 * lado, 0.5), Vector2(3.6, 4.6), 0.25 * lado)
			draw_colored_polygon(ojo, OJO)
			Trazo.contorno(self, ojo, 1.2)
			draw_circle(cabeza + Vector2(3.0 * lado, -1.4), 0.8, Color(Trazo.PAPEL, 0.7))
		draw_line(cabeza + Vector2(0, 5), cabeza + Vector2(0.5, 9), PATA, 1.3, true)  # la trompa
		draw_circle(cabeza + Vector2(0.5, 9.5), 1.2, PATA)


	## El capullo, ancho abajo y en punta arriba, donde se ata el hilo.
	func _gota(c: Vector2, escala := 1.0) -> PackedVector2Array:
		var puntos := PackedVector2Array()
		for i in 28:
			var a := TAU * i / 28.0
			var y := -cos(a)
			var medio := TAMANO.x * sin(a) * (0.62 + 0.38 * (y + 1.0) * 0.5)
			puntos.append(c + Vector2(medio, y * TAMANO.y) * escala)
		return puntos


	## Las vueltas de seda, cruzadas y desparejas, como hechas a las apuradas.
	func _vueltas(c: Vector2) -> void:
		for h: float in [-0.70, -0.42, -0.12, 0.18, 0.46, 0.72]:
			var y := c.y + TAMANO.y * h
			var medio := TAMANO.x * sqrt(1.0 - h * h) * (0.62 + 0.19 * (h + 1.0)) - 0.6
			var cae := 3.0 if int((h + 1.0) * 10.0) % 2 == 0 else -3.0
			draw_line(Vector2(-medio, y - cae * 0.5), Vector2(medio, y + cae * 0.5), Color(Trazo.TINTA, 0.45), 1.0, true)
			draw_line(Vector2(-medio, y - cae * 0.5 - 1.0), Vector2(medio, y + cae * 0.5 - 1.0), Color(Trazo.PAPEL, 0.35), 0.8, true)


	## Un ala humeada y rota, con sus venas, saliendo de costado.
	func _ala(raiz: Vector2, lado: float) -> void:
		var forma := PackedVector2Array()
		var borde := [Vector2(0, 0), Vector2(7, -8), Vector2(14, -12), Vector2(18, -8), Vector2(15, -4), Vector2(18, 0), Vector2(13, 4), Vector2(10, 1), Vector2(6, 5)]
		for p: Vector2 in borde:
			forma.append(raiz + Vector2(p.x * lado, p.y))
		draw_colored_polygon(forma, ALA)
		Trazo.contorno(self, forma, 1.2, Color(Trazo.TINTA, 0.8))
		for v: Vector2 in [Vector2(16, -9), Vector2(16, -2), Vector2(11, 3)]:
			draw_line(raiz, raiz + Vector2(v.x * lado, v.y), Color(Trazo.TINTA, 0.55), 0.8, true)
