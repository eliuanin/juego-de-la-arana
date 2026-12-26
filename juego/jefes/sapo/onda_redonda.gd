class_name OndaRedonda
extends Node3D
## La onda fuerte que sale de abajo del sapo cuando cae de un salto. Se abre por el piso y trepa las
## paredes y el techo.
## Le pega a la araña si la agarra apoyada en algo, sea el piso, un saliente o una pared.
## En el aire no la toca: se salta, se esquiva con el dash o se desvía. Pegada a la pared la alcanza igual: se desvía, se esquiva con el dash o hay que soltarse.
## Lo que se le cruza la corta: atrás de una piedra, un farol o un tronco no llega, y en el piso y las paredes
## queda la sombra de esa cosa, como si el sapo fuera una lámpara. Ahí la araña está a cubierto.

const CRESTA := preload("res://jefes/sapo/onda_cresta.gdshader")
const ESPUMA := preload("res://jefes/sapo/onda_espuma.gdshader")
const PARED := preload("res://jefes/sapo/onda_pared.gdshader")
const VELOCIDAD := 14.0
const DESDE := 4.5
const ANCHO := 1.2
const LADOS := 192
## El perfil de la ola, de atrás hacia adelante: a lo ancho (en ANCHOS) y a lo alto. Y en cuántos puntos se parte.
const PERFIL: Array[Vector2] = [Vector2(-1.7, 0.0), Vector2(-1.1, 0.10), Vector2(-0.55, 0.34), Vector2(-0.05, 0.68), Vector2(0.36, 0.93),
	Vector2(0.70, 1.0), Vector2(0.96, 0.90), Vector2(1.08, 0.70), Vector2(0.92, 0.70), Vector2(0.76, 0.56), Vector2(0.70, 0.30), Vector2(0.88, 0.0)]
const FILAS := 26
const BOLAS := 420
const GOTAS := 70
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
static var _mallas := {}
var _materiales: Array[ShaderMaterial] = []
var _sombra: ImageTexture   # hasta dónde llega por cada dirección
var _mapa: Image
var _gotas: CPUParticles3D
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
	_gotas.emission_ring_radius = radio + ANCHO * 0.5
	_gotas.emission_ring_inner_radius = radio - ANCHO * 0.3


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("ancho", ANCHO)
	m.set_shader_parameter("centro", global_position)
	m.set_shader_parameter("sombra", _sombra)
	m.set_shader_parameter("hasta", _hasta)
	# el agua va del color de la onda: más oscura en el fondo, más clara en lo fino
	m.set_shader_parameter("hondo", color.darkened(0.62).lerp(Color("5a1408"), 0.45))
	m.set_shader_parameter("medio", color.darkened(0.22).lerp(Color("b8420c"), 0.35))
	m.set_shader_parameter("claro", color.lerp(Color("ff8a1c"), 0.4))
	_materiales.append(m)
	return m


func _malla(malla: Mesh, material: Material) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.material_override = material
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return nodo


## El aro de agua, la espuma que lleva encima y las gotas que va soltando.
func _cresta(zona: AABB) -> void:
	for shader: Shader in [CRESTA, ESPUMA]:
		var m := _material(shader)
		m.set_shader_parameter("alto", alto)
		m.set_shader_parameter("minimo", zona.position - Vector3.ONE * 0.05)
		m.set_shader_parameter("maximo", zona.end)
		var nodo := _malla(_aro() if shader == CRESTA else _bolas(), m)
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		nodo.custom_aabb = AABB(Vector3(-120, -1, -120), Vector3(240, 5, 240))  # el tamaño real lo pone el shader
	_gotas = AguaTambor.gotas(true)
	_gotas.position = Vector3.UP * alto * 0.8
	_gotas.amount = GOTAS
	_gotas.lifetime = 0.55
	_gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_gotas.emission_ring_axis = Vector3.UP
	_gotas.emission_ring_height = 0.3
	_gotas.direction = Vector3.UP
	_gotas.spread = 40.0
	_gotas.initial_velocity_min = 2.5
	_gotas.initial_velocity_max = 3.5 + 2.0 * alto
	_gotas.scale_amount_min = 0.06
	_gotas.scale_amount_max = 0.17
	add_child(_gotas)
	_gotas.emitting = true


## El perfil dado vuelta alrededor del centro: el lomo sube despacio de atrás, hace el rulo y vuelve por la panza.
## UV: el perfil. UV2: el recorrido y la vuelta. La normal va en (hacia afuera, arriba).
static func _aro() -> ArrayMesh:
	if _mallas.has("aro"):
		return _mallas.aro
	var curva := Curve2D.new()
	for i in PERFIL.size():
		var tira: Vector2 = (PERFIL[mini(i + 1, PERFIL.size() - 1)] - PERFIL[maxi(i - 1, 0)]) / 6.0
		curva.add_point(PERFIL[i], -tira, tira)
	var filas := PackedVector2Array()
	for k in FILAS:
		filas.append(curva.sample_baked(curva.get_baked_length() * k / (FILAS - 1.0), true))
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var orden := PackedInt32Array()
	for i in LADOS + 1:
		for k in FILAS:
			var t := (filas[mini(k + 1, FILAS - 1)] - filas[maxi(k - 1, 0)]).normalized()
			puntos.append(Vector3.RIGHT)
			normales.append(Vector3(-t.y, t.x, 0.0))
			uv.append(filas[k])
			uv2.append(Vector2(k / (FILAS - 1.0), TAU * i / LADOS))
			if i < LADOS and k < FILAS - 1:
				var a := i * FILAS + k
				orden.append_array([a, a + FILAS + 1, a + FILAS, a, a + 1, a + FILAS + 1])
	_mallas.aro = _armar(puntos, normales, uv, uv2, orden)
	return _mallas.aro


## Todas las bolas de espuma en una malla: apretadas sobre el rulo, algunas en el lomo y otras al pie.
static func _bolas() -> ArrayMesh:
	if _mallas.has("bolas"):
		return _mallas.bolas
	var azar := RandomNumberGenerator.new()
	azar.seed = 9
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 8
	bola.rings = 4
	var una := bola.get_mesh_arrays()
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var orden := PackedInt32Array()
	for i in BOLAS:
		var lugar := Vector2(azar.randf_range(0.72, 1.04), 0.0)
		lugar.y = 1.0 - absf(lugar.x - 0.72) * 0.75
		var tam := azar.randf_range(0.05, 0.15)
		if i % 5 == 3:  # en el lomo
			lugar = Vector2(azar.randf_range(0.10, 0.60), 0.0)
			lugar.y = 0.62 + 0.62 * lugar.x
			tam *= 0.6
		elif i % 5 == 4:  # al pie
			lugar = Vector2(azar.randf_range(0.78, 1.05), 0.03)
			tam *= 0.8
		var a := TAU * (i + azar.randf_range(-0.8, 0.8)) / BOLAS
		var desde := puntos.size()
		puntos.append_array(una[Mesh.ARRAY_VERTEX])
		normales.append_array(una[Mesh.ARRAY_NORMAL])
		for v in una[Mesh.ARRAY_VERTEX].size():
			uv.append(lugar)
			uv2.append(Vector2(a, tam))
		for v: int in una[Mesh.ARRAY_INDEX]:
			orden.append(desde + v)
	_mallas.bolas = _armar(puntos, normales, uv, uv2, orden)
	return _mallas.bolas


static func _armar(puntos: PackedVector3Array, normales: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, orden: PackedInt32Array) -> ArrayMesh:
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_NORMAL] = normales
	datos[Mesh.ARRAY_TEX_UV] = uv
	datos[Mesh.ARRAY_TEX_UV2] = uv2
	datos[Mesh.ARRAY_INDEX] = orden
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return m


## Una cara del terrario, apenas adentro, donde se ve la franja.
func _cara(zona: AABB, eje: int, final: bool) -> void:
	var medida := zona.size
	medida[eje] = 0.0
	var plano := BoxMesh.new()
	plano.size = medida
	var m := _material(PARED)
	m.set_shader_parameter("piso", eje == 1 and not final)
	var nodo := _malla(plano, m)
	var lugar := zona.get_center()
	lugar[eje] = zona.end[eje] - 0.04 if final else zona.position[eje] + 0.04
	nodo.global_position = lugar
