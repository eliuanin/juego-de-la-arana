extends Node3D
## Cámara de pelea: sigue a la araña desde atrás y se gira con el mouse o la palanca derecha.

@export var objetivo: Node3D
@export var distancia := 5.6
@export var altura := 1.35
@export var sensibilidad := 1.0
@export var suavidad := 12.0
## Cuánto puede salirse del vidrio. Interior: 16 de ancho y 10 de fondo.
@export var margen_afuera := 2.2

var giro := PI
var inclinacion := -0.36

@onready var camara: Camera3D = $Camera3D


func _ready() -> void:
	global_position = objetivo.global_position + Vector3.UP * altura
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		giro -= evento.screen_relative.x * 0.0032 * sensibilidad
		inclinacion -= evento.screen_relative.y * 0.0026 * sensibilidad
	elif evento.is_action_pressed("camara_acercar"):
		distancia = maxf(distancia - 0.5, 3.5)
	elif evento.is_action_pressed("camara_alejar"):
		distancia = minf(distancia + 0.5, 10.0)


func _physics_process(delta: float) -> void:
	var palanca := Input.get_vector("camara_izquierda", "camara_derecha", "camara_arriba", "camara_abajo")
	giro -= palanca.x * 2.8 * sensibilidad * delta
	inclinacion -= palanca.y * 1.8 * sensibilidad * delta
	inclinacion = clampf(inclinacion, -1.25, 0.12)
	global_position = global_position.lerp(objetivo.global_position + Vector3.UP * altura, 1.0 - exp(-suavidad * delta))
	rotation = Vector3(0, giro, 0)
	var atras := Vector3(0, 0, 1).rotated(Vector3.RIGHT, inclinacion).rotated(Vector3.UP, giro)
	var p := global_position + atras * distancia
	# contra un vidrio la cámara se asoma apenas afuera y sube, en vez de pegarse a la araña
	var q := Vector3(clampf(p.x, -8.0 - margen_afuera, 8.0 + margen_afuera), maxf(p.y, 0.8), clampf(p.z, -5.0 - margen_afuera, 5.0 + margen_afuera))
	q.y += Vector2(p.x - q.x, p.z - q.z).length() * 0.8
	camara.global_position = q
	camara.look_at(global_position)
