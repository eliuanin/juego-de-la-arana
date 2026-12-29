extends Node3D
## Una cría que baja del lomo del escorpión en la tercera fase. Corre hacia la araña y la muerde.
## Aguanta un golpe, sea cual sea, y el segundo la mata: con el primero sale despedida y tarda en volver a morder. Si la araña está pegada a una pared, la espera abajo.

const TAMANO := 0.36
const VELOCIDAD := 4.1
const DANO := 7.0
const ALCANCE := 1.7
const ENTRE_MORDIDAS := 1.1
const AGUANTA := 2
## El primer golpe la tira así de lejos, y la deja atontada este rato.
const REBOTA := 2.6
const ATONTADA := 0.7
## Entre ellas se mantienen a esta distancia: no se apilan, la rodean.
const SEPARACION := 1.9

var objetivo: Node3D
var vida := Vida.new()
var limites := AABB()
var _modelo: Node3D
var _animacion: AnimationPlayer
var _espera := 0.6           # aterrizando: todavía no corre
var _mordida := 0.0
var _muerta := false
var _golpes := 0
var _empuje := Vector3.ZERO
var _lado := randf_range(-PI, PI)   # desde qué lado de la araña la encara


func _ready() -> void:
	add_to_group("crias_escorpion")
	vida.maxima = AGUANTA
	vida.defensa = _aguantar
	vida.golpeada.connect(_al_golpear)
	vida.suena = "cria_muere"
	add_child(vida)
	vida.agotada.connect(_morir)
	var zona := ZonaGolpeable.new()
	zona.vida = vida
	# más grande que la cría, y alto: así la katana, que corta a la altura de la araña, la alcanza
	zona.position = Vector3(0, 0.85, 0.15)
	var caja := BoxShape3D.new()
	caja.size = Vector3(2.0, 1.7, 2.4)
	var forma := CollisionShape3D.new()
	forma.shape = caja
	zona.add_child(forma)
	add_child(zona)


## Le pone el cuerpo: una copia chica del escorpión grande.
func vestir(modelo: Node3D) -> void:
	_modelo = modelo
	_modelo.scale = Vector3.ONE * TAMANO
	add_child(_modelo)
	var a := _modelo.find_children("*", "AnimationPlayer", true, false)
	if a:
		_animacion = a[0]
		_animacion.get_animation("caminar").loop_mode = Animation.LOOP_LINEAR
		_animacion.play("caminar")
		_animacion.speed_scale = 2.2


## Salta del lomo hasta el piso, en "donde".
func saltar_a(donde: Vector3) -> void:
	Sonidos.tocar(self, "cria")
	var desde := global_position
	var t := create_tween()
	t.tween_method(func(s: float) -> void:
		global_position = desde.lerp(donde, s) + Vector3.UP * sin(s * PI) * 1.6, 0.0, 1.0, 0.55)


## Cada golpe cuenta uno, por más fuerte que sea. Lo que no tiene autor la mata de una: es cuando muere el escorpión.
func _aguantar(golpe: Golpe) -> int:
	if golpe.autor:  # el daño no se toca: el mismo corte puede seguir de largo y entrarle al escorpión
		_golpes += 1
		vida.actual = 0.01 if _golpes >= AGUANTA else golpe.dano + 1.0
		if _golpes < AGUANTA:
			golpe.suena = "cria"
	return Golpe.Resultado.RECIBIDO


## El primero la despide para atrás, aplastada.
func _al_golpear(golpe: Golpe) -> void:
	if vida.actual <= 0.0 or not golpe.autor is Node3D:
		return
	var d := global_position - (golpe.autor as Node3D).global_position
	d.y = 0.0
	_empuje = (d.normalized() if d.length() > 0.05 else -global_basis.z) * REBOTA * (1.0 + 1.4 * golpe.empuja)  # el Vendaval las barre lejos
	_mordida = maxf(_mordida, ATONTADA * (1.0 + golpe.empuja) + 0.3)
	_espera = maxf(_espera, ATONTADA * (1.0 + golpe.empuja))
	if _modelo:
		var t := create_tween()
		t.tween_property(_modelo, "scale", Vector3(1.35, 0.5, 1.35) * TAMANO, 0.06)
		t.tween_property(_modelo, "scale", Vector3.ONE * TAMANO, 0.25)


func _encerrar() -> void:
	if limites.size != Vector3.ZERO:
		global_position.x = clampf(global_position.x, limites.position.x, limites.end.x)
		global_position.z = clampf(global_position.z, limites.position.z, limites.end.z)


func _physics_process(delta: float) -> void:
	if _muerta:
		return
	if _empuje.length() > 0.02:
		var paso_atras := _empuje * (1.0 - exp(-12.0 * delta))
		_empuje -= paso_atras
		global_position += paso_atras
		_encerrar()
	_espera -= delta
	_mordida -= delta
	if _espera > 0.0 or not is_instance_valid(objetivo):
		return
	var d := objetivo.global_position - global_position
	d.y = 0.0
	var lejos := d.length()
	if lejos > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-10.0 * delta))
	var arriba: bool = objetivo.get("pegada") or objetivo.global_position.y - global_position.y > 1.2
	# va a un lugar al lado de la araña, cada una desde su lado, y se aparta de las otras
	var meta := objetivo.global_position + Vector3(sin(_lado), 0, cos(_lado)) * ALCANCE * 0.85
	var hacia := meta - global_position
	hacia.y = 0.0
	var paso := hacia.normalized() * minf(VELOCIDAD * delta, hacia.length()) if lejos > ALCANCE * 0.8 or hacia.length() > 0.3 else Vector3.ZERO
	for otra: Node3D in get_tree().get_nodes_in_group("crias_escorpion"):
		if otra == self or otra.muerta():
			continue
		var lejos_otra := global_position - otra.global_position
		lejos_otra.y = 0.0
		if lejos_otra.length() < SEPARACION:
			var afuera := lejos_otra.normalized() if lejos_otra.length() > 0.01 else Vector3(cos(_lado), 0, sin(_lado))
			paso += afuera * (SEPARACION - lejos_otra.length()) * 12.0 * delta
	if lejos < ALCANCE * 0.7 and lejos > 0.01:  # no se le mete encima
		paso += -d.normalized() * (ALCANCE * 0.7 - lejos) * 6.0 * delta
	global_position += paso
	_encerrar()
	global_position.y = _suelo()
	if not arriba and lejos < ALCANCE and _mordida <= 0.0:
		_morder()


func _suelo() -> float:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, global_position + Vector3.DOWN * 20.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else global_position.y


func _morder() -> void:
	_mordida = ENTRE_MORDIDAS
	Sonidos.tocar(self, "cria")
	var v := objetivo.get("vida") as Vida
	if not v:
		return
	var g := Golpe.new(DANO, 0.5, self)
	g.punto = global_position + Vector3.UP * 0.4
	g.direccion = global_basis.z
	v.recibir(g)
	Impacto.mostrar(get_parent(), g)
	var t := create_tween()  # un saltito al morder
	t.tween_property(_modelo, "position:y", 0.3, 0.07)
	t.tween_property(_modelo, "position:y", 0.0, 0.1)


func _morir() -> void:
	if _muerta:
		return
	_muerta = true
	remove_from_group("crias_escorpion")
	for z in find_children("*", "ZonaGolpeable", true, false):
		z.collision_layer = 0
		z.remove_from_group("objetivos")
	if _animacion:
		_animacion.speed_scale = 0.0
	var t := create_tween()
	t.tween_property(self, "scale", Vector3(1.4, 0.15, 1.4), 0.12)
	t.tween_interval(0.6)
	t.tween_property(self, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(queue_free)


## El grande se muere: deja de pelear y nadie le puede pegar. Desde acá la mueve muerte_escorpion.gd.
func rendirse() -> void:
	set_physics_process(false)
	_empuje = Vector3.ZERO
	for z in find_children("*", "ZonaGolpeable", true, false):
		z.collision_layer = 0
		z.remove_from_group("objetivos")


## Mueve las patas (1) o se queda quieta (0).
func andar(cuanto: float) -> void:
	if _animacion:
		_animacion.speed_scale = 2.2 * cuanto


func muerta() -> bool:
	return _muerta
