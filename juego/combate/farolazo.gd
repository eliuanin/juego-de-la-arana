class_name Farolazo
extends RefCounted
## Una barrida del farol del gekko cuando lo lleva la araña: a quién le pega y dónde deja fuego. Por dónde pasa y cuándo lo
## decide arana/katana.gd; el dibujo del farol es trofeos/farol.gd.

## Pega el farol y también la cadena, así no se saltea al que está pegado. Qué tan gruesos son.
const GRUESO := 1.1
## Cada cuántos metros cae una mancha de fuego, y cada cuántas hay una que alumbra.
const REGUERO := 1.8
const REGUERO_LUZ := 4
## Qué franja de altura quema, desde el piso.
const ALTO := 3.0
## Lo que lo frena: el terrario, los estorbos y lo que hay para trepar.
const CAPAS_TAPAN := 1 | 8 | 16
## A qué distancia de una pared pasa, si iba a ir del otro lado.
const DE_LA_PARED := 0.7

var _arana: Node3D
var _dano := 0.0
var _fuerza := 1.0
var _tocados: Array[Vida] = []
var _de_paso: Array[RID] = []          # los cuerpos de los enemigos: no lo frenan
var _ultima := Vector3.INF             # dónde cayó la última mancha
var _manchas := 0
var _quemados := {}                    # compartido entre todas las manchas: son un solo fuego


func _init(arana: Node3D, dano: float, fuerza: float) -> void:
	_arana = arana
	_dano = dano
	_fuerza = fuerza
	for zona: Node in arana.get_tree().get_nodes_in_group("objetivos"):
		var n := zona
		while n:
			if n is CollisionObject3D:
				_de_paso.append((n as CollisionObject3D).get_rid())
			n = n.get_parent()


## El farol va hacia ahí, dejando el reguero. Devuelve dónde quedó de verdad: contra una pared, la cadena se acorta.
func pasar(hacia: Vector3) -> Vector3:
	var desde := _arana.global_position + Vector3.UP * 0.9
	var r := _arana.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hacia, CAPAS_TAPAN, _de_paso))
	if r and (r.normal as Vector3).y < 0.6:  # una lomita no lo frena
		hacia = (r.position as Vector3).move_toward(desde, DE_LA_PARED)
	hacia = al_piso(_arana, hacia, _de_paso)
	_pegar_en(desde, hacia)
	_sembrar(hacia)
	return hacia


func _pegar_en(desde: Vector3, hasta: Vector3) -> void:
	var forma := CapsuleShape3D.new()
	forma.radius = GRUESO
	forma.height = maxf(desde.distance_to(hasta) + GRUESO, GRUESO * 2.0)
	var y := (hasta - desde).normalized()
	var x := y.cross(Vector3.UP).normalized() if absf(y.y) < 0.95 else Vector3.RIGHT
	for zona: ZonaGolpeable in _alcanza(_arana, forma, Transform3D(Basis(x, y, x.cross(y)), (desde + hasta) * 0.5)):
		if zona.vida in _tocados:
			continue
		_tocados.append(zona.vida)
		_pegar(_arana, zona, _dano, _fuerza, hasta, true)
		_arana.get_tree().call_group("camara_accion", "sacudir", 0.26)
		Sonidos.tocar(_arana, "sapo_aplasta", -5.0, 1.45)


func _sembrar(lugar: Vector3) -> void:
	if _ultima.is_finite() and Vector2(lugar.x - _ultima.x, lugar.z - _ultima.z).length() < REGUERO:
		return
	_ultima = lugar
	FuegoFarol.encender(_arana, piso(_arana, lugar, _de_paso), _quemados, _manchas % REGUERO_LUZ == 1)
	_manchas += 1


## Sube o baja con el piso, si no es parejo.
static func al_piso(arana: Node3D, lugar: Vector3, sin: Array[RID] = []) -> Vector3:
	return lugar + Vector3.UP * clampf(piso(arana, lugar, sin).y - arana.global_position.y, -1.5, 1.0)


static func piso(arana: Node3D, punto: Vector3, sin: Array[RID] = []) -> Vector3:
	var r := arana.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(punto + Vector3.UP * 0.4, punto + Vector3.DOWN * 20.0, CAPAS_TAPAN, sin))
	return r.position if r else Vector3(punto.x, Terrario.INTERIOR.position.y, punto.z)


## Quema a cada enemigo que esté a menos de radio, parado cerca de esa altura. quemados: a quién ya le tocó, cuántas veces y
## desde qué cuadro de física le vuelve a tocar.
static func quemar(arana: Node3D, centro: Vector3, radio: float, dano: float, quemados: Dictionary, cada: float, veces: int) -> void:
	var forma := CylinderShape3D.new()
	forma.radius = radio
	forma.height = ALTO
	var ahora := Engine.get_physics_frames()
	for zona: ZonaGolpeable in _alcanza(arana, forma, Transform3D(Basis.IDENTITY, centro + Vector3.UP * (ALTO * 0.5 - 0.2))):
		var va: Array = quemados.get(zona.vida, [0, 0])
		if va[0] >= veces or ahora < va[1]:
			continue
		quemados[zona.vida] = [va[0] + 1, ahora + int(cada * Engine.physics_ticks_per_second)]
		_pegar(arana, zona, dano, 0.4, centro + Vector3.UP * 0.9)


## Una zona por enemigo.
static func _alcanza(arana: Node3D, forma: Shape3D, donde: Transform3D) -> Array[ZonaGolpeable]:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = donde
	q.collision_mask = 4
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var zonas: Array[ZonaGolpeable] = []
	var vidas: Array[Vida] = []
	for r in arana.get_world_3d().direct_space_state.intersect_shape(q, 64):
		var zona := r.collider as ZonaGolpeable
		if not zona or not zona.vida or zona.vida in vidas or zona.vida.actual <= 0.0 or arana.is_ancestor_of(zona):
			continue
		vidas.append(zona.vida)
		zonas.append(zona)
	return zonas


static func _pegar(arana: Node3D, zona: ZonaGolpeable, dano: float, fuerza: float, desde: Vector3, corta := false) -> void:
	var golpe := Golpe.new(dano, fuerza, arana)
	golpe.corta = corta  # el farol sí; el fuego que deja, no
	golpe.de_lejos = true  # no es la katana: no se la frena ni se la contesta
	golpe.zona = zona
	var medio := zona.global_position
	for n in zona.get_children():
		if n is CollisionShape3D:
			medio = n.global_position
			break
	golpe.punto = desde.move_toward(medio, minf(1.0, desde.distance_to(medio)))
	golpe.direccion = ((medio - arana.global_position) * Vector3(1, 0, 1)).normalized()
	zona.vida.recibir(golpe)
	Impacto.mostrar(arana.get_parent(), golpe)
