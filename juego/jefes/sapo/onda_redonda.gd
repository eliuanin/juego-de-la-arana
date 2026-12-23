class_name OndaRedonda
extends Node3D
## La onda fuerte que sale de abajo del sapo cuando cae de un salto. Se abre por el piso y trepa las
## paredes y el techo.
## Le pega a la araña si la agarra apoyada en algo, sea el piso, un saliente o una pared.
## En el aire no la toca: se salta, se esquiva con el dash o se desvía. Pegada a la pared, hay que soltarse.

const CRESTA := preload("res://jefes/sapo/onda_cresta.gdshader")
const PARED := preload("res://jefes/sapo/onda_pared.gdshader")
const VELOCIDAD := 14.0
const DESDE := 4.5
const ANCHO := 1.2
const LADOS := 128

var dano := 18.0
var fuerza := 1.6
var alto := 1.6
var color := Color("e39a35")
var autor: Node3D
var radio := DESDE

var _paso := false       # ya cruzó a la araña: no le vuelve a pegar
var _hasta := 0.0
var _materiales: Array[ShaderMaterial] = []


func _ready() -> void:
	var terrario := get_tree().get_first_node_in_group("terrario") as Terrario
	var zona := AABB(terrario.global_position + Terrario.INTERIOR.position, Terrario.INTERIOR.size)
	for i in 8:
		_hasta = maxf(_hasta, zona.get_endpoint(i).distance_to(global_position) + ANCHO * 2.5)
	_cresta(zona)
	for eje in 3:
		for lado in 2:
			_cara(zona, eje, lado == 1)
	_pintar()


func _physics_process(delta: float) -> void:
	radio += VELOCIDAD * delta
	_pintar()
	if not _paso:
		_buscar()
	if radio > _hasta:
		queue_free()


func _buscar() -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not arana:
		return
	var lejos := arana.global_position.distance_to(global_position)
	if radio - ANCHO / 2.0 > lejos:
		_paso = true
	elif radio + ANCHO / 2.0 >= lejos and (arana.pegada or not arana.en_aire):
		_paso = true
		var golpe := Golpe.new(dano, fuerza, autor)
		golpe.direccion = (arana.global_position - global_position).normalized()
		golpe.punto = arana.global_position + Vector3.UP * 0.6
		arana.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)


func _pintar() -> void:
	for m in _materiales:
		m.set_shader_parameter("radio", radio)


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("ancho", ANCHO)
	m.set_shader_parameter("color", color)
	_materiales.append(m)
	return m


func _malla(malla: Mesh, material: Material) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.material_override = material
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return nodo


## Un aro con perfil de ola: sube despacio desde adentro y cae de golpe afuera.
func _cresta(zona: AABB) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perfil := [Vector2(0.0, 0.0), Vector2(0.75, 1.0), Vector2(1.0, 0.0)]
	for i in LADOS:
		for k in 2:
			for v: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				st.set_uv(perfil[v[1]])
				st.add_vertex(Vector3.RIGHT.rotated(Vector3.UP, TAU * v[0] / LADOS))
	var m := _material(CRESTA)
	m.set_shader_parameter("alto", alto)
	m.set_shader_parameter("minimo", zona.position - Vector3.ONE * 0.05)
	m.set_shader_parameter("maximo", zona.end)
	var nodo := _malla(st.commit(), m)
	nodo.custom_aabb = AABB(Vector3(-120, -1, -120), Vector3(240, 4, 240))  # el tamaño real lo pone el shader


## Una cara del terrario, apenas adentro, donde se ve la franja.
func _cara(zona: AABB, eje: int, final: bool) -> void:
	var medida := zona.size
	medida[eje] = 0.0
	var plano := BoxMesh.new()
	plano.size = medida
	var m := _material(PARED)
	m.set_shader_parameter("centro", global_position)
	var nodo := _malla(plano, m)
	var lugar := zona.get_center()
	lugar[eje] = zona.end[eje] - 0.04 if final else zona.position[eje] + 0.04
	nodo.global_position = lugar
