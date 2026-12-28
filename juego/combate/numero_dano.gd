class_name NumeroDano
extends Label3D
## El número que salta al lado del enemigo con lo que le sacó cada golpe, como en los souls. Lo pone combate/vida.gd para
## todo el que no es la araña. Siempre se ve del mismo tamaño y nada lo tapa.

const DURA := 1.0
## Cuánto sube mientras dura y a cuánto del golpe aparece, en píxeles de pantalla.
const SUBE := 70.0
const AL_LADO := 55.0
## Para que dos golpes seguidos no se escriban uno encima del otro.
const DESPARRAMO := Vector2(26, 18)

const BLANCO := Color(1.0, 0.97, 0.90)
const GRIS := Color(0.68, 0.70, 0.76)     ## pegó en duro: entró poco
const DORADO := Color(1.0, 0.80, 0.25)    ## el remate en el lomo
const VERDE := Color(0.55, 0.92, 0.20)    ## el veneno que sigue entrando

static var _van := 0


static func mostrar(de: Node, punto: Vector3, cuanto: float, color := BLANCO, tamano := 1.0) -> void:
	if roundi(cuanto) <= 0 or not de.is_inside_tree():
		return
	var n := NumeroDano.new()
	n.text = str(roundi(cuanto))
	n.font = Trazo.NUMEROS
	n.font_size = roundi(52 * tamano)
	n.outline_size = roundi(14 * tamano)
	n.modulate = color
	n.outline_modulate = Trazo.TINTA
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.fixed_size = true
	n.pixel_size = 0.0012
	n.no_depth_test = true
	n.render_priority = 30
	n.outline_render_priority = 29
	_van = (_van + 1) % 3
	n.offset = Vector2(AL_LADO + DESPARRAMO.x * _van, DESPARRAMO.y * _van)
	var arbol := de.get_tree()
	(arbol.current_scene if arbol.current_scene else arbol.root).add_child(n)
	n.global_position = punto


func _ready() -> void:
	var t := create_tween().set_parallel()
	t.tween_property(self, "offset:y", offset.y + SUBE, DURA).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(self, "modulate:a", 0.0, DURA * 0.35).set_delay(DURA * 0.65)
	t.tween_property(self, "outline_modulate:a", 0.0, DURA * 0.35).set_delay(DURA * 0.65)
	t.chain().tween_callback(queue_free)
