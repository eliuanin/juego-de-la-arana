class_name FuegoFarol
extends FuegoPiso
## Una mancha del fuego que deja el farol cuando barre la araña: la misma del gekko, pero quema a los enemigos y a ella no.
## Todas las de una barrida son un solo fuego: el que pisa dos se quema una vez.

const ANCHO := 1.7
const QUEMA := 7.0
const CADA_ENEMIGO := 0.75
const VECES := 4

var _arana: Node3D
var _quemados := {}


static func encender(arana: Node3D, punto: Vector3, quemados: Dictionary, con_luz: bool) -> FuegoFarol:
	var f := FuegoFarol.new()
	f._arana = arana
	f._quemados = quemados
	f._alumbra = con_luz
	f._chica = true
	arana.get_parent().add_child(f)
	f.global_position = punto
	return f


func _ready() -> void:
	super()
	remove_from_group("fuego_piso")
	add_to_group("fuego_farol")
	_brilla = 0.4
	_luz.light_color = Color("ff7a30")


func _quemar() -> void:
	if is_instance_valid(_arana):
		Farolazo.quemar(_arana, global_position, ANCHO, QUEMA, _quemados, CADA_ENEMIGO, VECES)
