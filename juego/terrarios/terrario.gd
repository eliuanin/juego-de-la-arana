class_name Terrario
extends Node3D
## Un terrario: modelo, piso, paredes y límites. Sirve para la casa y para las arenas.
## Las colisiones ya vienen en el modelo.

## Zona donde se puede estar, en unidades internas (piso en y = 0). Es la del terrario que está en juego:
## cada uno pone la suya al entrar.
static var INTERIOR := AABB(Vector3(-13, 0, -8.5), Vector3(26, 7.2, 17))

## Tamaño de este terrario.
@export var interior := AABB(Vector3(-13, 0, -8.5), Vector3(26, 7.2, 17))

## Distancia entre el choque de las paredes y el vidrio que se ve.
const HUECO_VIDRIO := 0.17

const TINTA := {"madera": 2.6, "laton": 2.1}
const BRILLO := {"laton": Vector2(0.35, 0.95)}

## A quién tiene fijado la cámara, si hay alguien: tampoco lo tiene que tapar nada.
var fijado: Node3D

@onready var modelo: Node3D = $Modelo


func _enter_tree() -> void:
	INTERIOR = interior


func _ready() -> void:
	add_to_group("terrario")
	for nodo in modelo.find_children("*", "MeshInstance3D", true, false):
		_vestir(nodo)


## Si un choque es una de las cuatro paredes de vidrio.
static func es_vidrio(cuerpo: Node) -> bool:
	for lado: String in ["choque_fondo", "choque_frente", "choque_izquierda", "choque_derecha"]:
		if String(cuerpo.name).begins_with(lado) or (cuerpo.get_parent() and String(cuerpo.get_parent().name).begins_with(lado)):
			return true
	return false


## Punto del interior al que apunta una línea, aunque la cámara esté del otro lado del vidrio.
func punto_apuntado(desde: Vector3, dir: Vector3) -> Vector3:
	var o := desde - global_position
	var entra := 0.0
	var sale := INF
	for i in 3:
		if absf(dir[i]) < 1e-6:
			continue
		var a := (INTERIOR.position[i] - o[i]) / dir[i]
		var b := (INTERIOR.end[i] - o[i]) / dir[i]
		entra = maxf(entra, minf(a, b))
		sale = minf(sale, maxf(a, b))
	if sale <= entra:  # apunta afuera del terrario: el lugar más cercano
		var p := o + dir * maxf(entra, 0.0)
		return global_position + p.clamp(INTERIOR.position, INTERIOR.end)
	var q := PhysicsRayQueryParameters3D.create(desde + dir * (entra + 0.02), desde + dir * (sale + 0.2), 1 | 8)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position if r else desde + dir * sale


## Esconde los vidrios y la tapa que quedan entre la cámara y el interior.
func despejar_vista(camara: Vector3, activo := true) -> void:
	var p := camara - global_position
	var ocultar := {
		"vidrio_fondo": p.z < INTERIOR.position.z,
		"puerta_izquierda": p.z > INTERIOR.end.z,
		"puerta_derecha": p.z > INTERIOR.end.z,
		"vidrio_izquierda": p.x < INTERIOR.position.x,
		"vidrio_derecha": p.x > INTERIOR.end.x,
		"tapa": p.y > INTERIOR.end.y,
	}
	for nombre: String in ocultar:
		var pieza := modelo.get_node_or_null(nombre) as Node3D
		if pieza:
			pieza.visible = not (activo and ocultar[nombre])


func _vestir(malla: MeshInstance3D) -> void:
	if malla.name == "tapa":
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in malla.mesh.get_surface_count():
		var original := malla.mesh.surface_get_material(i) as BaseMaterial3D
		var tipo := original.resource_name
		match tipo:
			"vidrio":
				malla.set_surface_override_material(i, _vidrio(original.albedo_texture))
				malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if malla.mesh.get_surface_count() == 1 else malla.cast_shadow
			"malla":
				malla.set_surface_override_material(i, EstiloComic.pintura(null, Color("2a1d26")))
			_:
				var b: Vector2 = BRILLO.get(tipo, Vector2(0.0, 0.95))
				malla.set_surface_override_material(i, EstiloComic.pintura(original.albedo_texture, Color.WHITE, b.x, b.y))
		if TINTA.has(tipo):
			EstiloComic.agregar_tinta(malla, i, TINTA[tipo], 22.0)


func _vidrio(textura: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = textura
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
