class_name Terrario
extends Node3D
## Un terrario: modelo, piso, paredes y límites. Sirve para la casa y para las arenas.
## Las colisiones ya vienen en el modelo.

## Zona donde se puede estar, en unidades internas (piso en y = 0). Es la del terrario que está en juego:
## cada uno pone la suya al entrar.
static var INTERIOR := AABB(Vector3(-26, 0, -17), Vector3(52, 11.2, 34))

## Tamaño de este terrario.
@export var interior := AABB(Vector3(-26, 0, -17), Vector3(52, 11.2, 34))

## Distancia entre el choque de las paredes y el vidrio que se ve.
const HUECO_VIDRIO := 0.17

## Los postes de las esquinas del marco, hacia afuera, y cuánto antes de tapar se esconden.
const GRUESO_POSTE := 1.7
const MARGEN_POSTE := 0.8

## Lo que tapa a la araña no se borra: queda apenas visible. Cuánto se ve (0 = nada, 1 = entero), y cuánto si es
## la pieza de la que ella está agarrada.
const VELO := 0.25
const VELO_AGARRE := 0.5
## Arranca más visible y se aclara enseguida, para que no cambie de golpe.
const VELO_ENTRA := 0.7
const VELO_RAPIDEZ := 12.0

const TINTA := {"madera": 2.6, "laton": 2.1}
const BRILLO := {"laton": Vector2(0.35, 0.95)}

## A quién tiene fijado la cámara, si hay alguien: tampoco lo tiene que tapar nada.
var fijado: Node3D

var _velados := {}  # cada material y su versión translúcida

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


## Un jefe o el muñeco. Algunas rocas también están en su capa, pero además en la del escenario.
static func es_enemigo(cuerpo: Object) -> bool:
	return cuerpo is CollisionObject3D and cuerpo.collision_layer & 9 == 8


## Punto del interior al que apunta una línea, aunque la cámara esté del otro lado del vidrio.
func punto_apuntado(desde: Vector3, dir: Vector3) -> Vector3:
	return apuntado(desde, dir).position


## Lo mismo, y además a qué le da ("collider"; null si no le da a nada). Un enemigo que quedó del lado de la cámara,
## atrás de la araña, no cuenta: se apunta a lo que ella tiene adelante.
func apuntado(desde: Vector3, dir: Vector3) -> Dictionary:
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
		return {"position": global_position + p.clamp(INTERIOR.position, INTERIOR.end), "collider": null}
	var q := PhysicsRayQueryParameters3D.create(desde + dir * (entra + 0.02), desde + dir * (sale + 0.2), 1 | 8)
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	var hasta_arana := (arana.global_position - desde).dot(dir) if arana else 0.0
	var adelante := Vector3(dir.x, 0, dir.z).normalized()
	var saltear: Array[RID] = []
	for i in 8:
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if not r:
			break
		# lo escondido que quedó entre la cámara y la araña no se ve: se apunta a lo que hay detrás.
		# Mirando para abajo, lo mismo con todo lo escondido y con lo que la araña tiene encima: al piso.
		var pasa: bool = escondida(r.collider) and (dir.y < 0.0 or (r.position - desde).dot(dir) <= hasta_arana)
		if arana and es_enemigo(r.collider):
			# si ella está encima de él, o él colgado encima de ella, se le tira igual
			pasa = (r.position - arana.global_position).dot(adelante) < 0.0 and r.collider.global_position.y < arana.global_position.y + 3.0 \
					and (dir.y > 0.0 or (r.position - desde).dot(dir) <= hasta_arana)
		if not pasa and not (dir.y < 0.0 and arana and _le_da_de_abajo(arana, r)):
			return r
		saltear.append(r.rid)
		q.exclude = saltear
	return {"position": desde + dir * sale, "collider": null}


## Si la cámara ve esa pieza desde arriba pero la araña está debajo: su telaraña pegaría en la cara de abajo.
func _le_da_de_abajo(arana: Node3D, visto: Dictionary) -> bool:
	if visto.collider.collision_layer & 8:  # a los enemigos se les tira igual
		return false
	var boca := arana.global_transform * TelaranaArana.BOCA
	var q := PhysicsRayQueryParameters3D.create(boca, boca + (visto.position - boca) * 1.01, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return not r.is_empty() and r.normal.y < -0.5 and (visto.normal.y > 0.5 or r.collider == visto.collider)


## De qué es el piso en ese lugar: uno de los SUELOS de combate/piso_roto.gd.
func suelo_en(_punto: Vector3) -> StringName:
	return &"tierra"


## Si esa pieza del escenario está escondida porque tapaba.
func escondida(_nodo: Node) -> bool:
	return false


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
	_despejar_postes(camara, get_tree().get_first_node_in_group("aranas") as Node3D if activo else null)


## Con la cámara afuera, un poste de esquina del marco puede quedar justo adelante de la araña.
func _despejar_postes(camara: Vector3, arana: Node3D) -> void:
	if arana:
		for m: Material in _velados.values():
			_centrar_velo(m, arana.global_position + Vector3.UP)
	var marcos := _marcos()
	if not marcos:
		return
	var tapa := [false, false, false, false]
	if arana:
		for i in 4:
			var esquina := global_position + Vector3(INTERIOR.end.x if i % 2 else INTERIOR.position.x, 0, INTERIOR.end.z if i > 1 else INTERIOR.position.z)
			var afuera := (esquina - global_position).sign() * GRUESO_POSTE
			var poste := AABB(esquina, Vector3.ZERO).expand(esquina + afuera).expand(esquina + Vector3.UP * INTERIOR.end.y)
			tapa[i] = poste.grow(MARGEN_POSTE).intersects_segment(camara, arana.global_position + Vector3.UP) != null
	for marco: Node3D in marcos:
		var suyo := tapa.has(true)
		if marco.name.begins_with("Poste"):  # postes sueltos: se esconde solo el que tapa
			var i := int(marco.global_position.x > global_position.x) + 2 * int(marco.global_position.z > global_position.z)
			suyo = tapa[i]
		if suyo == marco.get_meta("escondido", false):
			continue
		marco.set_meta("escondido", suyo)
		var mallas := marco.find_children("*", "GeometryInstance3D", true, false)
		if marco is GeometryInstance3D:
			mallas.append(marco)
		if suyo and not marco.has_meta("velos"):
			marco.set_meta("velos", mallas.filter(func(m: Node) -> bool: return m is MeshInstance3D).map(_velo_de))
		for velo: MeshInstance3D in marco.get_meta("velos", []):
			velo.visible = suyo
			velo.set_instance_shader_parameter("fuerza", VELO)
		for malla: GeometryInstance3D in mallas:
			if malla in marco.get_meta("velos", []):
				continue
			if not malla.has_meta("sombra"):
				malla.set_meta("sombra", malla.cast_shadow)
				malla.set_meta("capas", malla.layers)
			var sombra: int = malla.get_meta("sombra")
			if sombra == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				malla.layers = 0 if suyo else malla.get_meta("capas")
			else:  # deja la sombra, así el cambio se nota menos
				malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if suyo else sombra


## Una copia translúcida de esa malla. La sombra la sigue haciendo la original.
func _velo_de(malla: MeshInstance3D) -> MeshInstance3D:
	var velo := MeshInstance3D.new()
	velo.name = "Velo"
	velo.mesh = malla.mesh
	velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in malla.mesh.get_surface_count():
		var material := malla.get_active_material(i)
		if not _velados.has(material):
			_velados[material] = EstiloMundo.velar(material)
		velo.set_surface_override_material(i, _velados[material])
	malla.add_child(velo)
	return velo


func _centrar_velo(m: Material, cuerpo: Vector3) -> void:
	(m as ShaderMaterial).set_shader_parameter("arana", cuerpo)
	if m.next_pass:
		_centrar_velo(m.next_pass, cuerpo)


## Lo que sostiene las esquinas: cada terrario tiene el suyo.
func _marcos() -> Array[Node]:
	return modelo.find_children("marco", "", false)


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
