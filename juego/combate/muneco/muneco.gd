class_name Muneco
extends StaticBody3D
## Muñeco de paja para practicar. Recibe golpes, se bambolea y no muere. También pega (palo.gd).

const PAJA := preload("res://combate/muneco/paja.png")
const MADERA := preload("res://terrarios/modelos/terrario_madera.png")
const RIGIDEZ := 130.0
const FRENO := 7.0

@onready var vida: Vida = $Vida
@onready var cuerpo: Node3D = $Cuerpo
@onready var palo: PaloMuneco = $Palo

var _angulo := Vector2.ZERO    # inclinación hacia x, z
var _impulso := Vector2.ZERO
var _aplaste := 0.0


func _ready() -> void:
	_armar()
	vida.suena = "golpe_paja"
	vida.golpeada.connect(_al_golpear)


func _al_golpear(golpe: Golpe) -> void:
	var d := Vector2(golpe.direccion.x, golpe.direccion.z)
	if golpe.autor is Node3D:  # también se va para atrás
		var a: Vector3 = global_position - golpe.autor.global_position
		d += Vector2(a.x, a.z).normalized()
	var local := global_basis.inverse() * Vector3(d.x, 0, d.y)
	d = Vector2(local.x, local.z)
	_impulso += d.normalized() * 3.6 * golpe.fuerza
	_aplaste = 0.10 * golpe.fuerza
	_soltar_paja(golpe)


## Le desviaron el golpe: la caña rebota y se sacude para atrás.
func al_ser_desviado(_golpe: Golpe) -> void:
	palo.rebotar()
	_aplaste = 0.08


func _physics_process(delta: float) -> void:
	palo.actualizar(delta)
	_impulso += (-_angulo * RIGIDEZ - _impulso * FRENO) * delta
	_angulo = (_angulo + _impulso * delta).limit_length(0.7)
	_aplaste = lerpf(_aplaste, 0.0, 1.0 - exp(-12.0 * delta))
	cuerpo.basis = Basis(Vector3.RIGHT, _angulo.y) * Basis(Vector3.BACK, -_angulo.x) * Basis(Vector3.UP, palo.giro_del_cuerpo()) * Basis.from_scale(Vector3(1 + _aplaste, 1 - _aplaste, 1 + _aplaste))
	palo.despues_de_mover(cuerpo.global_transform)


func _soltar_paja(golpe: Golpe) -> void:
	var p := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.025, 0.22, 0.025)
	m.material = EstiloComic.pintura(null, Color("e8bd62"))
	p.mesh = m
	p.amount = int(14 * golpe.fuerza)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.8
	p.direction = global_basis.inverse() * golpe.direccion + Vector3.UP * 0.7
	p.spread = 40.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.5
	p.angle_max = 180.0
	p.particle_flag_align_y = true
	p.gravity = Vector3(0, -9, 0)
	p.position = to_local(golpe.punto)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


# ---- aspecto: palo, cuerpo y cabeza de paja, sogas rojas

func _armar() -> void:
	var paja := EstiloComic.pintura(PAJA)
	var madera := EstiloComic.pintura(MADERA)
	var soga := EstiloComic.pintura(null, Color("b3262b"))
	_pieza(_cilindro(0.11, 0.13, 2.05), madera, Vector3(0, 1.0, 0))
	_pieza(_cilindro(0.08, 0.08, 1.7), madera, Vector3(0, 1.45, 0), Vector3(0, 0, PI / 2))
	_pieza(_cilindro(0.33, 0.27, 0.95), paja, Vector3(0, 1.12, 0))
	for lado: float in [-1.0, 1.0]:
		_pieza(_cilindro(0.17, 0.12, 0.5), paja, Vector3(lado * 0.52, 1.45, 0), Vector3(0, 0, lado * PI / 2))
		_pieza(_cilindro(0.155, 0.155, 0.07), soga, Vector3(lado * 0.42, 1.45, 0), Vector3(0, 0, PI / 2))
	var cabeza := SphereMesh.new()
	cabeza.radius = 0.27
	cabeza.height = 0.56
	cabeza.radial_segments = 20
	cabeza.rings = 10
	_pieza(cabeza, paja, Vector3(0, 1.92, 0))
	for y: float in [0.80, 1.30]:
		_pieza(_cilindro(0.35, 0.34, 0.09), soga, Vector3(0, y, 0))
	_pieza(_cilindro(0.20, 0.20, 0.09), soga, Vector3(0, 1.66, 0))
	# la caña con la que pega, atada al brazo
	var cana := EstiloComic.pintura(null, Color("8fa35a"))
	_pieza(_cilindro(0.045, 0.06, 2.00), cana, Vector3(1.55, PaloMuneco.ALTO, 0), Vector3(0, 0, -PI / 2))
	for x: float in [1.05, 1.55, 2.05]:
		_pieza(_cilindro(0.07, 0.07, 0.05), madera, Vector3(x, PaloMuneco.ALTO, 0), Vector3(0, 0, PI / 2))
	# mechones que asoman por abajo, el cuello y la cabeza
	var azar := RandomNumberGenerator.new()
	azar.seed = 3
	for i in 34:
		var a := TAU * i / 17.0 + azar.randf() * 0.2
		var abajo := i < 17
		var r := 0.24 if abajo else 0.05
		var mechon := _cilindro(0.0, 0.055, azar.randf_range(0.28, 0.42))
		mechon.radial_segments = 4
		var giro := Vector3(PI - 0.25, -a + PI / 2, 0) if abajo else Vector3(azar.randf_range(0.2, 0.7), -a + PI / 2, 0)
		_pieza(mechon, paja, Vector3(cos(a) * r, 0.58 if abajo else 2.22, sin(a) * r), giro, 2.0)
	# ojos en cruz, pintados
	var tinta := EstiloComic.pintura(null, Color("1b1218"))
	for lado: float in [-1.0, 1.0]:
		for g: float in [-1.0, 1.0]:
			var b := BoxMesh.new()
			b.size = Vector3(0.13, 0.03, 0.03)
			_pieza(b, tinta, Vector3(lado * 0.10, 1.96, 0.245), Vector3(0, 0, g * PI / 4), 0.0)


func _cilindro(arriba: float, abajo: float, alto: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = arriba
	c.bottom_radius = abajo
	c.height = alto
	c.radial_segments = 18
	c.rings = 1
	return c


func _pieza(malla: PrimitiveMesh, material: Material, lugar: Vector3, giro := Vector3.ZERO, tinta := 2.6) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = material
	m.position = lugar
	m.rotation = giro
	cuerpo.add_child(m)
	if tinta > 0.0:
		EstiloComic.agregar_tinta(m, 0, tinta, 8.0)
