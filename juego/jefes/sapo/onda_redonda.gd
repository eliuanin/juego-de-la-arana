class_name OndaRedonda
extends Node3D
## La onda fuerte que sale de abajo del sapo cuando cae de un salto. Se abre por el piso y trepa las
## paredes y el techo.
## Le pega a la araña si la agarra apoyada en algo, sea el piso, un saliente o una pared.
## En el aire no la toca: se salta, se esquiva con el dash o se desvía. Pegada a la pared, hay que soltarse.
## Lo que se le cruza la corta: atrás de una piedra, un farol o un tronco no llega, y en el piso y las paredes
## queda la sombra de esa cosa, como si el sapo fuera una lámpara. Ahí la araña está a cubierto.

const CRESTA := preload("res://jefes/sapo/onda_cresta.gdshader")
const PARED := preload("res://jefes/sapo/onda_pared.gdshader")
const VELOCIDAD := 14.0
const DESDE := 4.5
const ANCHO := 1.2
const LADOS := 192
## Lo que la corta: los estorbos (piedras, faroles, torii) y lo que hay para trepar. El terrario no.
const CAPAS_TAPAN := 8 | 16
## Cuántas direcciones mira al salir, para saber hasta dónde llega por cada una: alrededor y hacia arriba.
const SOMBRA_GIROS := 256
const SOMBRA_ALTURAS := 32
const FILAS_POR_CUADRO := 2

var dano := 18.0
var fuerza := 1.6
var alto := 1.6
var color := Color("e39a35")
var autor: Node3D
var radio := DESDE
var velocidad := VELOCIDAD
## La del doble tamborazo: saltada a último momento, lo deja abierto (sapo.gd).
var llave := false
## La araña ya desvió la caída que la hizo: a ella no le pega.
var perdona := false

var _paso := false       # ya cruzó a la araña: no le vuelve a pegar
var _hasta := 0.0
var _materiales: Array[ShaderMaterial] = []
var _sombra: ImageTexture   # hasta dónde llega por cada dirección
var _mapa: Image
var _filas := 0             # cuántas filas del mapa ya miró


func _ready() -> void:
	var terrario := get_tree().get_first_node_in_group("terrario") as Terrario
	var zona := AABB(terrario.global_position + Terrario.INTERIOR.position, Terrario.INTERIOR.size)
	for i in 8:
		_hasta = maxf(_hasta, zona.get_endpoint(i).distance_to(global_position) + ANCHO * 2.5)
	_armar_sombra()
	_cresta(zona)
	for eje in 3:
		for lado in 2:
			_cara(zona, eje, lado == 1)
	_pintar()


func _physics_process(delta: float) -> void:
	if _filas < SOMBRA_ALTURAS:
		_mirar_filas(FILAS_POR_CUADRO)
	radio += velocidad * delta
	_pintar()
	if not _paso and not perdona:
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
		if autor is Sapo and not arana.pegada and not _tapada(arana) and Respuesta.acierta(arana, Respuesta.Cual.SALTAR, Vector3.ZERO, 0.0, 0.0):
			(autor as Sapo).al_ser_saltada(self, arana)
	elif radio + ANCHO / 2.0 >= lejos and (arana.pegada or not arana.en_aire) and not _tapada(arana):
		_paso = true
		var golpe := Golpe.new(dano, fuerza, autor)
		golpe.direccion = (arana.global_position - global_position).normalized()
		golpe.punto = arana.global_position + Vector3.UP * 0.6
		arana.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)


## Si algo se interpone entre el centro y la araña. Mientras la onda pasa, puede salir de atrás y que le pegue.
func _tapada(arana: Arana) -> bool:
	var cuerpo := arana.global_position + Vector3.UP * 0.5
	var r := get_world_3d().direct_space_state.intersect_ray(_rayo(global_position, cuerpo))
	return not r.is_empty() and (r.position as Vector3).distance_to(global_position) < cuerpo.distance_to(global_position) - 0.3


func _rayo(desde: Vector3, hasta: Vector3) -> PhysicsRayQueryParameters3D:
	var q := PhysicsRayQueryParameters3D.create(desde, hasta, CAPAS_TAPAN)
	if autor is CollisionObject3D:
		q.exclude = [(autor as CollisionObject3D).get_rid()]
	return q


## Un mapa de hasta dónde llega la onda por cada dirección, para que los shaders no la dibujen atrás de nada.
## Columnas: alrededor (el ángulo en el piso). Filas: hacia arriba (la altura de la dirección, de 0 a 1).
## Cada punto guarda la distancia en dos bytes, como parte de _hasta; 1 = no hay nada.
## Las filas de abajo (el piso) salen enseguida; las de arriba de a poco, antes de que la onda llegue a las paredes,
## así caer del salto no traba la web.
func _armar_sombra() -> void:
	var datos := PackedByteArray()
	datos.resize(SOMBRA_GIROS * SOMBRA_ALTURAS * 2)
	datos.fill(255)
	_mapa = Image.create_from_data(SOMBRA_GIROS, SOMBRA_ALTURAS, false, Image.FORMAT_RG8, datos)
	_sombra = ImageTexture.create_from_image(_mapa)
	_mirar_filas(FILAS_POR_CUADRO)


func _mirar_filas(cuantas: int) -> void:
	var espacio := get_world_3d().direct_space_state
	for fila in range(_filas, mini(_filas + cuantas, SOMBRA_ALTURAS)):
		var y := (fila + 0.5) / SOMBRA_ALTURAS
		var plano := sqrt(1.0 - y * y)
		for columna in SOMBRA_GIROS:
			var a := TAU * (columna + 0.5) / SOMBRA_GIROS
			var dir := Vector3(cos(a) * plano, y, sin(a) * plano)
			var r := espacio.intersect_ray(_rayo(global_position, global_position + dir * _hasta))
			if r.is_empty():
				continue
			var parte: float = (r.position as Vector3).distance_to(global_position) / _hasta
			var n := roundi(clampf(parte, 0.0, 1.0) * 65535.0)
			_mapa.set_pixel(columna, fila, Color8(n >> 8, n & 255, 0))
	_filas = mini(_filas + cuantas, SOMBRA_ALTURAS)
	_sombra.update(_mapa)


func _pintar() -> void:
	for m in _materiales:
		m.set_shader_parameter("radio", radio)


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("ancho", ANCHO)
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("centro", global_position)
	m.set_shader_parameter("sombra", _sombra)
	m.set_shader_parameter("hasta", _hasta)
	_materiales.append(m)
	return m


func _malla(malla: Mesh, material: Material) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.material_override = material
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return nodo


## Un aro con perfil de ola: sube por el lomo, hace el rulo hacia afuera y vuelve por la panza. UV: adentro-afuera y alto;
## UV2.x: el recorrido, de 0 en el pie de atrás a 1 en el de adelante.
func _cresta(zona: AABB) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perfil := [Vector2(-0.35, 0.0), Vector2(0.05, 0.22), Vector2(0.32, 0.62), Vector2(0.58, 0.94), Vector2(0.84, 1.0), Vector2(1.06, 0.82),
		Vector2(0.86, 0.80), Vector2(0.72, 0.52), Vector2(0.78, 0.22), Vector2(1.0, 0.0)]
	for i in LADOS:
		for k in perfil.size() - 1:
			for v: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				st.set_uv(perfil[v[1]])
				st.set_uv2(Vector2(v[1] / float(perfil.size() - 1), 0.0))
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
	var nodo := _malla(plano, m)
	var lugar := zona.get_center()
	lugar[eje] = zona.end[eje] - 0.04 if final else zona.position[eje] + 0.04
	nodo.global_position = lugar
