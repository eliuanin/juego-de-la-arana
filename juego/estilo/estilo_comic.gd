class_name EstiloComic
## Convierte mallas importadas al estilo del juego: pintura plana y borde de tinta.

const COMIC := preload("res://estilo/comic.gdshader")
const TINTA := preload("res://estilo/tinta.gdshader")
const COMIC_PIEDRA := preload("res://estilo/comic_piedra.gdshader")
const COMIC_CORTE := preload("res://estilo/comic_corte.gdshader")
const COMIC_CAMUFLA := preload("res://estilo/comic_camufla.gdshader")
const TINTA_CAMUFLA := preload("res://estilo/tinta_camufla.gdshader")
const TINTA_CORTE := preload("res://estilo/tinta_corte.gdshader")


static func pintura(textura: Texture2D, color := Color.WHITE, brillo := 0.0, corte := 0.95) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = COMIC
	if textura:
		m.set_shader_parameter("pintura", textura)
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("brillo", brillo)
	m.set_shader_parameter("brillo_corte", corte)
	return m


static func agregar_tinta(malla: MeshInstance3D, superficie: int, grosor: float, distancia_ref: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = TINTA
	m.set_shader_parameter("grosor", grosor)
	m.set_shader_parameter("distancia_ref", distancia_ref)
	var borde := MeshInstance3D.new()
	borde.name = "tinta_%d" % superficie
	borde.mesh = _soldar(malla.mesh.surface_get_arrays(superficie))
	borde.material_override = m
	borde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.add_child(borde)


## Une los vértices repetidos y promedia sus normales, para que el borde no se corte en las aristas.
static func _soldar(datos: Array) -> ArrayMesh:
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	var vistos := {}
	var nuevos := PackedVector3Array()
	var normales := PackedVector3Array()
	var tris := PackedInt32Array()
	for i in indices:
		var clave := Vector3i((puntos[i] * 1000.0).round())
		if not vistos.has(clave):
			vistos[clave] = nuevos.size()
			nuevos.append(puntos[i])
			normales.append(Vector3.ZERO)
		tris.append(vistos[clave])
	for t in range(0, tris.size(), 3):
		var a := nuevos[tris[t]]
		# Godot ordena los triángulos en sentido horario
		var n := (nuevos[tris[t + 2]] - a).cross(nuevos[tris[t + 1]] - a)
		for k in 3:
			normales[tris[t + k]] += n
	for i in normales.size():
		normales[i] = normales[i].normalized()
	var salida := []
	salida.resize(Mesh.ARRAY_MAX)
	salida[Mesh.ARRAY_VERTEX] = nuevos
	salida[Mesh.ARRAY_NORMAL] = normales
	salida[Mesh.ARRAY_INDEX] = tris
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, salida)
	return malla


## Borde para mallas con huesos: usa la misma malla, así se deforma igual.
static func agregar_tinta_animada(malla: MeshInstance3D, grosor: float, distancia_ref: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = TINTA
	m.set_shader_parameter("grosor", grosor)
	m.set_shader_parameter("distancia_ref", distancia_ref)
	var borde := MeshInstance3D.new()
	borde.name = malla.name + "_tinta"
	borde.mesh = malla.mesh
	borde.skin = malla.skin
	borde.material_override = m
	borde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.get_parent().add_child(borde)
	borde.skeleton = malla.skeleton


## Deja de dibujar lo que un personaje tiene detrás de ese z del mundo, para que salga de una pared sin que
## se lo vea del otro lado. Con -INF vuelve a dibujarse entero.
static func cortar_detras(raiz: Node, z: float) -> void:
	var entero := z == -INF
	for malla: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := malla.material_override as ShaderMaterial
		if not m:
			continue
		if m.shader in [COMIC, COMIC_CORTE]:
			m.shader = COMIC if entero else COMIC_CORTE
		elif m.shader in [TINTA, TINTA_CORTE]:
			m.shader = TINTA if entero else TINTA_CORTE
		else:
			continue
		if not entero:
			m.set_shader_parameter("corte_z", z)
