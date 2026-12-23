class_name Arana
extends CharacterBody3D
## Controles de la tarántula. Los números de acá se cambian jugando, con Tab.

@export var camara: Node3D
@export_group("Moverse")
@export var velocidad_caminar := 3.6
@export var velocidad_correr := 6.6
@export var aceleracion := 30.0
@export var giro := 9.0
@export_group("Saltar y esquivar")
@export var fuerza_salto := 8.2
@export var gravedad := 22.0
@export var velocidad_esquive := 12.0
@export var tiempo_esquive := 0.24
@export var espera_esquive := 0.45
@export_group("Katana")
@export var ritmo_katana := 1.0
@export var empuje_ataque := 4.5

var usa_mouse := true ## falso con el panel abierto, para que tocar una barra no sea un ataque
var _inicio := Transform3D.IDENTITY
var _esquive := 0.0
var _espera := 0.0
var _hacia := Vector3.ZERO
var _salto_pedido := 0.0 ## perdona apretar un poco antes de tocar el piso
var _piso_reciente := 0.0 ## y un poco después de salir del borde

@onready var cuerpo: CuerpoArana = $Cuerpo


func _ready() -> void:
	_inicio = global_transform


func reiniciar() -> void:
	global_transform = _inicio
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	cuerpo.reiniciar()


func _physics_process(delta: float) -> void:
	var palanca := Input.get_vector("izquierda", "derecha", "adelante", "atras")
	var rumbo := Vector3(palanca.x, 0, palanca.y).rotated(Vector3.UP, camara.rotation.y)
	var frente := global_basis.z
	_espera -= delta
	_salto_pedido -= delta
	_piso_reciente = 0.12 if is_on_floor() else _piso_reciente - delta

	if Input.is_action_just_pressed("saltar"):
		_salto_pedido = 0.12
	if Input.is_action_just_pressed("esquivar") and usa_mouse and _espera <= 0.0 and is_on_floor():
		_hacia = rumbo.normalized() if rumbo.length() > 0.2 else -frente
		_esquive = tiempo_esquive
		_espera = tiempo_esquive + espera_esquive
		cuerpo.katana.cancelar()
	if Input.is_action_just_pressed("atacar") and usa_mouse and _esquive <= 0.0 and cuerpo.katana.atacar():
		_arrancar_corte(rumbo)
	if cuerpo.katana.avanzar(delta, ritmo_katana):
		_arrancar_corte(rumbo)

	var plana := Vector3(velocity.x, 0, velocity.z)
	if _esquive > 0.0:
		_esquive -= delta
		plana = _hacia * velocidad_esquive * smoothstep(-0.25, 0.6, _esquive / tiempo_esquive)
	elif cuerpo.katana.ocupada():
		plana = plana.move_toward(Vector3.ZERO, aceleracion * 0.6 * delta)
	else:
		var tope := velocidad_correr if Input.is_action_pressed("correr") else velocidad_caminar
		plana = plana.move_toward(rumbo * tope, aceleracion * (1.0 if is_on_floor() else 0.35) * delta)
		if rumbo.length() > 0.1:
			rotation.y = rotate_toward(rotation.y, atan2(rumbo.x, rumbo.z), giro * delta)

	var caida := velocity.y
	velocity = Vector3(plana.x, velocity.y - gravedad * delta, plana.z)
	if _salto_pedido > 0.0 and _piso_reciente > 0.0 and _esquive <= 0.0:
		velocity.y = fuerza_salto
		_salto_pedido = 0.0
		_piso_reciente = 0.0
	var volaba := not cuerpo.en_piso
	move_and_slide()
	cuerpo.en_piso = is_on_floor()
	cuerpo.velocidad = get_real_velocity()
	if volaba and is_on_floor():
		cuerpo.aterrizar(-caida)


## Al empezar un corte apunta hacia donde se está moviendo y da un pasito.
func _arrancar_corte(rumbo: Vector3) -> void:
	if rumbo.length() > 0.2:
		rotation.y = atan2(rumbo.x, rumbo.z)
	if is_on_floor():
		var f := global_basis.z * empuje_ataque
		velocity.x = f.x
		velocity.z = f.z
