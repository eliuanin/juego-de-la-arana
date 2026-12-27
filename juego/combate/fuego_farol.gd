class_name FuegoFarol
extends FuegoPiso
## El fuego que deja el farol cuando lo estrella la araña: el mismo del gekko, pero quema a los enemigos y a ella no.

const ANCHO := 2.0
const QUEMA := 7.0
const CADA_ENEMIGO := 0.75

var _arana: Node3D
var _proxima := 0.0


static func encender(arana: Node3D, punto: Vector3) -> FuegoFarol:
	var f := FuegoFarol.new()
	f._arana = arana
	arana.get_parent().add_child(f)
	f.global_position = punto
	return f


func _ready() -> void:
	super()
	remove_from_group("fuego_piso")
	add_to_group("fuego_farol")
	_brilla = 0.4
	_luz.light_color = Color("ff7a30")
	_llamas.amount = 44
	var fuego := StandardMaterial3D.new()  # el del gekko es para una arena a oscuras: de día se ve blanco
	fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuego.vertex_color_use_as_albedo = true
	_llamas.mesh.material = fuego
	var tono := Gradient.new()
	tono.set_color(0, Color("ffc24a"))
	tono.set_color(1, Color("b8281a"))
	tono.add_point(0.4, Color("ff7a1f"))
	_llamas.color_ramp = tono
	_llamas.emission_sphere_radius = ANCHO * 0.65


func _quemar() -> void:
	if _t < _proxima or not is_instance_valid(_arana):
		return
	_proxima = _t + CADA_ENEMIGO
	Farolazo.quemar(_arana, global_position, ANCHO, QUEMA)
