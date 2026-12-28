class_name Filo
extends MeshInstance3D
## La parte de un arma que corta. Barre el espacio entre un cuadro y el siguiente,
## así un golpe rápido no atraviesa a nadie sin tocarlo. También dibuja la estela.

signal impacto(zona: ZonaGolpeable, golpe: Golpe)

const MUESTRAS := 7
const LARGO_ESTELA := 14
## El color de la estela de un corte común.
const COMUN := Color(1.0, 0.97, 0.88)
const DORADO := Color(1.0, 0.80, 0.25)
const VIOLETA := Color(0.66, 0.40, 1.0)
const VERDE := Color(0.50, 0.90, 0.15)

## De 0 a 1: cuánta fuerza junta la hoja. La estela sale más ancha y dorada.
var carga := 0.0
## El color de la estela sin carga y con la carga llena.
var tono := COMUN
var lleno := DORADO
## El corte envenena: la estela sale verde.
var veneno := false
## El corte es de las hoces de la mantis: la estela sale violeta.
var fantasma := false
## Grupo de los que están de su lado: les pasa de largo. Si no, el primero que se cruza frena el golpe.
var no_toca := &""
## Cuánto más abajo de la hoja también corta: para el que pega desde más arriba que la araña.
var grueso := 0.0
## Desde dónde corta también lo que queda entre el que pega y la hoja: para hojas largas, que si no le pasan por atrás a
## la que está pegada. Sin poner, corta solo la hoja.
var cuerpo := Vector3.INF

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


## Las dos puntas de la parte que corta, en el mundo.
func base() -> Vector3:
	return _base


func punta() -> Vector3:
	return _punta


## Se llama en cada paso de física con la hoja en el mundo.
func mover(abajo: Vector3, arriba: Vector3) -> void:
	if _golpe and _hay_previo:
		_barrer(abajo, arriba)
	_dibujar(abajo, arriba)
	_base = abajo
	_punta = arriba
	_hay_previo = true


func _barrer(abajo: Vector3, arriba: Vector3) -> void:
	var corte := arriba - _punta
	if cuerpo.is_finite():
		for i in MUESTRAS * 2:  # en abanico, así tampoco se saltea a la que está en el medio
			_buscar(cuerpo, _punta.lerp(arriba, float(i + 1) / (MUESTRAS * 2)), corte)
		_buscar(cuerpo, abajo, corte)
	for baja: Vector3 in ([Vector3.ZERO] if grueso == 0.0 else [Vector3.ZERO, Vector3.DOWN * grueso * 0.5, Vector3.DOWN * grueso]):
		_buscar(abajo + baja, arriba + baja, corte)
		for i in MUESTRAS:
			var s := float(i) / (MUESTRAS - 1)
			_buscar(_base.lerp(_punta, s) + baja, abajo.lerp(arriba, s) + baja, corte)


func _buscar(desde: Vector3, hasta: Vector3, corte: Vector3) -> void:
	if not _golpe or desde.is_equal_approx(hasta):
		return
	var q := PhysicsRayQueryParameters3D.create(desde, hasta, 4)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.hit_from_inside = true
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	while r and no_toca and _es_de_los_suyos(r.collider):
		var afuera := q.exclude
		afuera.append(r.rid)
		q.exclude = afuera
		r = get_world_3d().direct_space_state.intersect_ray(q)
	if not r:
		return
	var zona := r.collider as ZonaGolpeable
	if not zona or not zona.vida or zona.vida in _tocados or (_golpe.autor and _golpe.autor.is_ancestor_of(zona)):
		return
	_tocados.append(zona.vida)
	var golpe := _golpe  # si lo desvían, el autor puede cortar el golpe en el acto
	golpe.punto = r.position
	golpe.zona = zona
	golpe.direccion = corte.normalized()
	zona.vida.recibir(golpe)
	impacto.emit(zona, golpe)


func _es_de_los_suyos(quien: Object) -> bool:
	var zona := quien as ZonaGolpeable
	return zona and zona.vida and zona.vida.get_parent().is_in_group(no_toca)


func _dibujar(abajo: Vector3, arriba: Vector3) -> void:
	if _golpe:
		_estela.push_front(PackedVector3Array([abajo.lerp(arriba, 0.35), arriba]))
	elif _estela:
		_estela.pop_back()
	if _estela.size() > LARGO_ESTELA:
		_estela.pop_back()
	var im := mesh as ImmediateMesh
	im.clear_surfaces()
	if _estela.size() < 2:
		return
	var color := tono.lerp(VERDE if veneno else (VIOLETA if fantasma else lleno), carga)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _estela.size():
		var a := 1.0 - float(i) / _estela.size()
		im.surface_set_color(Color(color, a * lerpf(0.15, 0.5, carga)))
		im.surface_add_vertex(_estela[i][0].lerp(_estela[i][1], 1.0 - a))
		im.surface_set_color(Color(color, a * 0.85))
		im.surface_add_vertex(_estela[i][1])
	im.surface_end()
