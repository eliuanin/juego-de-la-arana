class_name OjosCapucha
extends Node3D
## Los dos ojos falsos del lomo de la capucha, en la fase 2: un aro de cobre con el centro oscuro. Van pegados al cuello.

const VERTEBRA := 4

var _ojos: Array[MeshInstance3D] = []


func _ready() -> void:
	for capa: Array in [[0.62, Color("d97c41"), 0.0], [0.40, Color("12201f"), 0.03]]:
		for lado: float in [-1.0, 1.0]:
			var disco := CylinderMesh.new()
			disco.top_radius = capa[0]
			disco.bottom_radius = capa[0]
			disco.height = 0.05
			disco.radial_segments = 20
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = capa[1]
			disco.material = m
			var ojo := MeshInstance3D.new()
			ojo.mesh = disco
			ojo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ojo.set_meta("lugar", Vector2(lado, capa[2]))
			add_child(ojo)
			_ojos.append(ojo)


func pasar(cuerpo: CuerpoSerpiente, abierta: float) -> void:
	visible = abierta > 0.15
	var x := cuerpo.vertebras[VERTEBRA]
	var r := cuerpo.radios[VERTEBRA]
	for ojo in _ojos:
		var l: Vector2 = ojo.get_meta("lugar")
		var gira := x.basis * Basis(Vector3.BACK, -l.x * 0.30)
		ojo.transform = Transform3D(gira.scaled_local(Vector3(1, 1, 1.35) * maxf(abierta, 0.05)),
				x.origin + x.basis.x * l.x * r * 1.25 * abierta + x.basis.y * (r * (0.70 + 0.02 * abierta) + l.y))
