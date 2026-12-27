class_name OjosGekko
extends Node3D
## El resplandor de los ojos de Yamori en la fase 2, para encontrarlo en la oscuridad: un halo en cada ojo, una luz ámbar que
## le alumbra la cara y la pared donde está, y una estela cuando salta. Cuanto más cerrada la noche, más brillan.

const COLOR := Color(1.0, 0.70, 0.18)
const PELIGRO := Color(1.0, 0.10, 0.06)
const HALO := 2.3
## De lejos el halo se agranda, para que no se pierda: desde qué distancia, y hasta cuánto.
const DE_LEJOS := 13.0
const HALO_LEJOS := 1.9
const ALCANCE := 6.5
const ENERGIA := 1.5
## La estela: cuánto tiempo atrás llega, hasta qué largo, y qué tan ancha es.
const ESTELA := 0.11
const ESTELA_LARGO := 5.0
const ESTELA_ANCHO := 0.75

## De 0, apagados, a 1.
var fuerza := 0.0
## De 0 a 1: cuánto se le ponen rojos, porque lo que viene no se desvía. Se ven aunque estén apagados.
var peligro := 0.0
## Camuflado, de 0 a 1: los ojos se ven igual, pero no alumbran la pared, que lo delataría.
var escondido := 0.0

var _huesos: Skeleton3D
var _cabeza: int
var _ojos: Array[Vector3] = []   # el medio de cada uno, en los ejes de la cabeza
var _afuera: Array[Vector3] = []  # y para dónde mira
var _halos: Array[MeshInstance3D] = []
var _estelas: Array[MeshInstance3D] = []
var _antes := []                 # por dónde pasaron: [hace cuánto, un ojo, el otro]
var _luz := OmniLight3D.new()
var _t := 0.0
var _rojo := 0.0
var _color := COLOR


func armar(huesos: Skeleton3D, malla: MeshInstance3D) -> void:
	_huesos = huesos
	_cabeza = huesos.find_bone("cabeza")
	top_level = true
	var al_hueso := huesos.get_bone_global_rest(_cabeza).affine_inverse()
	var puntos: PackedVector3Array = malla.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for lado: float in [1.0, -1.0]:
		var caja := AABB()
		for p in puntos:
			if p.x * lado > 0.0:
				caja = caja.expand(p) if caja.size or caja.position else AABB(p, Vector3.ZERO)
		_ojos.append(al_hueso * caja.get_center())
		_afuera.append((al_hueso.basis * Vector3(lado, 0.25, 0.55)).normalized())
		_halos.append(_brillo())
		_estelas.append(_brillo())
	_luz.light_color = COLOR
	_luz.omni_range = ALCANCE
	_luz.shadow_enabled = false
	add_child(_luz)
	hide()


func _brillo() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = QuadMesh.new()
	var redondo := GradientTexture2D.new()
	redondo.fill = GradientTexture2D.FILL_RADIAL
	redondo.fill_from = Vector2(0.5, 0.5)
	redondo.fill_to = Vector2(0.5, 0.0)
	redondo.gradient = Gradient.new()
	redondo.gradient.offsets = [0.0, 0.22, 0.55, 1.0]
	redondo.gradient.colors = [Color.WHITE, Color(0.55, 0.55, 0.55), Color(0.14, 0.14, 0.14), Color.BLACK]
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	luz.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	luz.cull_mode = BaseMaterial3D.CULL_DISABLED
	luz.albedo_texture = redondo
	m.material_override = luz
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func pasar(delta: float) -> void:
	_rojo = lerpf(_rojo, peligro, 1.0 - exp(-14.0 * delta))
	_color = COLOR.lerp(PELIGRO, _rojo)
	_luz.light_color = _color
	var brilla := maxf(fuerza, _rojo)
	visible = brilla > 0.01
	var camara := get_viewport().get_camera_3d()
	if not visible or not camara:
		_antes.clear()
		return
	_t += delta
	var cabeza := _huesos.global_transform * _huesos.get_bone_global_pose(_cabeza)
	var ahora := [_t, cabeza * _ojos[0], cabeza * _ojos[1]]
	_antes.append(ahora)
	while _antes[0][0] < _t - ESTELA:
		_antes.pop_front()
	var late := 1.0 + 0.08 * sin(_t * 5.0)
	for i in 2:
		var ojo: Vector3 = ahora[i + 1]
		var a_camara := (camara.global_position - ojo).normalized()
		var se_ve := smoothstep(-0.25, 0.35, (cabeza.basis * _afuera[i]).normalized().dot(a_camara))
		var x := camara.global_basis.x
		var y := a_camara.cross(x).normalized()
		_halos[i].global_transform = Transform3D(Basis(y.cross(a_camara), y, a_camara) * HALO * late * clampf(camara.global_position.distance_to(ojo) / DE_LEJOS, 1.0, HALO_LEJOS) * (0.75 + 0.25 * brilla), ojo + a_camara * 0.7)
		_pintar(_halos[i], se_ve * brilla)
		var viene: Vector3 = _antes[0][i + 1]
		var largo := minf(ojo.distance_to(viene), ESTELA_LARGO)
		_estelas[i].visible = largo > 0.8
		if _estelas[i].visible:
			var va := (ojo - viene).normalized()
			var ancho := va.cross(a_camara).normalized()
			_estelas[i].global_transform = Transform3D(Basis(va * (largo + 1.0), ancho * ESTELA_ANCHO, a_camara), ojo - va * largo * 0.5 + a_camara * 0.3)
			_pintar(_estelas[i], brilla * 0.8 * smoothstep(0.8, 2.5, largo))
	_luz.global_position = cabeza * ((_ojos[0] + _ojos[1]) * 0.5) + _huesos.global_basis * Vector3(0, 0.7, 1.4)
	_luz.light_energy = ENERGIA * brilla * late * (1.0 - 0.85 * escondido)


func _pintar(m: MeshInstance3D, cuanto: float) -> void:
	(m.material_override as StandardMaterial3D).albedo_color = Color(_color.r * cuanto, _color.g * cuanto, _color.b * cuanto)
