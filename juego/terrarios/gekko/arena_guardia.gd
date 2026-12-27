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

## El tablero de pasar lista (el cuadro "placas" de la pared derecha, en los ejes de su modelo): la esquina de arriba a la
## izquierda, su tamaño, y cuántas tablitas entran. La de Yamori, una dada vuelta, y el lugar de una que falta.
const TABLERO := Rect2(-7.6, 8.1, 15.2, 5.5)
const TABLITAS := Vector2(14, 3)
const LA_SUYA := Vector2(8, 1)
const DADA_VUELTA := Vector2(6, 1)
const FALTA := Vector2(11, 0)
## Dónde está la suya, en la arena.
const SU_TABLITA := Vector3(29.4, 5.2, 1.63)

## De 0 a 1: cuánto se cierra la noche. Ya con 0 casi toda la luz es de la luna y del farol; con 1 queda casi solo el charco. Es para cuando se apaga el farol.
var noche := 0.0:
	set(valor):
		noche = clampf(valor, 0.0, 1.0)
		_ambiente.ambient_light_energy = _dia.x * (1.0 - 0.75 * noche)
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
	_poner_vidrio()


## El que no vuelve se da vuelta: la tablita de Yamori gira en su clavo y queda del lado oscuro, como las demás.
func dar_vuelta_la_suya() -> void:
	var tablero := $Modelo/ParedDerecha/Vista as Node3D
	var celda := TABLERO.size / TABLITAS
	var medio := Vector3(TABLERO.position.x + (LA_SUYA.x + 0.5) * celda.x, TABLERO.position.y - (LA_SUYA.y + 0.5) * celda.y, -0.45)
	var mide := celda * Vector2(0.80, 0.84)
	tablero.add_child(_pintado(FALTA, Vector2.ONE, celda, medio))
	var tablita := Node3D.new()
	tablita.position = medio + Vector3(0, 0, 0.05)
	tablita.add_child(_pintado(LA_SUYA, mide / celda, mide, Vector3(0, 0, 0.02)))
	var dorso := _pintado(DADA_VUELTA, mide / celda, mide, Vector3(0, 0, -0.02))
	dorso.rotation.y = PI
	tablita.add_child(dorso)
	tablero.add_child(tablita)
	var t := create_tween()
	t.tween_property(tablita, "rotation:y", 0.35, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(tablita, "rotation:y", -PI, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(Sonidos.tocar.bind(self, "bambu", 2.0, 1.2))
	t.tween_method(func(s: float) -> void: tablita.rotation = Vector3(0, -PI + 0.5 * exp(-5.0 * s) * sin(s * 16.0), 0.10 * exp(-4.0 * s) * sin(s * 13.0)), 0.0, 1.2, 1.2)


## Un pedazo de la pintura del tablero: qué tablita, qué parte de su lugar, y cuánto mide.
func _pintado(cual: Vector2, parte: Vector2, mide: Vector2, donde: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		st.set_normal(Vector3.BACK)
		st.set_uv((cual + Vector2(0.5, 0.5) + Vector2(p.x, -p.y) * parte * 0.5) / TABLITAS)
		st.add_vertex(Vector3(p.x * mide.x, p.y * mide.y, 0) * 0.5)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = EstiloMundo.material("placas")
	m.position = donde
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func suelo_en(punto: Vector3) -> StringName:
	var p := to_local(punto).abs()
	return &"tatami" if p.x < TATAMI.x and p.z < TATAMI.y else &"tierra"


func _marcos() -> Array[Node]:
	return []


## El vidrio de la ventana: es el de la pecera, y donde Yamori apoya las manos.
func _poner_vidrio() -> void:
	var redondo := CylinderMesh.new()
	redondo.top_radius = RADIO + 0.1
	redondo.bottom_radius = redondo.top_radius
	redondo.height = 0.02
	redondo.rings = 0
	redondo.cap_bottom = false
	var m := MeshInstance3D.new()
	m.name = "VidrioVentana"
	m.mesh = redondo
	m.material_override = EstiloMundo.material("vidrio")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.rotation.x = PI * 0.5
	m.position = VENTANA + Vector3(0, 0, -0.12)
	add_child(m)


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
