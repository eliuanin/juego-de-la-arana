class_name ArenaGuardia
extends Arena
## El puesto de guardia de Yamori, de noche: tatami, paredes de papel donde el farol se nota de lejos, y una ventana redonda
## por donde mira, desde hace años, la puerta de la casa. Por ahí entra la luna y deja un charco de luz en el piso.
## Las piezas salen de terrario/fuentes/gekko. Nada sobresale de las paredes ni del techo: el jefe camina por ahí.

## Medio lado del tatami, como en piso_guardia.gdshader.
const TATAMI := Vector2(25.5, 17.0)
## La ventana: el centro, el radio, y para dónde entra la luna.
const VENTANA := Vector3(0, 6.0, -23)
const RADIO := 4.1
const RUMBO := Vector3(0.10, -0.50, 0.78)
## Desde qué tan lejos alumbra: cuanto más, más parejo es el rayo.
const LEJOS := 55.0

## De 0 a 1: cuánto se cierra la noche. Ya con 0 casi toda la luz es de la luna y del farol; con 1 queda casi solo el charco. Es para cuando se apaga el farol.
var noche := 0.0:
	set(valor):
		noche = clampf(valor, 0.0, 1.0)
		_ambiente.ambient_light_energy = _dia.x * (1.0 - 0.5 * noche)
		_sol.light_energy = _dia.y * (1.0 - 0.9 * noche)

@onready var _ambiente: Environment = ($Ambiente as WorldEnvironment).environment
@onready var _sol: DirectionalLight3D = $Sol
@onready var _dia := Vector2(_ambiente.ambient_light_energy, _sol.light_energy)


func _ready() -> void:
	super()
	for parte: Node in modelo.get_children():
		if parte.name.begins_with("Pared") or parte.name == &"Tapa":
			for malla: GeometryInstance3D in parte.find_children("*", "GeometryInstance3D", true, false):
				malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_entrar_luna()


func suelo_en(punto: Vector3) -> StringName:
	var p := to_local(punto).abs()
	return &"tatami" if p.x < TATAMI.x and p.z < TATAMI.y else &"tierra"


func _marcos() -> Array[Node]:
	return []


## La luz que entra por la ventana, y el rayo que se ve en el aire: de la ventana al charco.
func _entrar_luna() -> void:
	var rumbo := RUMBO.normalized()
	var luna: SpotLight3D = $Luna
	luna.look_at_from_position(VENTANA - rumbo * LEJOS, VENTANA)
	luna.spot_angle = rad_to_deg(atan(RADIO / LEJOS)) / 0.983  # corta de golpe apenas antes del borde
	luna.spot_range = LEJOS * 2.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		var a := TAU * i / 48.0
		var desde := VENTANA + Vector3(cos(a), sin(a), 0) * RADIO
		var sale := (desde - luna.position).normalized()
		st.set_normal(Vector3(cos(a), sin(a), 0).slide(rumbo).normalized())
		st.add_vertex(desde)
		st.set_normal(Vector3(cos(a), sin(a), 0).slide(rumbo).normalized())
		st.add_vertex(desde + sale * (desde.y / -sale.y))
	($Haz as MeshInstance3D).mesh = st.commit()
