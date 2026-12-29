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
## El techito cuelga de acá: cuando Kuroyama tira de una borla, se ladea alrededor de este punto. Hasta dónde llega, para saber si
## la araña está arriba, y con qué fuerza vuelve (resorte).
const CUELGA_DE := Vector3(0, 21.0, 0)
const TECHITO := Vector2(12.0, 9.8)
const RESORTE := 60.0
const FRENO := 4.0

var _colgados := {}          # el techito y sus borlas, con su lugar
var _ladeo := Vector2.ZERO
var _ladeando := Vector2.ZERO
var _ladeo_meta := Vector2.ZERO


func _ready() -> void:
	super()
	for nombre: String in ["ParedFondo", "ParedFrente", "ParedIzquierda", "ParedDerecha", "Tapa"]:
		for malla: GeometryInstance3D in modelo.get_node(nombre).find_children("*", "GeometryInstance3D", true, false):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for nombre: String in ["Techito", "BorlaVerde", "BorlaBlanca", "BorlaBordo", "BorlaNegra"]:
		var nodo: Node3D = modelo.get_node(nombre)
		_colgados[nodo] = nodo.transform
	set_physics_process(false)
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


## Hacia dónde tiran del techito y cuánto, en radianes. Se queda así hasta que le digan cero, y ahí se hamaca y vuelve solo.
func ladear_techito(hacia: Vector2) -> void:
	if hacia == Vector2.ZERO and not is_physics_processing():
		return
	_ladeo_meta = hacia
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_ladeando += ((_ladeo_meta - _ladeo) * RESORTE * (4.0 if _ladeo_meta != Vector2.ZERO else 1.0) - _ladeando * FRENO * (4.0 if _ladeo_meta != Vector2.ZERO else 1.0)) * delta
	_ladeo += _ladeando * delta
	if _ladeo_meta == Vector2.ZERO and _ladeo.length() < 0.001 and _ladeando.length() < 0.01:
		_ladeo = Vector2.ZERO
		_ladeando = Vector2.ZERO
		set_physics_process(false)
	var gira := Transform3D(Basis.from_euler(Vector3(_ladeo.y, 0.0, -_ladeo.x)), Vector3.ZERO)
	gira = Transform3D(Basis.IDENTITY, CUELGA_DE) * gira * Transform3D(Basis.IDENTITY, -CUELGA_DE)
	for nodo: Node3D in _colgados:
		nodo.transform = gira * _colgados[nodo]


## La araña está del lado de arriba del techito, donde él no la ve.
func sobre_el_techito(arana: Arana) -> bool:
	var p := to_local(arana.global_position)
	return p.y > ALERO - 0.6 and absf(p.x) < TECHITO.x and absf(p.z) < TECHITO.y and not (arana.pegada and arana._normal_pared.y < 0.2) \
			and not arana.en_aire


## Por dónde cae la que tiran de arriba: pasando el alero más cercano, de adelante o de atrás, y siempre sobre el ring.
func al_costado_del_techito(desde: Vector3) -> Vector3:
	var p := to_local(desde)
	return to_global(Vector3(clampf(p.x, -7.0, 7.0), maxf(p.y, ALERO + 1.5), (TECHITO.y + 1.8) * (1.0 if p.z >= 0.0 else -1.0)))


## La punta de cada borla, de donde se cuelga él.
func borlas() -> Array[Vector3]:
	var puntas: Array[Vector3] = []
	for nodo: Node3D in _colgados:
		if String(nodo.name).begins_with("Borla"):
			puntas.append(Vector3(nodo.global_position.x, PUNTA_BORLAS, nodo.global_position.z))
	return puntas
