class_name ArenaKuroyama
extends Arena
## El ring de Kuroyama: una rodaja de tronco con arcilla y borde de paja, y el techito colgado con sus cuatro borlas. De verdad
## es la pecera de un escarabajo de pelea, armada por el chico que lo cuida: el techito es de palitos de helado, la sal va en una
## tapita de gaseosa, y en la planilla del vidrio están sus quince peleas, todas ganadas.
## Las piezas salen de terrario/fuentes/kuroyama. La arcilla está en y = 0, así él siempre pisa a esa altura; el fondo de la
## pecera, en PISO: ahí cae la araña si la sacan, y sube trepando el tronco o por los escalones de adelante.

const PISO := -4.0
## El ring es redondo, con el centro en el origen: hasta dónde llega la arcilla (ahí empieza la paja) y hasta dónde el tronco.
const RING := 15.0
const TRONCO := 18.5
## Lo más bajo del techito, sin contar las borlas, y hasta dónde bajan ellas.
const ALERO := 14.2
const PUNTA_BORLAS := 10.4


func _ready() -> void:
	super()
	for nombre: String in ["ParedFondo", "ParedFrente", "ParedIzquierda", "ParedDerecha", "Tapa"]:
		for malla: GeometryInstance3D in modelo.get_node(nombre).find_children("*", "GeometryInstance3D", true, false):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arcilla := ShaderMaterial.new()
	arcilla.shader = preload("res://terrarios/kuroyama/piso_ring.gdshader")
	for malla: MeshInstance3D in modelo.get_node("Tronco").find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			if malla.mesh.surface_get_material(i).resource_name == "sumo_ring":
				malla.set_surface_override_material(i, arcilla)


## Cuánto falta para la paja desde ese punto: negativo si ya está afuera del ring.
func hasta_la_paja(punto: Vector3) -> float:
	var p := to_local(punto)
	return RING - Vector2(p.x, p.z).length()


## Si ese punto está arriba del tronco.
func en_el_ring(punto: Vector3) -> bool:
	return hasta_la_paja(punto) > RING - TRONCO and to_local(punto).y > PISO * 0.5


func suelo_en(punto: Vector3) -> StringName:
	return &"arena" if en_el_ring(punto) else &"tierra"
