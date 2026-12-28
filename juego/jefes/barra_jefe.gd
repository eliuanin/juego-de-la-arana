class_name BarraJefe
extends BarraVida
## La vida del jefe, abajo en el medio, con su nombre. Cada jefe tiene su forma: la cola del escorpión,
## que termina en el aguijón, o la lengua del sapo, que sale de su tambor y termina en la punta pegajosa.
## Para un jefe nuevo, sumar una Forma con su borde y su adorno.

enum Forma { LISA, COLA, LENGUA }

const LARGO := 560.0
## Desde el borde de abajo de la pantalla hasta el medio de la barra.
const ALTURA := 40.0
const PARTES := {Forma.LISA: 1, Forma.COLA: 9, Forma.LENGUA: 1}
const COLORES := {Forma.LISA: Color(0.55, 0.09, 0.08), Forma.COLA: Color(0.42, 0.50, 0.20), Forma.LENGUA: Color(0.74, 0.20, 0.30)}
const VENENO := Color(0.60, 0.72, 0.26)
## Envenenado, la barra se pone de este verde y late.
const ENVENENADA := Color(0.42, 0.78, 0.14)
const CAPARAZON := Color(0.12, 0.22, 0.30)
## Los colores de la lengua, los mismos que la que tira (jefes/sapo/lengua.gdshader).
const LENGUA_CLARA := Color(0.93, 0.42, 0.36)
const LENGUA_HONDA := Color(0.43, 0.08, 0.21)
const BOTON := Color(1.0, 0.78, 0.55)
const BABA := Color(1.0, 0.96, 0.90)
## Desde dónde (0 a 1) empieza la punta redonda de la lengua.
const PUNTA := 0.925

var nombre := ""
var forma := Forma.LISA
var _entera: Trazo.Tira
var _luz: Trazo.Tira
var _oscura: Trazo.Tira


func _ready() -> void:
	super()
	var paso := 2.0 if forma == Forma.LENGUA else 6.0
	_entera = Trazo.Tira.new(Vector2.ZERO, LARGO, _borde, paso)
	_luz = Trazo.Tira.new(Vector2.ZERO, LARGO, _brillo, paso)
	_oscura = Trazo.Tira.new(Vector2.ZERO, LARGO, _sombra, paso)


func numeros() -> String:
	return "%d  ·  %d" % [ceili(vida.actual * Vida.ESCALA_VISTA), roundi(vida.maxima * Vida.ESCALA_VISTA)]


func late() -> bool:
	return vida.veneno > 0.0


func _draw() -> void:
	var pantalla := get_viewport_rect().size
	var origen := Vector2((pantalla.x - LARGO) * 0.5, pantalla.y - ALTURA)
	draw_set_transform(sacudida())
	if forma == Forma.COLA:
		_aguijon(origen + Vector2(LARGO, 0))
	for tira: Trazo.Tira in [_entera, _luz, _oscura]:
		tira.origen = origen
	var entera := _entera.pedazo()
	Trazo.forma_tira(self, entera, Trazo.VACIO)
	Trazo.llenar(self, _entera.pedazo(0.0, _atras, 6.0), Trazo.PAPEL)
	var color: Color = COLORES[forma]
	if vida.veneno > 0.0:
		color = color.lerp(ENVENENADA, 0.75 + 0.2 * sin(_reloj * 5.0))
	var brillo := color.lerp(Color(1, 1, 0.8), 0.18)
	var sombra := color.darkened(0.35)
	if forma == Forma.LENGUA:  # carne mojada: brillo rosado y sombra morada, como la que tira
		brillo = color.lerp(LENGUA_CLARA, 0.45)
		sombra = LENGUA_HONDA.lerp(color, 0.35)
	var queda := parte()
	Trazo.llenar(self, _entera.pedazo(0.0, queda, 6.0), color)
	Trazo.llenar(self, _luz.pedazo(0.0, queda), brillo)
	Trazo.llenar(self, _oscura.pedazo(0.0, queda), sombra)
	_uniones(origen)
	if forma == Forma.LENGUA:
		_carne(origen, queda)
	Trazo.contorno(self, entera)
	if forma == Forma.LENGUA:
		_baba(origen + Vector2(LARGO * (PUNTA + 1.0) * 0.5, 0), queda)
		_tambor(origen)
	var izquierda := origen.x + (24.0 if forma == Forma.LENGUA else 4.0)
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
		Forma.LENGUA:
			return _lengua(x)
	return Vector2(-alto, alto)


## La lengua sale finita de la boca, se va ensanchando con una onda blanda, se angosta en el cuello y
## termina en la punta redonda y pegajosa.
func _lengua(x: float) -> Vector2:
	var cuerpo := lerpf(6.5, 10.0, minf(x / 0.85, 1.0)) + 0.7 * sin(x * TAU * 4.5)
	cuerpo = lerpf(cuerpo, 6.5, smoothstep(0.86, 0.95, x))  # el cuello, antes de la punta
	if x > 0.965:
		cuerpo = 0.0
	var punta := 0.0
	if x > PUNTA:
		var t := (x - PUNTA) / (1.0 - PUNTA) * 2.0 - 1.0
		punta = 15.0 * sqrt(maxf(1.0 - t * t, 0.0))
	var alto := maxf(cuerpo, punta)
	return Vector2(-alto * 1.05, alto * 0.95)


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


## Lo que la hace carne, solo en la parte que queda: los pliegues que la cruzan, el surco del medio,
## los botones de arriba y el brillo mojado cortado en tramos.
func _carne(origen: Vector2, queda: float) -> void:
	var hasta := queda * LARGO - 5.0
	var pliegue := LENGUA_HONDA.lerp(COLORES[Forma.LENGUA], 0.25)
	var x := 30.0
	while x < minf(hasta, LARGO * 0.88):
		var b := _borde(x / LARGO)
		var arco := PackedVector2Array()
		for j in 7:
			var s := j / 3.0 - 1.0
			arco.append(origen + Vector2(x - 5.0 * (1.0 - s * s), lerpf(b.x, b.y, (s + 1.0) * 0.5) * 0.8))
		draw_polyline(arco, pliegue, 1.8, true)
		x += 47.0 + 9.0 * sin(x * 0.13)
	var surco := PackedVector2Array()
	x = 26.0
	while x < minf(hasta, LARGO * (PUNTA + 0.02)):
		surco.append(origen + Vector2(x, 0.8 + 0.7 * sin(x * 0.045)))
		x += 6.0
	if surco.size() > 1:
		draw_polyline(surco, Color(LENGUA_HONDA, 0.7), 1.6, true)
	for i in 30:  # los botones, una hilera despareja de cada lado del surco
		var bx := 34.0 + i * 17.5 + 5.0 * sin(i * 2.3)
		if bx > minf(hasta, LARGO * 0.9):
			break
		var arriba := i % 2 == 0
		var b := _borde(bx / LARGO)
		var c := origen + Vector2(bx, (b.x if arriba else b.y) * (0.48 + 0.1 * sin(i * 5.3)))
		var r := 1.5 + 0.5 * sin(i * 3.7)
		if arriba:
			draw_circle(c + Vector2(0, 0.6), r * 1.3, Color(LENGUA_HONDA, 0.6))
			draw_circle(c, r, BOTON)
		else:
			draw_circle(c, r * 0.8, Color(LENGUA_HONDA, 0.45))
	x = 40.0
	while x < hasta - 12.0:  # el brillo mojado
		var largo := minf(26.0 + 10.0 * sin(x * 0.07), hasta - x)
		var brillo := PackedVector2Array()
		for j in 5:
			var bx := x + largo * j / 4.0
			brillo.append(origen + Vector2(bx, _borde(bx / LARGO).x * 0.66))
		draw_polyline(brillo, Color(BABA, 0.8), 2.0, true)
		x += largo + 38.0 + 14.0 * sin(x * 0.05)


## La punta pegajosa: el brillo y la baba que cuelga. Solo si la punta todavía está.
func _baba(c: Vector2, queda: float) -> void:
	if queda < 1.0 - (1.0 - PUNTA) * 0.4:
		return
	draw_colored_polygon(Trazo.ovalo(c + Vector2(-4, -6), Vector2(7, 3.2), -0.3), Color(BABA, 0.8))
	draw_circle(c + Vector2(5, -8), 1.8, Color(BABA, 0.9))
	var hilo := PackedVector2Array()
	for j in 6:
		var s := j / 5.0
		hilo.append(c + Vector2(3.0 + 2.0 * s * s, 13.0 + 11.0 * s))
	draw_polyline(hilo, Color(BABA, 0.7), 2.0, true)
	var gota := Trazo.ovalo(c + Vector2(5, 26), Vector2(3.8, 4.4))
	Trazo.forma(self, gota, Color(BABA.lerp(LENGUA_CLARA, 0.25), 0.9), 1.6, 0.0)
	draw_circle(c + Vector2(4, 25), 0.9, Color(1, 1, 1, 0.9))
