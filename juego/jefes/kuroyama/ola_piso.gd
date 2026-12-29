class_name OlaPiso
extends MeshInstance3D
## La onda que corre por el piso cuando Kuroyama se deja caer: un aro de polvo que crece desde él. Se salta, o se desvía con F.

const SALE := 3.5
const LLEGA := 14.0
const DURA := 0.80
const ALTO := 1.0
const GRUESO := 0.9
const POLVO := Color(1.0, 0.93, 0.74, 0.95)

var _golpe: Golpe
var _t := 0.0


static func soltar(en: Node, jefe: Node3D, dano: float) -> OlaPiso:
	var o := OlaPiso.new()
	o._golpe = Golpe.new(dano, 1.0, jefe)
	o._golpe.de_lejos = true
	o._golpe.remata = true
	en.add_child(o)
	o.global_position = Vector3(jefe.global_position.x, 0.12, jefe.global_position.z)
	return o


func _init() -> void:
	var forma := TorusMesh.new()
	forma.inner_radius = 0.93
	forma.outer_radius = 1.0
	forma.rings = 56
	forma.ring_segments = 6
	mesh = forma
	var polvo := StandardMaterial3D.new()
	polvo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	polvo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	polvo.albedo_color = POLVO
	material_override = polvo
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3(SALE, 9.0, SALE)


func _physics_process(delta: float) -> void:
	_t += delta
	var s := _t / DURA
	if s >= 1.0:
		queue_free()
		return
	var r := lerpf(SALE, LLEGA, s)
	scale = Vector3(r, lerpf(12.0, 5.0, s), r)
	(material_override as StandardMaterial3D).albedo_color.a = POLVO.a * (1.0 - s * s)
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not _golpe or not arana or arana.vida.actual <= 0.0 or arana.agarrada or arana.pegada:
		return
	var d := (arana.global_position - global_position) * Vector3(1, 0, 1)
	if absf(d.length() - r) > GRUESO or absf(arana.global_position.y - global_position.y) > ALTO:
		return
	_golpe.punto = arana.global_position + Vector3.UP * 0.6
	_golpe.direccion = d.normalized()
	arana.vida.recibir(_golpe)
	if _golpe.resultado != Golpe.Resultado.IGNORADO:
		Impacto.mostrar(get_parent(), _golpe)
	_golpe = null
