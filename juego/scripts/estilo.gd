class_name Estilo
## Materiales de historieta para cualquier modelo del juego.

const COMIC := preload("res://shaders/comic.gdshader")
const TINTA := preload("res://shaders/tinta.gdshader")

## material -> [brillo, corte del brillo, grosor de la tinta]
const RECETAS := {
	"pelo": [0.0, 0.98, 3.1], "tela": [0.0, 0.98, 2.6], "ojos": [0.95, 0.955, 2.4],
	"acero": [0.45, 0.90, 3.0], "metal": [0.4, 0.972, 1.9], "brillo": [0.9, 0.95, 2.6],
	"madera": [0.0, 1.1, 2.6], "laton": [0.35, 0.95, 2.1],
}


static func comic(nombre: String, pintura: Texture2D, contraluz := 0.0) -> ShaderMaterial:
	var r: Array = RECETAS.get(nombre, [0.0, 1.1, 0.0])
	var m := ShaderMaterial.new()
	m.shader = COMIC
	m.set_shader_parameter("pintura", pintura)
	m.set_shader_parameter("brillo", r[0])
	m.set_shader_parameter("corte_brillo", r[1])
	m.set_shader_parameter("contraluz", contraluz)
	return m


static func tinta(grosor: float, referencia: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TINTA
	m.set_shader_parameter("grosor", grosor)
	m.set_shader_parameter("referencia", referencia)
	return m


## Copia una superficie de caras planas con las normales suavizadas, para que el borde no se abra en las esquinas.
static func malla_para_tinta(malla: Mesh, superficie: int) -> ArrayMesh:
	var a := malla.surface_get_arrays(superficie)
	var puntos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var unicos := {}
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ind := PackedInt32Array()
	for i in indices:
		var clave := Vector3i((puntos[i] * 1000.0).round())
		if not unicos.has(clave):
			unicos[clave] = v.size()
			v.append(puntos[i])
			n.append(Vector3.ZERO)
		ind.append(unicos[clave])
	for t in range(0, ind.size(), 3):
		# en Godot el frente de la cara va en sentido horario
		var normal := (v[ind[t + 2]] - v[ind[t]]).cross(v[ind[t + 1]] - v[ind[t]])
		for j in 3:
			n[ind[t + j]] += normal
	for i in n.size():
		n[i] = n[i].normalized()
	var salida := []
	salida.resize(Mesh.ARRAY_MAX)
	salida[Mesh.ARRAY_VERTEX] = v
	salida[Mesh.ARRAY_NORMAL] = n
	salida[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, salida)
	return m
