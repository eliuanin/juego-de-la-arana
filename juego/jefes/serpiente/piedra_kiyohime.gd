class_name PiedraKiyohime
extends MeshInstance3D
## La piedra que tira con la cola. Vuela en arco y pega cuando dice el combo; desviada, le vuelve a la cabeza.

const RADIO := 0.95
const TOCA := 1.9

var jefe: Kiyohime
var golpe_dano := 16.0
var _t := 0.0
var _dura := 1.0
var _de := Vector3.ZERO
var _a := Vector3.ZERO
var _arco := 2.0
var _vuelve := false


static func tirar(quien: Kiyohime, de: Vector3, a: Vector3, dura: float, dano: float) -> PiedraKiyohime:
	var p := PiedraKiyohime.new()
	p.jefe = quien
	p.golpe_dano = dano
	p._de = de
	p._a = a
	p._dura = dura
	quien.get_parent().add_child(p)
	p.global_position = de
	p.add_to_group("tiros")
	return p


func _ready() -> void:
	var roca := SphereMesh.new()
	roca.radius = RADIO
	roca.height = RADIO * 1.7
	roca.radial_segments = 7
	roca.rings = 4
	mesh = roca
	var pintura := EstiloComic.pintura(null, Color("6f6a70"))
	pintura.set_shader_parameter("facetas", true)
	material_override = pintura
	EstiloComic.agregar_tinta(self, 0, 2.4, 14.0)


func _physics_process(delta: float) -> void:
	_t += delta
	var s := clampf(_t / _dura, 0.0, 1.0)
	if _vuelve:
		_a = jefe.boca()
	global_position = _de.lerp(_a, s) + Vector3.UP * _arco * 4.0 * s * (1.0 - s)
	rotate(Vector3(0.6, 0.3, 0.7).normalized(), 11.0 * delta)
	if s < 1.0:
		return
	if _vuelve:
		jefe.le_volvio_la_piedra(global_position)
		_romper()
		return
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	var medio := arana.global_position + arana.global_basis.y * 0.95
	if medio.distance_to(global_position) < TOCA and arana.vida.actual > 0.0:
		var golpe := Golpe.new(golpe_dano, 1.3, jefe)
		golpe.de_lejos = true
		golpe.remata = true
		golpe.punto = global_position.lerp(medio, 0.5)
		golpe.direccion = (_a - _de).normalized()
		arana.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)
		if golpe.resultado == Golpe.Resultado.DESVIADO:
			_vuelve = true
			_de = global_position
			_t = 0.0
			_dura = AtaquesKiyohime.PIEDRA_VUELVE
			_arco = 1.0
			return
	_romper()


## La baja el Vendaval de la araña.
func llevarselo(_hacia: Vector3) -> void:
	if not _vuelve:
		_romper()


func _romper() -> void:
	Sonidos.tocar(self, "sapo_piedra", 2.0, 0.8)
	if not _vuelve and global_position.y < 2.5:
		PisoRoto.golpear(get_parent(), global_position * Vector3(1, 0, 1), 1.8)
	queue_free()
