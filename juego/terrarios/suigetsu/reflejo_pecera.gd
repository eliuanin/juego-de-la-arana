class_name ReflejoPecera
extends Node3D
## Lo que se ve en los vidrios cuando el pez anda cerca: no es él, es el pez contrario, en el mismo lugar y haciendo lo mismo.
## Es una pista de la pelea: con él abajo del agua, el otro le va al lado por la pared y se aclara cuanto más cerca está,
## así que mirando alrededor se sabe por dónde anda y por dónde va a salir.
##
## El contrario está parado de verdad encima del pez, pero en una capa que solo ven las cámaras de acá. Lo retratan dos cámaras, una por eje, desde el vidrio que tiene más cerca de cada lado; cada retrato va en una hoja
## pegada a ese vidrio. Las paredes lejanas no lo reflejan. Sin pez, o en el medio de la pecera, no dibuja nada.

## Las cámaras ven solo esta capa: la del contrario. Las demás cámaras ven de la 1 a la 20, y esta es la 21.
const CAPA := 1 << 20
const RETRATO := 512
## Cuánto entra en el retrato, en unidades del juego: el pez con sus velos.
const ABARCA := 30.0
## El medio del cuerpo, contando desde su raíz.
const MEDIO := 6.5
## Con él hundido, a esta altura del vidrio queda el medio del reflejo.
const ALTURA := 9.0
## Entre estas dos partes del camino al vidrio (0 = el medio de la pecera, 1 = contra el vidrio) aparece del todo.
const APARECE := Vector2(0.12, 0.60)
const SEPARA := 0.12
const LUZ := Color(0.80, 0.87, 1.0)

const SOMBRA := preload("res://terrarios/suigetsu/reflejo.gdshader")

var pez: Node3D
## El que se ve en el vidrio. Mientras tanto no está en la pecera: nadie más lo ve.
var contrario: Node3D
var _camaras: Array[Camera3D] = []
var _fotos: Array[SubViewport] = []
var _hojas: Array[MeshInstance3D] = []

@onready var arena: Terrario = owner if owner is Terrario else get_parent()


func _ready() -> void:
	var aire := Environment.new()
	aire.background_mode = Environment.BG_CLEAR_COLOR
	aire.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire.ambient_light_color = LUZ
	aire.ambient_light_energy = 0.75
	for i in 2:
		var foto := SubViewport.new()
		foto.size = Vector2i.ONE * RETRATO
		foto.transparent_bg = true
		foto.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(foto)
		var camara := Camera3D.new()
		camara.projection = Camera3D.PROJECTION_ORTHOGONAL
		camara.size = ABARCA
		camara.far = 90.0
		camara.cull_mask = CAPA
		camara.environment = aire
		foto.add_child(camara)
		var pintura := ShaderMaterial.new()
		pintura.shader = SOMBRA
		pintura.set_shader_parameter("foto", foto.get_texture())
		pintura.set_shader_parameter("caja_desde", arena.interior.position)
		pintura.set_shader_parameter("caja_hasta", arena.interior.end)
		pintura.render_priority = 2
		var plano := QuadMesh.new()
		plano.size = Vector2.ONE * ABARCA
		plano.material = pintura
		var hoja := MeshInstance3D.new()
		hoja.mesh = plano
		hoja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hoja.visible = false
		add_child(hoja)
		_fotos.append(foto)
		_camaras.append(camara)
		_hojas.append(hoja)


## De ahora en más, donde está "nuevo" los vidrios muestran a "otro". Con soltar() el otro vuelve a ser un pez común.
func seguir(nuevo: Node3D, otro: Node3D) -> void:
	soltar()
	pez = nuevo
	contrario = otro
	for malla: GeometryInstance3D in otro.find_children("*", "GeometryInstance3D", true, false):
		malla.layers = CAPA
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	otro.visible = true
	_ponerse()


func soltar() -> void:
	if is_instance_valid(contrario):
		for malla: GeometryInstance3D in contrario.find_children("*", "GeometryInstance3D", true, false):
			malla.layers = 1
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		contrario.visible = false
	pez = null
	contrario = null


func _ponerse() -> void:
	contrario.global_transform = pez.global_transform


func _process(_delta: float) -> void:
	if is_instance_valid(pez) and is_instance_valid(contrario):
		_ponerse()
	for i in 2:
		_reflejar(i)


func _reflejar(i: int) -> void:
	var eje := 0 if i == 0 else 2
	var fuerza := 0.0
	var medio := Vector3.ZERO
	var adentro := Vector3.ZERO  # del vidrio hacia la pecera
	if is_instance_valid(pez) and pez.is_visible_in_tree():
		medio = arena.to_local(pez.global_transform * (Vector3.UP * MEDIO))
		var hasta := arena.interior.end[eje]
		fuerza = smoothstep(APARECE.x, APARECE.y, absf(medio[eje]) / hasta)
		adentro[eje] = -signf(medio[eje])
		# el vidrio que quedó entre la cámara y la pecera no se ve, y su reflejo tampoco
		var pared := arena.modelo.get_node(["Pared" + ("Derecha" if medio.x > 0.0 else "Izquierda"), "Pared" + ("Frente" if medio.z > 0.0 else "Fondo")][i]) as Node3D
		if not pared.visible:
			fuerza = 0.0
	_hojas[i].visible = fuerza > 0.01
	_fotos[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS if fuerza > 0.01 else SubViewport.UPDATE_DISABLED
	if fuerza <= 0.01:
		return
	var donde := medio
	donde[eje] = -adentro[eje] * (arena.interior.end[eje] - SEPARA)
	donde.y = maxf(medio.y, ALTURA)
	_hojas[i].global_transform = arena.global_transform * Transform3D(Basis.looking_at(-adentro), donde)
	_camaras[i].global_transform = arena.global_transform * Transform3D(Basis.looking_at(adentro), medio - adentro * 45.0)
	var pintura := (_hojas[i].mesh as QuadMesh).material as ShaderMaterial
	pintura.set_shader_parameter("fuerza", fuerza)
	pintura.set_shader_parameter("hundido", 1.0 - smoothstep(-4.0, 2.0, medio.y))


## Cuánto se ve ahora, de 0 a 1, en el vidrio de ese eje (0 = costados, 1 = fondo y frente).
func se_ve(i: int) -> float:
	return ((_hojas[i].mesh as QuadMesh).material as ShaderMaterial).get_shader_parameter("fuerza") if _hojas[i].visible else 0.0
