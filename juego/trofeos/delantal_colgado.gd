extends Colgado
## El delantal bordado que Kuroyama se arranca al entrar, colgado de su marco, atrás del cinto y el abanico. Es el mismo de su
## modelo, casi sin la forma de la panza. El origen es la vara de arriba.

const TAMANO := 1.32
## De la vara al borde de la tela, y las sogas que la sostienen.
const CUELGA := 0.34
const SOGAS := [-2.05, -1.03, 0.0, 1.03, 2.05]


func _jefe() -> String:
	return "kuroyama"


func _modelo() -> Node3D:
	var todo := Node3D.new()
	var tela := AbanicoArana.pieza("delantal")
	tela.scale = Vector3.ONE * TAMANO
	tela.position.y = -CUELGA
	todo.add_child(tela)
	var soga := EstiloComic.pintura(null, Color("d8bd7c"))
	for x: float in SOGAS:
		var aro := TorusMesh.new()
		aro.inner_radius = 0.20
		aro.outer_radius = 0.28
		aro.rings = 18
		aro.ring_segments = 8
		var m := MeshInstance3D.new()
		m.mesh = aro
		m.material_override = soga
		m.rotation.z = PI / 2.0
		m.scale = Vector3(1.55, 1.0, 1.0)
		m.position = Vector3(x, -0.14, 0)
		EstiloComic.agregar_tinta(m, 0, 1.4, 9.0)
		todo.add_child(m)
	return todo
