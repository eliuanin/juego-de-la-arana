class_name Trazo
## Lo que comparten las barras de la pantalla: los colores, la letra y cómo se dibuja una forma con
## borde fino y un filo apenas más claro afuera, para que se lea igual en un terrario claro o en uno oscuro.
## Estilo sobrio, de hierro y hueso: líneas finas, colores apagados y letra con serifa.

const TINTA := Color(0.05, 0.045, 0.05)
const PAPEL := Color(0.84, 0.80, 0.70)
const VACIO := Color(0.11, 0.105, 0.11)
const ROJO := Color(0.55, 0.09, 0.08)
const LETRA := preload("res://interfaz/liberation_serif.ttf")
## Los números de las barras, con su propia letra y un poco separados.
static var NUMEROS: FontVariation = _numeros()
## Cuánto más finas que el grosor pedido salen las líneas (antes eran trazos gruesos de historieta).
const FINO := 0.4


## Una forma entera: filo de papel, tinta y color.
static func forma(c: CanvasItem, puntos: PackedVector2Array, color: Color, tinta := 3.0, filo := 1.5) -> void:
	_bordes(c, puntos, tinta, filo)
	c.draw_colored_polygon(puntos, color)


## Lo mismo para un pedazo de una Tira.
static func forma_tira(c: CanvasItem, puntos: PackedVector2Array, color: Color, tinta := 3.0) -> void:
	_bordes(c, puntos, tinta, 1.5)
	llenar(c, puntos, color)


static func _bordes(c: CanvasItem, puntos: PackedVector2Array, tinta: float, filo: float) -> void:
	var vuelta := cerrar(puntos)
	tinta *= FINO
	if filo > 0.0:
		c.draw_polyline(vuelta, Color(PAPEL, 0.22), (tinta + filo * FINO) * 2.0, true)
	c.draw_polyline(vuelta, TINTA, tinta * 2.0, true)


## Solo la línea de tinta, para tapar el borde del color después de llenar.
static func contorno(c: CanvasItem, puntos: PackedVector2Array, grosor := 2.0, color := TINTA) -> void:
	c.draw_polyline(cerrar(puntos), color, maxf(grosor * 0.55, 1.0), true)


## Llena un pedazo de barra de una Tira. Va por columnas, así las puntas finitas también se llenan.
static func llenar(c: CanvasItem, puntos: PackedVector2Array, color: Color) -> void:
	if puntos.is_empty():
		return
	var ultimo := puntos.size() - 1
	var orden := PackedInt32Array()
	@warning_ignore("integer_division")
	for i in puntos.size() / 2 - 1:
		orden.append_array([i, i + 1, ultimo - i, i + 1, ultimo - i - 1, ultimo - i])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), orden, puntos, PackedColorArray([color]))


static func ovalo(centro: Vector2, medio: Vector2, giro := 0.0) -> PackedVector2Array:
	var puntos := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		puntos.append(centro + (Vector2(cos(a), sin(a)) * medio).rotated(giro))
	return puntos


static func cerrar(puntos: PackedVector2Array) -> PackedVector2Array:
	var vuelta := puntos.duplicate()
	vuelta.append(puntos[0])
	return vuelta


static func escribir(c: CanvasItem, donde: Vector2, texto: String, tamano: int, color := PAPEL) -> void:
	c.draw_string_outline(LETRA, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, 4, Color(TINTA, 0.85))
	c.draw_string(LETRA, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, color)


static func _numeros() -> FontVariation:
	var f := FontVariation.new()
	f.base_font = preload("res://interfaz/caladea.ttf")
	f.spacing_glyph = 1
	return f


## Los números (vida que queda / total), más chicos y en tono hueso.
static func cifras(c: CanvasItem, donde: Vector2, texto: String, tamano: int) -> void:
	c.draw_string_outline(NUMEROS, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, 4, Color(TINTA, 0.85))
	c.draw_string(NUMEROS, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, PAPEL.darkened(0.08))


static func ancho_cifras(texto: String, tamano: int) -> float:
	return NUMEROS.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x


static func ancho(texto: String, tamano: int) -> float:
	return LETRA.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x


## Una barra acostada con forma propia. La forma se mide una sola vez, al crearla: así redibujarla mientras
## se vacía cuesta poco. "borde" recibe el lugar (0 a 1) y devuelve la altura de arriba y la de abajo.
class Tira:
	var origen: Vector2
	var _largo: float
	var _paso: float
	var _medida := PackedVector2Array()  # las dos alturas, una por píxel


	## "paso" es cada cuántos píxeles va un punto: más chico para una punta redonda.
	func _init(desde_donde: Vector2, largo: float, borde: Callable, paso := 6.0) -> void:
		origen = desde_donde
		_largo = largo
		_paso = paso
		var pixeles := ceili(largo)
		for i in pixeles + 1:
			_medida.append(borde.call(float(i) / pixeles))


	## Lo que va de "desde" a "hasta" (0 a 1). "sesgo" inclina el corte del final, en píxeles.
	func pedazo(desde := 0.0, hasta := 1.0, sesgo := 0.0) -> PackedVector2Array:
		var puntos := PackedVector2Array()
		if hasta - desde < 0.004:
			return puntos
		var pasos := maxi(2, ceili((hasta - desde) * _largo / _paso))
		puntos.resize((pasos + 1) * 2)
		for i in pasos + 1:
			var s := float(i) / pasos
			var abajo := lerpf(desde, hasta, s)
			var arriba := clampf(abajo + sesgo * s / _largo, 0.0, 1.0)
			puntos[i] = origen + Vector2(arriba * _largo, _alturas(arriba).x)
			puntos[-1 - i] = origen + Vector2(abajo * _largo, _alturas(abajo).y)
		return puntos


	func _alturas(x: float) -> Vector2:
		var lugar := clampf(x, 0.0, 1.0) * (_medida.size() - 1)
		var i := mini(int(lugar), _medida.size() - 2)
		return _medida[i].lerp(_medida[i + 1], lugar - i)
