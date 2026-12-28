class_name ArenaSerpiente
extends Arena
## El volcán de Kiyohime: basalto negro, el campanario de donde cayó la campana y, arriba, el foco pelado que la calienta.
## En el piso está pintado cómo llegó: cruzó el río y se arrastró hasta la campana. De verdad es la pecera de una pitón a la
## que se le cayó la pantalla de la lámpara.
## Las piezas salen de terrario/fuentes/serpiente. Adelante de ella el piso es liso, para que pueda salir a perseguir.

## Dónde van la campana y Kiyohime.
const CAMPANA := Vector3(0, 0, -20)
## Hasta dónde el piso está libre: x, z, ancho y fondo.
const LIBRE := Rect2(-30, -13, 60, 39)
## Por dónde le entra el cuerpo cuando suelta la campana, sin atravesar columnas: x, z, ancho y fondo.
const CUERPO := Rect2(-29, -26, 58, 53)
## En el medio de los costados no hay columnas: ahí entra más, y llega hasta la araña contra la pared. A cuánto de x, y entre qué z.
const COSTADO := 36.0
const COSTADO_Z := Vector2(-14, 17)
## El foco de la lámpara, y el charco de luz que deja en el piso: el centro y el radio.
const FOCO := Vector3(0, 15.9, -20)
const CHARCO := Vector3(0, 0, -15)
const RADIO_CHARCO := 17.0
## La luz empieza un poco más ancha que el foco.
const RADIO_FOCO := 0.7
## Lo de afuera va en otra capa, así el foco no lo alumbra a través de la pecera.
const CAPA_AFUERA := 2
const FOCO_APAGADO := Color("5d5a62")

## De 0 a 1: cuánto alumbra la lámpara. En 0 queda la noche, y se apagan también las grietas calientes del piso.
var lampara := 1.0:
	set(valor):
		lampara = clampf(valor, 0.0, 1.0)
		_luz.light_energy = _energia * lampara
		_luz.visible = lampara > 0.0
		($Haz as MeshInstance3D).visible = lampara > 0.0
		_haz.set_shader_parameter("fuerza", _haz_fuerza * lampara)
		_ampolla.albedo_color = FOCO_APAGADO.lerp(Color(EstiloMundo.PLANOS["foco"]), lampara)
		_piso.set_shader_parameter("calor", lampara)

var _ampolla: StandardMaterial3D
@onready var _luz: SpotLight3D = $Foco
@onready var _energia := _luz.light_energy
@onready var _haz: ShaderMaterial = ($Haz as MeshInstance3D).material_override
@onready var _haz_fuerza: float = _haz.get_shader_parameter("fuerza")
@onready var _piso: ShaderMaterial = ($Modelo/Piso as CSGBox3D).material


func _ready() -> void:
	super()
	for nombre: String in ["ParedFondo", "ParedFrente", "ParedIzquierda", "ParedDerecha", "Tapa", "Lampara", "Foco"]:
		for malla: GeometryInstance3D in modelo.get_node(nombre).find_children("*", "GeometryInstance3D", true, false):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# el foco se apaga solo acá: el material de EstiloMundo lo comparten todos los terrarios
	_ampolla = EstiloMundo.material("foco").duplicate()
	for malla: MeshInstance3D in modelo.get_node("Foco").find_children("*", "MeshInstance3D", true, false):
		malla.set_surface_override_material(0, _ampolla)
	for malla: VisualInstance3D in $Afuera.find_children("*", "VisualInstance3D", true, false):
		malla.layers = CAPA_AFUERA
	_prender()
	lampara = 1.0


## Lo más cerca de p (x, z) por donde le entra el cuerpo. De las columnas de las esquinas al costado libre va en diagonal.
static func encajar(p: Vector2) -> Vector2:
	var z := clampf(p.y, CUERPO.position.y, CUERPO.end.y)
	var libre := smoothstep(COSTADO_Z.x - 4.0, COSTADO_Z.x, z) * smoothstep(COSTADO_Z.y + 4.0, COSTADO_Z.y, z)
	var ancho := lerpf(CUERPO.end.x, COSTADO, libre)
	return Vector2(clampf(p.x, -ancho, ancho), z)


func suelo_en(_punto: Vector3) -> StringName:
	return &"piedra"


## La luz del foco, y el cono que se ve en el aire: del foco al charco.
func _prender() -> void:
	_luz.look_at_from_position(FOCO, CHARCO, Vector3.FORWARD)
	_luz.spot_angle = rad_to_deg(atan(RADIO_CHARCO / FOCO.distance_to(CHARCO)))
	_luz.spot_range = FOCO.distance_to(CHARCO) * 3.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		var hacia := Vector3(cos(TAU * i / 48.0), 0, sin(TAU * i / 48.0))
		st.set_normal(hacia)
		st.add_vertex(FOCO + hacia * RADIO_FOCO)
		st.set_normal(hacia)
		st.add_vertex(CHARCO + hacia * RADIO_CHARCO)
	($Haz as MeshInstance3D).mesh = st.commit()
