class_name PuertaPared
extends Node3D
## Lo común de las salidas que atraviesan una pared de la pecera: al abrirse le hace el agujero al choque de la pared,
## prende el pasillo de atrás y le pone piso, costados y fondo para que la araña no se caiga afuera.
## Cuelga de la "Vista" de su pared (así se esconde con ella): mira a +Z y en z = 0 está el choque. Los hijos son el
## pasillo, y no se ven hasta que se abre. Cada una dice cómo se mueve en _mover().

## Medio ancho, alto y largo del pasillo, y a qué altura va su piso: justo arriba del marco de la pecera.
@export var medio := 3.5
@export var alto := 8.4
@export var largo := 5.5
@export var piso := 0.42

const GRUESO := 1.0


func _ready() -> void:
	_cerrar()


func _cerrar() -> void:
	for hijo: Node in get_children():
		if hijo is Node3D and not hijo is Light3D:
			hijo.hide()


func abrir() -> void:
	for hijo: Node in get_children():
		if hijo is FondoLuz:
			hijo.abrir()
		elif hijo is Node3D and not hijo is Light3D:
			hijo.show()
	_agujerear()
	_mover()


## Lo pone cada puerta.
func _mover() -> void:
	pass


func _agujerear() -> void:
	var pared := get_parent().get_parent() as CSGBox3D
	var hueco := CSGBox3D.new()
	hueco.operation = CSGShape3D.OPERATION_SUBTRACTION
	hueco.size = Vector3(medio * 2.0, alto, 3.0)
	pared.add_child(hueco)
	hueco.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0, alto * 0.5, -0.5))
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = 1
	add_child(cuerpo)
	var fin := -largo - 6.0  # el piso sigue: del otro lado del fondo todavía camina un poco
	_choque(cuerpo, Vector3(-medio, piso - GRUESO, fin), Vector3(medio, piso, -0.05))
	_choque(cuerpo, Vector3(-medio, piso, -largo - GRUESO), Vector3(medio, alto, -largo))
	_choque(cuerpo, Vector3(-medio, alto, -largo), Vector3(medio, alto + GRUESO, -0.95))
	for lado: float in [-1.0, 1.0]:
		_choque(cuerpo, Vector3(lado * medio, piso, -largo), Vector3(lado * (medio + GRUESO), alto, -0.95))


func _choque(cuerpo: StaticBody3D, desde: Vector3, hasta: Vector3) -> void:
	var caja := BoxShape3D.new()
	caja.size = (hasta - desde).abs()
	var forma := CollisionShape3D.new()
	forma.shape = caja
	forma.position = (desde + hasta) * 0.5
	cuerpo.add_child(forma)


## Tierra o astillas que saltan a lo ancho de la puerta.
static func polvo(en: Node3D, donde: Vector3, mitad: Vector3, color: Color, cuantas := 40, fuerza := 3.0) -> void:
	var p := CPUParticles3D.new()
	var cascote := BoxMesh.new()
	cascote.size = Vector3(0.22, 0.14, 0.18)
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = color
	pintura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cascote.material = pintura
	p.mesh = cascote
	p.one_shot = true
	p.explosiveness = 0.6
	p.amount = cuantas
	p.lifetime = 0.9
	p.direction = Vector3(0, 1, 0.8)
	p.spread = 50.0
	p.initial_velocity_min = fuerza * 0.4
	p.initial_velocity_max = fuerza
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.5
	p.angular_velocity_max = 400.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = mitad
	p.position = donde
	en.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
