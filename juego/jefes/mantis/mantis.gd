class_name Mantis
extends CharacterBody3D
## La mantis ninja, para verla en el juego: TODAVÍA NO ATACA. Se queda en guardia, gira para tenerla siempre de
## frente y recibe golpes. A media vida pasa a la fase 2: se le caen los brazos, silencio, y le salen las hoces.
## Los ataques que falta programar están en jefes/mantis/JEFE_MANTIS.md. El origen está en el piso y mira a +Z.

## Cuánto gira por segundo, en radianes; arranca si la araña se le corre más que DESDE y frena al llegar a HASTA.
const GIRO := 2.6
const DESDE := 0.5
const HASTA := 0.06
## La fase 2: desde qué parte de la vida, el silencio entre que caen los brazos y salen las hoces, y cuánto dura todo.
const FASE2_DESDE := 0.5
const SILENCIO := 1.1
const CAMBIO := 2.0

var fase := 1
var _cambiando := 0.0

@onready var vida: Vida = $Vida
@onready var modelo: ModeloMantis = $Modelo


func _ready() -> void:
	vida.defensa = _defender
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(modelo.caer)


func _physics_process(delta: float) -> void:
	_cambiando = maxf(_cambiando - delta, 0.0)
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	if vida.actual <= 0.0 or not arana:
		return
	modelo.mirar_a = arana.global_position
	var d := to_local(arana.global_position)
	var falta := atan2(d.x, d.z)
	if absf(falta) > DESDE:
		modelo.girando = true
	elif absf(falta) < HASTA:
		modelo.girando = false
	if modelo.girando and _cambiando <= 0.0:
		rotate_y(clampf(falta, -GIRO * delta, GIRO * delta))


## Mientras se transforma no le entra nada.
func _defender(_golpe: Golpe) -> Golpe.Resultado:
	return Golpe.Resultado.IGNORADO if _cambiando > 0.0 else Golpe.Resultado.RECIBIDO


func _al_golpear(golpe: Golpe) -> void:
	modelo.encajar(golpe.fuerza)
	if fase == 1 and vida.actual > 0.0 and vida.actual <= vida.maxima * FASE2_DESDE:
		_transformarse()


func _transformarse() -> void:
	fase = 2
	_cambiando = CAMBIO
	modelo.soltar_brazos()
	var t := create_tween()
	t.tween_interval(SILENCIO)
	t.tween_callback(_sacar_hoces)


func _sacar_hoces() -> void:
	if vida.actual <= 0.0:
		return
	Sonidos.tocar(self, "corte_cargado", 0.0, 0.7)
	modelo.sacar_hoces()
	_agrandar_choques()


## El cuerpo crece: los choques y las zonas, igual.
func _agrandar_choques() -> void:
	var formas := {}
	for nodo: CollisionShape3D in find_children("*", "CollisionShape3D", true, false):
		formas[nodo.shape] = true
		nodo.position *= ModeloMantis.TAMANO_FASE2
	for forma: CapsuleShape3D in formas:  # propias de esta escena: ver resource_local_to_scene
		forma.height *= ModeloMantis.TAMANO_FASE2
		forma.radius *= ModeloMantis.TAMANO_FASE2
	$Pecho.position *= ModeloMantis.TAMANO_FASE2
