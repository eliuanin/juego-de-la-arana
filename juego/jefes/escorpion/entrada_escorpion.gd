extends Node3D
## La entrada del escorpión: en la boca de la cueva la arena tiembla y se hincha, la rompe con las pinzas,
## se queda un momento medio enterrado, trepa afuera del pozo y sale por debajo del portal con la cola a la
## rastra. Afuera la levanta y se alza a amenazar (eso ya es escorpion.gd). Mientras tanto no ataca y los
## cortes le rebotan. Acá están los tiempos y lugares; la arranca Pelea con escorpion.entrar().

const TAMANO: float = preload("res://jefes/escorpion/ataques_escorpion.gd").TAMANO

## El pozo por donde sale, adentro de la cueva, y cuánto mide.
const POZO := Vector3(0, 0, -16.9)
const RADIO := 2.7
## El camino: [segundo, z del cuerpo, cuánto está por encima del piso, grados que mira para arriba]. Va derecho por x = 0.
const CAMINO: Array[Vector4] = [
	Vector4(1.6, -20.9, -6.2, 55), Vector4(1.85, -18.6, -2.6, 55), Vector4(2.8, -18.5, -2.4, 52),  # rompe, y asoma
	Vector4(4.0, -14.0, 0, 0), Vector4(4.4, -14.0, 0, 0),  # trepa
	Vector4(6.8, -3.3, 0, 0), Vector4(7.4, -3.3, 0, 0)]
## Al empezar de nuevo ya se la vio: rompe enseguida y sale de una.
const CAMINO_CORTO: Array[Vector4] = [
	Vector4(0.1, -20.9, -6.2, 55), Vector4(0.3, -18.6, -2.6, 55), Vector4(1.0, -14.0, 0, 0),
	Vector4(2.2, -3.3, 0, 0), Vector4(2.7, -3.3, 0, 0)]
## Dónde empieza lo negro de la cueva: de ahí para atrás no se dibuja, porque atrás está el vidrio.
const FONDO := -18.4
## Desde acá la cola ya no toca el portal al levantarse, y cuánto tarda.
const LEVANTA_COLA := -3.6
const COLA_TARDA := 0.9
## De dónde se desprende la arena de la cueva.
const BOCA := Vector3(0, 5.6, -16.6)
## Si la araña se le cruza la corre de un empujón, sin lastimarla: para el costado, para arriba y para adelante.
const EMPUJON := Vector3(6.0, 7.0, 9.0)

## Los haces de luz que quedan entre la cámara y la cueva lavan lo que hay detrás: se apagan hasta esto.
const HACES: Array[String] = ["HazLampara", "HazLuna1", "HazLuna2", "HazLuna3"]
const HAZ_BAJO := 0.12
const HAZ_NORMAL := 0.2  # la fuerza de haz.gdshader cuando la escena no dice otra

var jefe: CharacterBody3D
var corta := false
var t := 0.0
var _camino: Array[Vector4]
var _bulto: MeshInstance3D      # la arena que se hincha antes de romperse
var _borde: MeshInstance3D      # la que queda alrededor del pozo
var _hueco: MeshInstance3D
var _chorro: CPUParticles3D     # la que salta y le chorrea mientras sale
var _arena: CPUParticles3D
var _hecho := {}
var _haces: Array[MeshInstance3D] = []


func empezar(de: CharacterBody3D, rapida: bool) -> void:
	jefe = de
	corta = rapida
	_camino = CAMINO_CORTO if corta else CAMINO
	top_level = true
	global_transform = Transform3D.IDENTITY
	jefe.rotation.y = 0.0
	_ubicar(_lugar(0.0))
	jefe.modelo.cola_tendida = 1.0
	EstiloComic.cortar_detras(jefe.modelo, FONDO)
	_tapar_sombrero()
	_crear_pozo()
	if corta:
		return
	_arena = _crear_arena(Vector3(3.6, 0.2, 0.3))
	_arena.position = BOCA
	get_tree().set_group("camara_accion", "encuadre", 1.0)
	for nombre: String in HACES:
		var haz := jefe.get_parent().get_node_or_null("Terrario/Luces/" + nombre) as MeshInstance3D
		if haz:
			var m := (haz.mesh as PrimitiveMesh).material.duplicate() as ShaderMaterial
			haz.material_override = m
			_haces.append(haz)


## Un paso. Devuelve si todavía está saliendo.
func pasar(delta: float) -> bool:
	t += delta
	var lugar := _lugar(t)
	var z := lugar.y
	_ubicar(lugar)
	jefe.modelo.cola_tendida = move_toward(jefe.modelo.cola_tendida, 0.0 if z > LEVANTA_COLA else 1.0, delta / COLA_TARDA)
	_tapar_sombrero()
	_mover_arena()
	if not corta:
		_ambientar()
	return t < _camino.back().x


## Lo deja como si nunca hubiera estado en la cueva. La cola la termina de levantar escorpion.gd.
func terminar() -> void:
	EstiloComic.cortar_detras(jefe.modelo, -INF)
	_ubicar(_camino.back())
	_tapar_sombrero()
	_bulto.hide()
	_chorro.emitting = false
	if _arena:
		_arena.emitting = false
	var vuelve := create_tween()  # el pozo se tapa y la luz vuelve de a poco, mientras amenaza
	vuelve.tween_method(_abrir_pozo, 1.0, 0.0, 1.2)
	if _haces.is_empty():
		vuelve.tween_callback(queue_free)
		return
	vuelve.tween_method(_poner_haces, HAZ_BAJO, 1.0, 1.0)
	vuelve.tween_callback(func() -> void:
		for haz in _haces:
			haz.material_override = null)
	vuelve.tween_callback(queue_free)


## Cuánto se ven los haces de luz: 1 es lo normal.
func _poner_haces(cuanto: float) -> void:
	for haz in _haces:
		var suya: Variant = ((haz.mesh as PrimitiveMesh).material as ShaderMaterial).get_shader_parameter("fuerza")
		var normal: float = HAZ_NORMAL if suya == null else suya
		(haz.material_override as ShaderMaterial).set_shader_parameter("fuerza", normal * cuanto)


## En qué punto del camino va: [segundo, z, alto, grados].
func _lugar(cuando: float) -> Vector4:
	if cuando <= _camino[0].x:
		return _camino[0]
	for i in range(1, _camino.size()):
		var a := _camino[i - 1]
		var b := _camino[i]
		if cuando < b.x:
			var s := (cuando - a.x) / (b.x - a.x)
			return a.lerp(b, lerpf(s, smoothstep(0.0, 1.0, s), 0.7))
	return _camino.back()


## Lo hundido y lo inclinado van solo en la malla: así las patas siguen buscando el piso, y se agarran del borde.
func _ubicar(lugar: Vector4) -> void:
	jefe.global_position.z = lugar.y
	var malla := jefe.modelo.get_node("Malla") as Node3D
	malla.position.y = lugar.z / TAMANO
	malla.rotation.x = -deg_to_rad(lugar.w)


## Ya rompió la arena.
func rompio() -> bool:
	return t >= _camino[0].x


## El sombrero es chico y no lleva la pintura con corte: aparece cuando la cabeza pasa el fondo.
func _tapar_sombrero() -> void:
	for pieza: Node3D in [jefe.modelo.sombrero_nodo, jefe.modelo.barbijo]:
		if is_instance_valid(pieza):
			pieza.visible = pieza.global_position.z > FONDO - 0.6


func _mover_arena() -> void:
	var rompe := _camino[0].x
	if not rompio():
		var s := clampf(t / rompe, 0.0, 1.0)
		var late := 1.0 + 0.10 * sin(t * 38.0) * s
		_bulto.scale = Vector3(0.6 + 0.4 * s, maxf(s * s * late, 0.01), 0.6 + 0.4 * s)
		_chorro.emitting = s > 0.35
		return
	_bulto.hide()
	_abrir_pozo(clampf((t - rompe) / 0.12, 0.0, 1.0))
	_chorro.emitting = jefe.modelo.get_node("Malla").position.y < -0.05
	if not _hecho.has("rompe"):
		_hecho["rompe"] = true
		jefe._fuerza._golpear(POZO + Vector3(0, 0, 0.8), 1.25)
		Sonidos.tocar(jefe, "escorpion_pua", 3.0, 0.8)
		Sonidos.tocar(jefe, "escorpion_escarba", 4.0, 0.95)


## 0: tapado. 1: abierto, con la arena amontonada alrededor.
func _abrir_pozo(cuanto: float) -> void:
	for pieza in [_borde, _hueco]:
		pieza.visible = cuanto > 0.0
	_borde.scale = Vector3(1.0, maxf(cuanto, 0.01) * 0.55, 1.0)
	_hueco.scale = Vector3(maxf(cuanto, 0.01), 1.0, maxf(cuanto, 0.01))


func _ambientar() -> void:
	var rompe := _camino[0].x
	var trepa := _camino[2].x
	var camina := _camino[4].x
	# el temblor crece hasta que rompe la arena, y vuelve apenas con cada tranco al salir
	var tiembla := 0.085 * smoothstep(0.0, rompe, t) if t < rompe else (0.04 if t > trepa and t < _camino[3].x else (0.03 if t > camina else 0.0))
	get_tree().call_group("camara_accion", "sacudir", tiembla)
	_poner_haces(lerpf(1.0, HAZ_BAJO, smoothstep(0.0, 0.7, t)))
	_arena.emitting = t > 0.3 and t < trepa
	_una_vez("temblor", 0.15, "escorpion_escarba", 3.0, 0.75)
	_una_vez("temblor2", 0.9, "escorpion_escarba", 5.0, 0.85)
	_una_vez("chasquido", rompe + 0.5, "escorpion_chasquido", 8.0, 0.85)
	_una_vez("chasquido2", rompe + 0.78, "escorpion_chasquido", 8.0, 0.8)
	_una_vez("trepa", trepa, "escorpion_escarba", 3.0, 0.9)
	_una_vez("sale", camina - 0.2, "escorpion_amenaza", 4.0, 0.85)


func _una_vez(que: String, cuando: float, sonido: String, db: float, tono: float) -> void:
	if t >= cuando and not _hecho.has(que):
		_hecho[que] = true
		Sonidos.tocar(jefe, sonido, db, tono)


## El bulto, el hueco y la arena de alrededor.
func _crear_pozo() -> void:
	# la del piso no sirve: en la boca de la cueva tiene pintada la sombra, y parecía una piedra
	var pintura := EstiloComic.pintura(null, Color("c99457"))
	var loma := SphereMesh.new()
	loma.radius = RADIO
	loma.height = 3.0
	loma.radial_segments = 18
	loma.rings = 8
	_bulto = _crear_pieza(loma, pintura)
	EstiloComic.agregar_tinta(_bulto, 0, 2.6, 22.0)
	_bulto.scale.y = 0.01
	var aro := TorusMesh.new()
	aro.inner_radius = RADIO - 0.3
	aro.outer_radius = RADIO + 1.3
	aro.rings = 22
	aro.ring_segments = 8
	_borde = _crear_pieza(aro, pintura)
	EstiloComic.agregar_tinta(_borde, 0, 2.6, 22.0)
	var disco := CylinderMesh.new()
	disco.top_radius = RADIO
	disco.bottom_radius = RADIO
	disco.height = 0.02
	disco.radial_segments = 22
	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.albedo_color = Color("1c100c")
	_hueco = _crear_pieza(disco, negro)
	_hueco.position.y = 0.08
	_borde.hide()
	_hueco.hide()
	_chorro = _crear_arena(Vector3(RADIO * 0.8, 0.1, RADIO * 0.6))
	_chorro.position = POZO + Vector3.UP * 0.3
	_chorro.direction = Vector3.UP
	_chorro.spread = 40.0
	_chorro.initial_velocity_min = 2.5
	_chorro.initial_velocity_max = 6.0


func _crear_pieza(malla: Mesh, pintura: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = pintura
	m.position = POZO
	add_child(m)
	return m


## Arena y piedritas sueltas que caen.
func _crear_arena(ancho: Vector3) -> CPUParticles3D:
	var grano := BoxMesh.new()
	grano.size = Vector3.ONE * 0.13
	var color := StandardMaterial3D.new()
	color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	color.albedo_color = Color("a5884f")
	grano.material = color
	var p := CPUParticles3D.new()
	p.mesh = grano
	p.amount = 60
	p.lifetime = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ancho
	p.direction = Vector3.DOWN
	p.spread = 15.0
	p.initial_velocity_max = 1.0
	p.gravity = Vector3.DOWN * 11.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.5
	p.emitting = false
	add_child(p)
	return p
