class_name EstiloMenu
## El aspecto de la pausa, Opciones y Controles: una hoja de laca oscura con filete dorado, el sello rojo
## de la araña arriba, y la opción elegida marcada con una pincelada roja de tinta (como un corte de katana).
## Todo se dibuja o se genera acá, sin imágenes sueltas.

const TINTA := Trazo.TINTA
const PAPEL := Trazo.PAPEL
const ROJO := Color(0.62, 0.11, 0.08)
const ORO := Color(0.70, 0.57, 0.31)
const LACA := Color(0.075, 0.064, 0.062, 0.96)
const TITULO := preload("res://interfaz/reggae_one.ttf")

static var _pincel: ImageTexture
static var _rombo: Dictionary = {}


## Una pincelada de tinta roja de izquierda a derecha: entra apretada, se afina y termina en pelos secos.
static func pincel() -> ImageTexture:
	if _pincel:
		return _pincel
	var ancho := 512
	var alto := 112
	var img := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	var ruido := FastNoiseLite.new()
	ruido.seed = 7
	ruido.frequency = 0.03
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var empieza := PackedFloat32Array()
	var termina := PackedFloat32Array()
	var carga := PackedFloat32Array()
	for y in alto:
		empieza.append(rng.randf_range(0.0, 0.035))
		termina.append(rng.randf_range(0.78, 1.0) if rng.randf() < 0.8 else rng.randf_range(0.55, 0.8))
		carga.append(rng.randf_range(0.78, 1.0))
	for x in ancho:
		var t := float(x) / (ancho - 1)
		var grosor := smoothstep(0.0, 0.07, t) * (1.0 - 0.4 * smoothstep(0.5, 1.0, t))
		var centro := alto * 0.5 + ruido.get_noise_1d(x * 0.4) * alto * 0.05 - (t - 0.5) * alto * 0.05
		var medio := alto * 0.43 * grosor
		for y in alto:
			if t < empieza[y] or t > termina[y]:
				continue
			var borde := medio + ruido.get_noise_2d(x * 1.5, y * 4.0) * alto * 0.045
			if absf(y - centro) > borde:
				continue
			var a := carga[y] * (0.88 + 0.12 * ruido.get_noise_2d(x * 3.0, y * 10.0))
			a *= 1.0 - 0.65 * smoothstep(termina[y] - 0.14, termina[y], t)
			img.set_pixel(x, y, Color(ROJO, clampf(a, 0.0, 1.0)))
	_pincel = ImageTexture.create_from_image(img)
	return _pincel


## La pincelada como fondo de un botón, un poco más ancha que el botón para que sobresalga.
static func caja_pincel(oscura := false) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = pincel()
	s.modulate_color = Color(0.7, 0.7, 0.7) if oscura else Color.WHITE
	s.expand_margin_left = 22
	s.expand_margin_right = 14
	s.expand_margin_top = 4
	s.expand_margin_bottom = 4
	s.set_content_margin_all(6)
	s.content_margin_left = 20
	s.content_margin_right = 20
	return s


## El agarre de los deslizadores: un rombo como la guarda de una katana.
static func rombo(color: Color) -> ImageTexture:
	if _rombo.has(color):
		return _rombo[color]
	var lado := 22
	var img := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	var c := (lado - 1) * 0.5
	for x in lado:
		for y in lado:
			var d := absf(x - c) + absf(y - c)
			if d <= c - 2.0:
				img.set_pixel(x, y, color)
			elif d <= c:
				img.set_pixel(x, y, Color(TINTA, clampf(c - d + 0.5, 0.0, 1.0)))
	_rombo[color] = ImageTexture.create_from_image(img)
	return _rombo[color]


static func _plana(fondo: Color, borde: Color, ancho := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(ancho)
	s.set_content_margin_all(6)
	return s


static func tema() -> Theme:
	var t := Theme.new()
	t.default_font = Trazo.LETRA
	t.default_font_size = 26
	t.set_color("font_color", "Label", PAPEL)
	t.set_color("font_outline_color", "Label", TINTA)
	t.set_constant("outline_size", "Label", 4)
	# Botones grandes: solo letra; el elegido lleva la pincelada.
	var nada := StyleBoxEmpty.new()
	nada.set_content_margin_all(6)
	nada.content_margin_left = 20
	nada.content_margin_right = 20
	t.set_stylebox("normal", "Button", nada)
	t.set_stylebox("hover", "Button", caja_pincel())
	t.set_stylebox("pressed", "Button", caja_pincel(true))
	t.set_stylebox("focus", "Button", caja_pincel())
	t.set_stylebox("disabled", "Button", nada)
	t.set_color("font_color", "Button", Color(PAPEL, 0.82))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.96, 0.88))
	t.set_color("font_focus_color", "Button", Color(1.0, 0.96, 0.88))
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(PAPEL, 0.4))
	t.set_color("font_outline_color", "Button", TINTA)
	t.set_constant("outline_size", "Button", 5)
	# Las teclas de Controles: como teclas de verdad, con el borde de abajo más grueso.
	t.add_type("Tecla")
	t.set_type_variation("Tecla", "Button")
	var tecla := func(fondo: Color, borde: Color) -> StyleBoxFlat:
		var s := _plana(fondo, borde)
		s.border_width_bottom = 3
		s.set_corner_radius_all(4)
		s.content_margin_top = 3
		s.content_margin_bottom = 4
		return s
	t.set_stylebox("normal", "Tecla", tecla.call(Color(0.12, 0.105, 0.10), Color(PAPEL, 0.28)))
	t.set_stylebox("hover", "Tecla", tecla.call(Color(0.18, 0.15, 0.13), Color(PAPEL, 0.5)))
	t.set_stylebox("pressed", "Tecla", tecla.call(Color(0.36, 0.08, 0.06), Color(PAPEL, 0.7)))
	t.set_stylebox("focus", "Tecla", tecla.call(Color(ROJO, 0.9), Color(1.0, 0.92, 0.78, 0.85)))
	var apagada: StyleBoxFlat = tecla.call(Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	t.set_stylebox("disabled", "Tecla", apagada)
	t.set_color("font_color", "Tecla", PAPEL)
	t.set_color("font_disabled_color", "Tecla", Color(PAPEL, 0.4))
	t.set_constant("outline_size", "Tecla", 0)
	# Deslizadores: un riel fino de tinta que se llena de rojo, con agarre de rombo.
	var riel := _plana(Color(0.03, 0.028, 0.03), Color(PAPEL, 0.22))
	riel.content_margin_top = 2
	riel.content_margin_bottom = 2
	t.set_stylebox("slider", "HSlider", riel)
	var lleno := _plana(ROJO.darkened(0.15), Color(0, 0, 0, 0), 0)
	lleno.content_margin_top = 2
	lleno.content_margin_bottom = 2
	t.set_stylebox("grabber_area", "HSlider", lleno)
	var lleno_foco := lleno.duplicate()
	lleno_foco.bg_color = ROJO.lightened(0.1)
	t.set_stylebox("grabber_area_highlight", "HSlider", lleno_foco)
	t.set_icon("grabber", "HSlider", rombo(PAPEL))
	t.set_icon("grabber_highlight", "HSlider", rombo(Color(1.0, 0.93, 0.8)))
	var foco := StyleBoxFlat.new()
	foco.draw_center = false
	foco.border_color = ORO
	foco.set_border_width_all(1)
	foco.set_expand_margin_all(6)
	foco.set_corner_radius_all(3)
	t.set_stylebox("focus", "HSlider", foco)
	# La barra para bajar la lista de Controles: fina y del color del papel.
	var barra := StyleBoxFlat.new()
	barra.bg_color = Color(PAPEL, 0.08)
	barra.content_margin_left = 3
	barra.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", barra)
	var agarre := StyleBoxFlat.new()
	agarre.bg_color = Color(PAPEL, 0.35)
	agarre.set_corner_radius_all(3)
	t.set_stylebox("grabber", "VScrollBar", agarre)
	var agarre_foco := agarre.duplicate()
	agarre_foco.bg_color = Color(PAPEL, 0.6)
	t.set_stylebox("grabber_highlight", "VScrollBar", agarre_foco)
	t.set_stylebox("grabber_pressed", "VScrollBar", agarre_foco)
	return t


## Un título grande con la letra pincelada.
static func titulo(texto: String, tamano := 58) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", TITULO)
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", PAPEL)
	l.add_theme_color_override("font_outline_color", TINTA)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_shadow_color", Color(ROJO, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


## La hoja de laca donde va el menú: filete dorado adentro y esquinas marcadas.
class Hoja extends PanelContainer:
	func _init() -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = LACA
		s.border_color = Color(PAPEL, 0.32)
		s.set_border_width_all(1)
		s.shadow_color = Color(0, 0, 0, 0.55)
		s.shadow_size = 28
		s.content_margin_left = 56
		s.content_margin_right = 56
		s.content_margin_top = 30
		s.content_margin_bottom = 34
		add_theme_stylebox_override("panel", s)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-7)
		draw_rect(r, Color(ORO, 0.45), false, 1.0)
		var l := 18.0
		for esquina: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var hacia := (r.get_center() - esquina).sign()
			draw_line(esquina, esquina + Vector2(hacia.x * l, 0), ORO, 2.0)
			draw_line(esquina, esquina + Vector2(0, hacia.y * l), ORO, 2.0)
			draw_rect(Rect2(esquina + hacia * 4.0 - Vector2(2, 2), Vector2(4, 4)), ORO)


## El sello rojo con una araña tallada, como el hanko de un pergamino.
class Sello extends Control:
	const LADO := 58.0

	func _init() -> void:
		custom_minimum_size = Vector2(LADO, LADO) + Vector2(0, 4)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, LADO * 0.5 + 2)
		draw_set_transform(c, deg_to_rad(-5.0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var m := LADO * 0.5
		var borde := PackedVector2Array()
		for lado in 4:
			var a := Vector2(-m, -m).rotated(lado * PI * 0.5)
			var b := Vector2(-m, -m).rotated((lado + 1) * PI * 0.5)
			for i in 6:
				borde.append(a.lerp(b, i / 6.0) + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2)))
		draw_colored_polygon(borde, ROJO)
		var hueso := Color(0.93, 0.86, 0.74)
		draw_rect(Rect2(Vector2(-m, -m) * 0.8, Vector2(m, m) * 1.6), hueso, false, 1.6, true)
		# La araña: cuerpo, cabeza y ocho patas dobladas.
		draw_colored_polygon(Trazo.ovalo(Vector2(0, 6), Vector2(8, 10)), hueso)
		draw_colored_polygon(Trazo.ovalo(Vector2(0, -7), Vector2(5.5, 5)), hueso)
		for lado: float in [-1.0, 1.0]:
			for i in 4:
				var desde := Vector2(lado * 4.0, -8.0 + i * 3.2)
				var rodilla := Vector2(lado * (12.0 + i * 0.8), -15.0 + i * 7.0)
				var pie := Vector2(lado * (17.0 - absf(i - 1.5) * 1.2), -18.0 + i * 12.5)
				draw_polyline(PackedVector2Array([desde, rodilla, pie]), hueso, 2.0, true)
		draw_line(Vector2(-2, -11.5), Vector2(-3.5, -15.5), hueso, 1.6)
		draw_line(Vector2(2, -11.5), Vector2(3.5, -15.5), hueso, 1.6)
		draw_set_transform(Vector2.ZERO)


## Una raya fina con un rombo rojo en el medio, debajo de los títulos.
class Divisor extends Control:
	func _init(ancho := 280.0) -> void:
		custom_minimum_size = Vector2(ancho, 14)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y * 0.5
		var x := size.x * 0.5
		for lado: float in [-1.0, 1.0]:
			var puntos := PackedVector2Array([Vector2(x + lado * 10, y), Vector2(x + lado * x, y)])
			draw_polyline_colors(puntos, PackedColorArray([Color(ORO, 0.8), Color(ORO, 0.0)]), 1.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 5), Vector2(x + 5, y), Vector2(x, y + 5), Vector2(x - 5, y)]), ROJO)
		draw_polyline(Trazo.cerrar(PackedVector2Array([Vector2(x, y - 5), Vector2(x + 5, y), Vector2(x, y + 5), Vector2(x - 5, y)])), Color(ORO, 0.9), 1.0, true)


## La sombra en los bordes de la pantalla, para que el menú se lea sobre cualquier terrario.
static func vineta() -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.0))
	g.set_color(1, Color(0, 0, 0, 0.85))
	g.add_point(0.45, Color(0, 0, 0, 0.15))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.05, 1.05)
	tex.width = 256
	tex.height = 256
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
