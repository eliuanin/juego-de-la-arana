class_name BarraJefe
extends BarraVida
## La vida del jefe, abajo en el medio, con su nombre. Cada jefe tiene su forma: la cola del escorpión,
## que termina en el aguijón, o la caña de bambú del sapo, con su tambor. Para un jefe nuevo, sumar
## una Forma con su borde y su adorno.

enum Forma { LISA, COLA, BAMBU }

const LARGO := 560.0
## Desde el borde de abajo de la pantalla hasta el medio de la barra.
const ALTURA := 40.0
const PARTES := {Forma.LISA: 1, Forma.COLA: 9, Forma.BAMBU: 6}
const COLORES := {Forma.LISA: Color(0.55, 0.09, 0.08), Forma.COLA: Color(0.42, 0.50, 0.20), Forma.BAMBU: Color(0.32, 0.46, 0.26)}
const VENENO := Color(0.60, 0.72, 0.26)
## Envenenado, la barra se pone de este verde y late.
const ENVENENADA := Color(0.42, 0.78, 0.14)
const CAPARAZON := Color(0.12, 0.22, 0.30)

var nombre := ""
var forma := Forma.LISA


func late() -> bool:
	return vida.veneno > 0.0


func _draw() -> void:
	var pantalla := get_viewport_rect().size
	var origen := Vector2((pantalla.x - LARGO) * 0.5, pantalla.y - ALTURA)
	draw_set_transform(sacudida())
	if forma == Forma.COLA:
		_aguijon(origen + Vector2(LARGO, 0))
	var entera := Trazo.tira(origen, LARGO, _borde)
	Trazo.forma_tira(self, entera, Trazo.VACIO)
	Trazo.llenar(self, Trazo.tira(origen, LARGO, _borde, 0.0, _atras, 6.0), Trazo.PAPEL)
	var color: Color = COLORES[forma]
	if vida.veneno > 0.0:
		color = color.lerp(ENVENENADA, 0.75 + 0.2 * sin(_reloj * 5.0))
	var queda := parte()
	Trazo.llenar(self, Trazo.tira(origen, LARGO, _borde, 0.0, queda, 6.0), color)
	Trazo.llenar(self, Trazo.tira(origen, LARGO, _brillo, 0.0, queda), color.lerp(Color(1, 1, 0.8), 0.18))
	Trazo.llenar(self, Trazo.tira(origen, LARGO, _sombra, 0.0, queda), color.darkened(0.35))
	_uniones(origen)
	Trazo.contorno(self, entera)
	if forma == Forma.BAMBU:
		_hojas(origen + Vector2(LARGO, 0))
		_tambor(origen)
	var izquierda := origen.x + (24.0 if forma == Forma.BAMBU else 4.0)
	Trazo.escribir(self, Vector2(izquierda, origen.y - 21), nombre, 22)
	var n := numeros()
	Trazo.cifras(self, Vector2(origen.x + LARGO - 26.0 - Trazo.ancho_cifras(n, 16), origen.y - 20), n, 16)
	draw_set_transform(Vector2.ZERO)


func _borde(x: float) -> Vector2:
	var p := fposmod(x * PARTES[forma], 1.0)
	var alto := 10.0
	match forma:
		Forma.COLA:  # cada segmento, abombado
			alto = 7.0 + 5.0 * pow(sin(PI * p), 0.6)
		Forma.BAMBU:  # la caña, con los nudos salidos
			alto = 8.5 + 3.0 * pow(absf(2.0 * p - 1.0), 14.0)
	return Vector2(-alto, alto)


func _brillo(x: float) -> Vector2:
	var b := _borde(x)
	return Vector2(b.x * 0.62, b.x * 0.30)


func _sombra(x: float) -> Vector2:
	var b := _borde(x)
	return Vector2(b.y * 0.45, b.y)


func _uniones(origen: Vector2) -> void:
	for i in range(1, PARTES[forma]):
		var x: float = LARGO * i / PARTES[forma]
		var alto := _borde(float(i) / PARTES[forma]).y
		var arco := PackedVector2Array()
		for j in 7:
			var s := j / 3.0 - 1.0
			arco.append(origen + Vector2(x + 4.0 * (1.0 - s * s) - 2.0, alto * s))
		draw_polyline(arco, Trazo.TINTA, 3.0, true)


## La bolsa del veneno y la púa, al final de la cola.
func _aguijon(c: Vector2) -> void:
	var pua := PackedVector2Array()
	for p: Vector2 in [Vector2(24, -13), Vector2(38, -17), Vector2(50, -14), Vector2(58, -4), Vector2(60, 12), Vector2(52, 2), Vector2(43, -3), Vector2(30, -1)]:
		pua.append(c + p)
	Trazo.forma(self, pua, CAPARAZON.darkened(0.45))
	draw_polyline(PackedVector2Array([c + Vector2(38, -13), c + Vector2(48, -10), c + Vector2(54, -3)]), CAPARAZON.lightened(0.45), 2.0, true)
	Trazo.forma(self, Trazo.ovalo(c + Vector2(15, -3), Vector2(20, 15), -0.15), COLORES[Forma.COLA])
	draw_colored_polygon(Trazo.ovalo(c + Vector2(17, 5), Vector2(14, 5), -0.15), COLORES[Forma.COLA].darkened(0.35))
	draw_colored_polygon(Trazo.ovalo(c + Vector2(16, -10), Vector2(9, 3), -0.15), Color(0.80, 0.84, 0.62, 0.6))


func _tambor(c: Vector2) -> void:
	Trazo.forma(self, Trazo.ovalo(c, Vector2(22, 22)), Trazo.ROJO)
	for i in 12:  # las tachas
		draw_circle(c + Vector2.from_angle(TAU * i / 12.0) * 18.5, 1.6, Color(0.66, 0.54, 0.30))
	draw_colored_polygon(Trazo.ovalo(c, Vector2(15, 15)), Trazo.PAPEL)
	Trazo.contorno(self, Trazo.ovalo(c, Vector2(15, 15)))
	for i in 3:  # las tres comas del parche
		var a := TAU * i / 3.0
		var coma := PackedVector2Array()
		for j in 7:
			coma.append(c + Vector2.from_angle(a + j * 0.26) * (6.0 + j * 0.8))
		draw_circle(coma[0], 3.4, Trazo.TINTA)
		draw_polyline(coma, Trazo.TINTA, 2.2, true)


func _hojas(c: Vector2) -> void:
	for h: Array in [[-0.75, 34.0], [-0.1, 40.0], [0.55, 30.0]]:
		var lado := Vector2.from_angle(h[0])
		var cruza := lado.orthogonal()
		var hoja := PackedVector2Array([c - lado * 2.0, c + lado * h[1] * 0.35 + cruza * 5.5, c + lado * h[1], c + lado * h[1] * 0.35 - cruza * 5.5])
		Trazo.forma(self, hoja, COLORES[Forma.BAMBU].darkened(0.12), 2.5)
		draw_line(c + lado * 3.0, c + lado * h[1] * 0.8, Trazo.TINTA, 1.4, true)
