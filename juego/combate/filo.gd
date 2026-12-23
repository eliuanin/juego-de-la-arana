class_name Filo
extends MeshInstance3D
## La parte de un arma que corta. Barre el espacio entre un cuadro y el siguiente,
## así un golpe rápido no atraviesa a nadie sin tocarlo. También dibuja la estela.

signal impacto(zona: ZonaGolpeable, golpe: Golpe)

const MUESTRAS := 7
const LARGO_ESTELA := 14
const DORADO := Color(1.0, 0.80, 0.25)

## De 0 a 1: cuánta fuerza junta la hoja. La estela sale más ancha y dorada.
var carga := 0.0
var brillando := false     ## todavía está juntando fuerza: la hoja brilla
const DESTELLO := 0.18

var _destello := 0.0
var _golpe: Golpe
var _tocados: Array[Vida] = []
var _base: Vector3
var _punta: Vector3
var _hay_previo := false
var _estela: Array[PackedVector3Array] = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = ImmediateMesh.new()
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	material_override = m


func empezar(golpe: Golpe) -> void:
	_golpe = golpe
	_tocados.clear()


func terminar() -> void:
	_golpe = null


## Un fogonazo corto en toda la hoja: la carga está completa.
func destellar() -> void:
	_destello = DESTELLO


## Se llama en cada paso de física con la hoja en el mundo.
func mover(base: Vector3, punta: Vector3) -> void:
	if _golpe and _hay_previo:
		_barrer(base, punta)
	_dibujar(base, punta)
	_base = base
	_punta = punta
	_hay_previo = true


func _barrer(base: Vector3, punta: Vector3) -> void:
	_buscar(base, punta, punta - _punta)
	for i in MUESTRAS:
		var s := float(i) / (MUESTRAS - 1)
		_buscar(_base.lerp(_punta, s), base.lerp(punta, s), punta - _punta)


func _buscar(desde: Vector3, hasta: Vector3, corte: Vector3) -> void:
	if not _golpe or desde.is_equal_approx(hasta):
		return
	var q := PhysicsRayQueryParameters3D.create(desde, hasta, 4)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.hit_from_inside = true
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r:
		return
	var zona := r.collider as ZonaGolpeable
	if not zona or not zona.vida or zona.vida in _tocados or (_golpe.autor and _golpe.autor.is_ancestor_of(zona)):
		return
	_tocados.append(zona.vida)
	var golpe := _golpe  # si lo desvían, el autor puede cortar el golpe en el acto
	golpe.punto = r.position
	golpe.direccion = corte.normalized()
	zona.vida.recibir(golpe)
	impacto.emit(zona, golpe)


func _dibujar(base: Vector3, punta: Vector3) -> void:
	if _golpe:
		_estela.push_front(PackedVector3Array([base.lerp(punta, 0.35), punta]))
	elif _estela:
		_estela.pop_back()
	if _estela.size() > LARGO_ESTELA:
		_estela.pop_back()
	var im := mesh as ImmediateMesh
	im.clear_surfaces()
	_destello = maxf(_destello - get_physics_process_delta_time(), 0.0)
	if brillando and carga > 0.0:
		_dibujar_carga(im, base, punta)
	if _estela.size() < 2:
		return
	var color := Color(1.0, 0.97, 0.88).lerp(DORADO, carga)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _estela.size():
		var a := 1.0 - float(i) / _estela.size()
		im.surface_set_color(Color(color, a * lerpf(0.15, 0.5, carga)))
		im.surface_add_vertex(_estela[i][0].lerp(_estela[i][1], 1.0 - a))
		im.surface_set_color(Color(color, a * 0.85))
		im.surface_add_vertex(_estela[i][1])
	im.surface_end()


## Una llama finita alrededor de la hoja, de cara a la cámara.
func _dibujar_carga(im: ImmediateMesh, base: Vector3, punta: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var fogonazo := _destello / DESTELLO
	var medio := (base + punta) * 0.5
	var costado := (punta - base).cross(cam.global_position - medio).normalized()
	var ancho := 0.05 + 0.07 * carga + 0.22 * fogonazo
	var color := DORADO.lerp(Color.WHITE, fogonazo)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado: float in [-1.0, 1.0]:
		for v: Vector3 in [base, punta + (punta - base) * 0.12 * carga, base.lerp(punta, 0.6) + costado * ancho * lado]:
			im.surface_set_color(Color(color, 0.35 + 0.5 * carga))
			im.surface_add_vertex(v)
	im.surface_end()
