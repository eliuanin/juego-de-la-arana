extends Control
## Lo primero que se ve al abrir el juego: el fondo y el menú de inicio (menu_inicio.gd).

const FONDO := Color(0.09, 0.055, 0.05)
const SOL := Color(0.62, 0.11, 0.08)

var _sol := _resplandor()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var ambiente := Ambiente.new()
	ambiente.fondo = "casa"
	add_child(ambiente)
	add_child(MenuInicio.new())


## Un resplandor rojo detrás de la hoja, como el sol del logo.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FONDO)
	var lado := size.y * 1.5
	draw_texture_rect(_sol, Rect2((size - Vector2(lado, lado)) * 0.5, Vector2(lado, lado)), false)


static func _resplandor() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(SOL, 0.9))
	g.set_color(1, Color(SOL, 0.0))
	g.add_point(0.55, Color(SOL, 0.6))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 512
	t.height = 512
	return t
