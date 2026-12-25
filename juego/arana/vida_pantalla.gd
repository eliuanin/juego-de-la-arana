class_name VidaPantalla
extends BarraVida
## La vida de la araña, arriba a la izquierda: su katana. La hoja roja es la vida que queda.

## Donde nace la hoja, justo después de la guarda.
const HOJA := Vector2(112, 50)
const LARGO := 330.0
const ORO := Color(0.66, 0.54, 0.30)    # latón viejo
const MANGO := Color(0.26, 0.08, 0.08)
## Con menos que esto la hoja late.
const POCA := 0.3
## Envenenada, la hoja se pone verde y late despacio.
const VENENO := Color(0.42, 0.72, 0.16)

var _hoja := Trazo.Tira.new(HOJA, LARGO, _borde)
var _hoja_lomo := Trazo.Tira.new(HOJA, LARGO, _lomo)
var _hoja_temple := Trazo.Tira.new(HOJA, LARGO, _temple)


func late() -> bool:
	return parte() <= POCA or vida.veneno > 0.0


func _draw() -> void:
	draw_set_transform(sacudida())
	_mango()
	var entera := _hoja.pedazo()
	Trazo.forma_tira(self, entera, Trazo.VACIO)
	var queda := parte()
	Trazo.llenar(self, _hoja.pedazo(0.0, _atras, 7.0), Trazo.PAPEL)
	var rojo := Trazo.ROJO
	if parte() <= POCA:
		rojo = rojo.lerp(Color(0.80, 0.30, 0.20), 0.5 + 0.5 * sin(_reloj * 9.0))
	if vida.veneno > 0.0:
		rojo = rojo.lerp(VENENO, 0.7 + 0.15 * sin(_reloj * 4.0))
	Trazo.llenar(self, _hoja.pedazo(0.0, queda, 7.0), rojo)
	Trazo.llenar(self, _hoja_lomo.pedazo(0.0, queda, 2.0), rojo.darkened(0.35))
	Trazo.llenar(self, _hoja_temple.pedazo(0.0, queda), rojo.lerp(Trazo.PAPEL, 0.25))
	Trazo.contorno(self, entera)
	# la guarda y el metal que abraza la hoja
	Trazo.forma(self, PackedVector2Array([HOJA + Vector2(-3, -12), HOJA + Vector2(12, -11), HOJA + Vector2(12, 11), HOJA + Vector2(-3, 12)]), ORO.darkened(0.25), 2.0, 0.0)
	Trazo.forma(self, Trazo.ovalo(HOJA + Vector2(-6, 0), Vector2(6, 23)), ORO, 2.5)
	draw_colored_polygon(Trazo.ovalo(HOJA + Vector2(-8, -4), Vector2(1.6, 13)), ORO.lightened(0.5))
	Trazo.cifras(self, HOJA + Vector2(24, 6), numeros(), 16)
	draw_set_transform(Vector2.ZERO)


## La hoja: apenas curva, y el filo sube a buscar la punta.
func _borde(x: float) -> Vector2:
	var curva := -15.0 * x * x
	var punta := clampf((x - 0.90) / 0.10, 0.0, 1.0)
	return Vector2(curva - 10.0, curva - 10.0 + 20.0 * (1.0 - punta * punta))


func _lomo(x: float) -> Vector2:
	var b := _borde(x)
	return Vector2(b.x, minf(b.x + 5.0, b.y))


## La línea ondulada del temple, contra el filo.
func _temple(x: float) -> Vector2:
	var b := _borde(x)
	return Vector2(maxf(b.x, b.y - 5.0 - 1.8 * sin(x * 62.0) - 1.0 * sin(x * 27.0)), b.y)


func _mango() -> void:
	var desde := HOJA + Vector2(-88, 0)
	var puntos := PackedVector2Array([desde + Vector2(0, -5), desde + Vector2(40, -8), desde + Vector2(80, -9),
			desde + Vector2(80, 9), desde + Vector2(40, 9), desde + Vector2(0, 12)])
	Trazo.forma(self, puntos, MANGO)
	for i in 4:  # los rombos que deja la cinta
		var c := desde + Vector2(17 + i * 17, 2.2 - i * 0.6)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 0), c + Vector2(0, -5.5), c + Vector2(7, 0), c + Vector2(0, 5.5)]), Trazo.PAPEL)
		draw_circle(c, 1.8, ORO.darkened(0.3))
	Trazo.contorno(self, puntos)
	Trazo.forma(self, PackedVector2Array([desde + Vector2(-5, -8), desde + Vector2(4, -8), desde + Vector2(4, 14), desde + Vector2(-5, 13)]), ORO, 2.5)
