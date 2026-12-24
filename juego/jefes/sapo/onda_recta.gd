class_name OndaRecta
extends Node3D
## La onda chica del tambor: sale derecho hacia donde estaba parada la araña, como un rayo, y no dobla.
## Se esquiva corriéndose al costado, con el dash o saltándola. También se puede desviar.
## Si la araña está trepada, va por el aire en línea recta hasta ahí.
## Se ve como las olas del coletazo de la araña (trofeos/agua_tambor.gd): celeste la del tambor, ámbar la del doble.
## Al terminar revienta en espuma (salpicadura.gd); eso es solo dibujo y ya no pega.
## Si se choca con algo (una piedra, un farol, un tronco, una pared) termina ahí: lo de atrás queda a cubierto.
## El eco del tambor: las ámbar (las del golpe doble) que llegan al vidrio rebotan una vez y vuelven, un golpe
## después, para el otro lado. Las piedras y los faroles no hacen eco.

const VELOCIDAD := 32.0
## Con qué se choca: el terrario, los estorbos (piedras, faroles, torii) y lo que hay para trepar.
const CAPAS_FRENAN := 1 | 8 | 16
## A qué altura de la onda mira si se choca: lo que está más abajo no la frena.
const ALTURA_CHOQUE := 0.45
## Medio ancho de lo que se ve, y cuánto le suma el cuerpo de la araña.
const MEDIO := 1.0
const CUERPO := 0.6
const ALTO := 0.9
const LARGO := 60.0
## La ola modelada mide 1,4 de medio ancho y 1,7 de alto: acá se ajusta para que se vea hasta donde pega (MEDIO más CUERPO).
const TAMANO := Vector3(1.10, 0.90, 1.05)
## Cuánto tarda en levantarse, y el largo de las rayas que deja en el piso.
const NACE := 0.14
const ESTELA := 5.5
## Cuánto después de llegar al vidrio sale el eco.
const ECO_TARDA := 0.3
## A esta distancia del vidrio, lo que la frena cuenta como el vidrio (el piso sube un poco contra el borde).
const ECO_BORDE := 2.5

var dano := 10.0
var fuerza := 0.8
var ambar := false
var autor: Node3D
var direccion := Vector3.FORWARD
## Si al llegar al vidrio rebota (una sola vez: el eco ya no rebota).
var eco := false
var es_eco := false

var _paso := false
var _recorrido := 0.0
var _t := 0.0
var _ola: MeshInstance3D
var _estela: MeshInstance3D


func _ready() -> void:
	look_at(global_position + direccion, Vector3.UP if absf(direccion.y) < 0.98 else Vector3.RIGHT)
	_ola = AguaTambor.pieza("ola", ambar)
	_ola.rotation.y = PI  # el modelo avanza hacia +Z
	var gotas := AguaTambor.gotas(ambar)
	_ola.add_child(gotas)
	add_child(_ola)
	gotas.emitting = true  # recién adentro de la escena
	_estela = AguaTambor.pieza("estela", ambar)
	_estela.rotation.y = PI
	_estela.position = Vector3(0, 0.10, 0.6)
	_estela.visible = absf(direccion.y) < 0.15  # las rayas son del piso
	add_child(_estela)
	_dibujar()


func _process(delta: float) -> void:
	_t += delta
	_dibujar()


## Se levanta al salir y después va viva: sube y baja un poco, como empujada desde atrás.
func _dibujar() -> void:
	var crece := smoothstep(0.0, NACE, _t)
	AguaTambor.forma(_ola, 1.0 - crece + 0.10 * crece * (0.5 - 0.5 * cos(_t * 17.0)), 0.0)
	_ola.scale = TAMANO * Vector3(lerpf(0.6, 1.0, crece), 1.0, 1.0)
	_estela.scale = Vector3(TAMANO.x, 1.0, clampf(_recorrido, 0.05, ESTELA))


## Se acabó: se deshace en el lugar.
func _reventar() -> void:
	Salpicadura.ola(get_parent(), _ola.global_transform, ambar)
	queue_free()


func _physics_process(delta: float) -> void:
	var antes := global_position
	var choque := _choque(antes, antes + direccion * VELOCIDAD * delta)
	global_position = choque.position - Vector3.UP * ALTURA_CHOQUE if choque else antes + direccion * VELOCIDAD * delta
	_recorrido += VELOCIDAD * delta
	if not _paso:
		_buscar(antes)
	if is_queued_for_deletion():
		return
	var terrario := get_tree().get_first_node_in_group("terrario") as Terrario
	var local := global_position - terrario.global_position
	var vidrio := _junto_al_vidrio(local)
	if choque:
		# contra el vidrio, o contra el borde del piso que sube junto al vidrio
		if vidrio != Vector3.ZERO:
			_hacer_eco(vidrio)
		elif _es_pared(choque.collider):
			_hacer_eco(choque.normal)
		_reventar()
		return
	if _recorrido > LARGO or not Terrario.INTERIOR.grow(0.5).has_point(local):
		if _recorrido <= LARGO:
			_hacer_eco(vidrio)
		_reventar()


## Si está a menos de ECO_BORDE del vidrio, hacia dónde mira ese vidrio (hacia adentro); si no, cero.
func _junto_al_vidrio(local: Vector3) -> Vector3:
	var z := Terrario.INTERIOR
	var n := Vector3.ZERO
	if local.x > z.end.x - ECO_BORDE:
		n.x = -1.0
	elif local.x < z.position.x + ECO_BORDE:
		n.x = 1.0
	if local.z > z.end.z - ECO_BORDE:
		n.z = -1.0
	elif local.z < z.position.z + ECO_BORDE:
		n.z = 1.0
	return n.normalized()


## Una pared del terrario: el vidrio, o las paredes de la arena.
func _es_pared(cuerpo: Object) -> bool:
	return cuerpo is Node and (Terrario.es_vidrio(cuerpo) or String((cuerpo as Node).name).begins_with("Pared"))


## Rebota en el vidrio: un rato después sale otra igual, para el otro lado.
func _hacer_eco(normal: Vector3) -> void:
	normal.y = 0.0
	if not eco or es_eco or absf(direccion.y) > 0.15 or normal.length() < 0.5:
		return
	normal = normal.normalized()
	var vuelta := direccion.bounce(normal)
	vuelta.y = 0.0
	var otra := OndaRecta.new()
	otra.dano = dano
	otra.fuerza = fuerza
	otra.ambar = ambar
	otra.autor = autor
	otra.es_eco = true
	otra.direccion = vuelta.normalized()
	otra.position = Vector3(global_position.x, global_position.y, global_position.z) + normal * 0.8
	var padre := get_parent()
	padre.get_tree().create_timer(ECO_TARDA, false, true).timeout.connect(func() -> void:
		if is_instance_valid(padre):
			padre.add_child(otra)
			Sonidos.tocar(otra, "sapo_tambor", -6.0, 0.8)
		else:
			otra.free())


## Lo primero que se interpone entre donde estaba y donde va a estar, sin contar al sapo.
func _choque(desde: Vector3, hasta: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(desde + Vector3.UP * ALTURA_CHOQUE, hasta + Vector3.UP * ALTURA_CHOQUE, CAPAS_FRENAN)
	if autor is CollisionObject3D:
		q.exclude = [(autor as CollisionObject3D).get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _buscar(antes: Vector3) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not arana:
		return
	var cerca := Geometry3D.get_closest_point_to_segment(arana.global_position, antes, global_position)
	var d := arana.global_position - cerca
	if Vector2(d.x, d.z).length() > MEDIO + CUERPO or d.y > ALTO or d.y < -2.0:
		return
	_paso = true
	var golpe := Golpe.new(dano, fuerza, autor)
	golpe.direccion = direccion
	golpe.punto = arana.global_position + Vector3.UP * 0.6
	arana.vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)
	if golpe.resultado != Golpe.Resultado.IGNORADO:
		_reventar()
