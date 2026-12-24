extends Node3D
## La lengua del sapo, colgada del techo del terrario como la cola del escorpión. Es de adorno: no choca con nada.
## Aparece después de vencerlo. Baja en una curva floja hasta la punta pegajosa, y se hamaca desde el techo.

const COLOR := Color("d8616e")
const PUNTA := Color("c24d5c")
## Por dónde pasa, desde el techo (el origen) hasta la punta, en metros.
const CURVA: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0.25, -0.8, 0.1), Vector3(0.55, -1.6, 0.05), Vector3(0.45, -2.4, -0.15),
	Vector3(0.05, -3.0, -0.2), Vector3(-0.35, -3.5, -0.05), Vector3(-0.45, -3.95, 0.15)]
const GROSOR := 0.17
## Cuánto se hamaca, en radianes, y cuánto más si la araña anda cerca.
const VAIVEN := 0.02
const VAIVEN_CERCA := 0.05
const CERCA := 5.0

var _t := 0.0
var _cuanto := VAIVEN


func _ready() -> void:
	if not Progreso.vencido("sapo"):
		queue_free()
		return
	var pintura := EstiloComic.pintura(null, COLOR)
	for i in CURVA.size() - 1:
		var a := CURVA[i]
		var b := CURVA[i + 1]
		# se afina un poco hacia abajo, y la punta engorda
		var r := GROSOR * lerpf(1.0, 0.8, float(i) / CURVA.size())
		var tramo := CylinderMesh.new()
		tramo.top_radius = r
		tramo.bottom_radius = r
		tramo.height = a.distance_to(b)
		tramo.radial_segments = 10
		tramo.rings = 1
		_pieza(tramo, _entre(a, b), pintura)
		var junta := SphereMesh.new()  # sin junta se verían los cortes entre tramos
		junta.radius = r
		junta.height = r * 2.0
		junta.radial_segments = 10
		junta.rings = 5
		_pieza(junta, Transform3D(Basis.IDENTITY, b), pintura)
	var bola := SphereMesh.new()
	bola.radius = 0.42
	bola.height = 0.7
	bola.radial_segments = 14
	bola.rings = 7
	_pieza(bola, Transform3D(Basis.IDENTITY, CURVA[-1] + Vector3(0, -0.25, 0)), EstiloComic.pintura(null, PUNTA))


## Un cilindro parado (eje Y) que va de "a" a "b".
func _entre(a: Vector3, b: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	return Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)


func _pieza(malla: Mesh, donde: Transform3D, pintura: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.transform = donde
	m.set_surface_override_material(0, pintura)
	EstiloComic.agregar_tinta(m, 0, 2.6, 5.6)
	add_child(m)


func _process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	var mueve := false
	if arana:
		var d := arana.global_position - global_position
		mueve = Vector2(d.x, d.z).length() < CERCA and arana.velocity.length() > 1.0
	_cuanto = lerpf(_cuanto, VAIVEN_CERCA if mueve else VAIVEN, 1.0 - exp(-1.5 * delta))
	_t += delta
	rotation.x = sin(_t * 1.3 + 0.5) * _cuanto
	rotation.z = sin(_t * 0.9 + 2.0) * _cuanto * 0.6
