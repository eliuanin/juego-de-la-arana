class_name Farolazo
## A quién le pega el farol del gekko cuando lo lleva la araña: las quemaduras mientras lo revolea y el golpe al estrellarlo.
## Cuándo pasa cada cosa lo decide arana/katana.gd; el dibujo del farol es trofeos/farol.gd.

## El revoleo: hasta dónde quema, cuánto, y cuántas veces por carga como mucho.
const ANILLO := 3.4
const QUEMA := 4.0
const QUEMADAS := 3
## Qué tan ancho pega al estrellarse, y a qué altura del piso queda su centro.
const RADIO := 2.3
const CENTRO := 0.6
## Qué franja de altura quema, desde el piso.
const ALTO := 3.0
## Lo que lo frena: el terrario, los estorbos y lo que hay para trepar.
const CAPAS_TAPAN := 1 | 8 | 16
## A qué distancia de una pared queda, si iba a pasar del otro lado.
const DE_LA_PARED := 0.7


## Dónde termina el farol yendo hacia ahí desde la araña: antes de lo que haya en el medio, y en el piso si no apunta alto.
static func donde_cae(arana: Node3D, hacia: Vector3) -> Vector3:
	var espacio := arana.get_world_3d().direct_space_state
	var de_paso: Array[RID] = []
	for zona: Node in arana.get_tree().get_nodes_in_group("objetivos"):  # los cuerpos de los enemigos no tapan
		var n := zona
		while n:
			if n is CollisionObject3D:
				de_paso.append((n as CollisionObject3D).get_rid())
			n = n.get_parent()
	var desde := arana.global_position + Vector3.UP * 1.2
	var hasta := arana.global_position + hacia
	hasta.y = maxf(hasta.y, desde.y)
	var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hasta, CAPAS_TAPAN, de_paso))
	if r:
		hasta = (r.position as Vector3).move_toward(desde, DE_LA_PARED)
	if hacia.y > 0.1:
		return hasta
	return piso(arana, hasta, de_paso)


static func piso(arana: Node3D, punto: Vector3, sin: Array[RID] = []) -> Vector3:
	var r := arana.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(punto + Vector3.UP * 0.2, punto + Vector3.DOWN * 20.0, CAPAS_TAPAN, sin))
	return r.position if r else Vector3(punto.x, Terrario.INTERIOR.position.y, punto.z)


## Revienta en ese punto: pega alrededor, raja el piso y deja fuego.
static func estrellar(arana: Node3D, punto: Vector3, dano: float, fuerza: float) -> void:
	var forma := SphereShape3D.new()
	forma.radius = RADIO
	for zona: ZonaGolpeable in _alcanza(arana, forma, punto + Vector3.UP * CENTRO):
		_pegar(arana, zona, dano, fuerza, punto + Vector3.UP * CENTRO)
	Sonidos.tocar(arana, "sapo_aplasta", -3.0, 1.35)
	Sonidos.tocar(arana, "corte_fuerte", 0.0, 0.7)
	arana.get_tree().call_group("camara_accion", "sacudir", 0.30)
	var abajo := piso(arana, punto)
	if punto.distance_to(abajo) < 1.0:
		PisoRoto.golpear(arana.get_parent(), abajo, 1.9)
	FuegoFarol.encender(arana, abajo)


## Quema a cada enemigo que esté a menos de radio, parado cerca de esa altura.
static func quemar(arana: Node3D, centro: Vector3, radio: float, dano: float) -> void:
	var forma := CylinderShape3D.new()
	forma.radius = radio
	forma.height = ALTO
	for zona: ZonaGolpeable in _alcanza(arana, forma, centro + Vector3.UP * (ALTO * 0.5 - 0.2)):
		_pegar(arana, zona, dano, 0.4, centro + Vector3.UP * 0.9)


## Una zona por enemigo.
static func _alcanza(arana: Node3D, forma: Shape3D, donde: Vector3) -> Array[ZonaGolpeable]:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = Transform3D(Basis.IDENTITY, donde)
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


static func _pegar(arana: Node3D, zona: ZonaGolpeable, dano: float, fuerza: float, desde: Vector3) -> void:
	var golpe := Golpe.new(dano, fuerza, arana)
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
