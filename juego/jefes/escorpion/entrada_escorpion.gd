extends Node3D
## La entrada del escorpión: la boca de la cueva tiembla, se le prenden los ojos en lo negro, asoma las
## pinzas, se queda mirando, y sale agachado por debajo del portal con la cola a la rastra. Afuera la
## levanta y se alza a amenazar (eso ya es escorpion.gd). Mientras tanto no ataca y los cortes le rebotan.
## Acá están los tiempos y lugares; la arranca Pelea con escorpion.entrar().

const TAMANO: float = preload("res://jefes/escorpion/ataques_escorpion.gd").TAMANO

## El camino: [segundo, z del cuerpo]. Va derecho hacia adelante por x = 0.
const CAMINO: Array[Vector2] = [Vector2(1.7, -24.6), Vector2(3.1, -19.6), Vector2(3.9, -19.6), Vector2(6.8, -3.3), Vector2(7.4, -3.3)]
## Al empezar de nuevo ya se la vio: sale enseguida y de una.
const CAMINO_CORTO: Array[Vector2] = [Vector2(0.0, -20.5), Vector2(1.8, -3.3), Vector2(2.3, -3.3)]
## Dónde empieza lo negro de la cueva: de ahí para atrás no se dibuja, porque atrás está el vidrio.
const FONDO := -18.4
## Desde acá la cola ya no toca el portal al levantarse, y cuánto tarda.
const LEVANTA_COLA := -3.6
const COLA_TARDA := 0.9
const OJOS_PRENDEN := 0.75
## Por dónde caen los ojos en lo negro, y de dónde se desprende la arena.
const OJOS := Vector3(0.75, 2.6, -18.2)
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
var _camino: Array[Vector2]
var _ojos: Array[MeshInstance3D] = []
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
	jefe.global_position = Vector3(0, 0, _camino[0].y)
	jefe.modelo.cola_tendida = 1.0
	EstiloComic.cortar_detras(jefe.modelo, FONDO)
	_tapar_sombrero()
	if corta:
		return
	for lado: float in [-1.0, 1.0]:
		_ojos.append(_crear_ojo(lado))
	_arena = _crear_arena()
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
	var z := _lugar(t)
	jefe.global_position.z = z
	jefe.modelo.cola_tendida = move_toward(jefe.modelo.cola_tendida, 0.0 if z > LEVANTA_COLA else 1.0, delta / COLA_TARDA)
	_tapar_sombrero()
	if not corta:
		_ambientar(z)
	return t < _camino.back().x


## Lo deja como si nunca hubiera estado en la cueva. La cola la termina de levantar escorpion.gd.
func terminar() -> void:
	EstiloComic.cortar_detras(jefe.modelo, -INF)
	jefe.global_position.z = maxf(jefe.global_position.z, _camino.back().y)
	_tapar_sombrero()
	for ojo in _ojos:
		ojo.hide()
	if _arena:
		_arena.emitting = false
	if _haces.is_empty():
		queue_free()
		return
	var vuelve := create_tween()  # la luz vuelve de a poco, mientras amenaza
	vuelve.tween_interval(1.2)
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


func _lugar(cuando: float) -> float:
	for i in range(1, _camino.size()):
		var a := _camino[i - 1]
		var b := _camino[i]
		if cuando < b.x:
			var s := clampf((cuando - a.x) / (b.x - a.x), 0.0, 1.0)
			return lerpf(a.y, b.y, lerpf(s, smoothstep(0.0, 1.0, s), 0.7))
	return _camino.back().y


## El sombrero es chico y no lleva la pintura con corte: aparece cuando la cabeza pasa el fondo.
func _tapar_sombrero() -> void:
	var se_ve := jefe.global_position.z + 0.6 * TAMANO > FONDO
	for pieza: Node3D in [jefe.modelo.sombrero_nodo, jefe.modelo.barbijo]:
		if is_instance_valid(pieza):
			pieza.visible = se_ve


func _ambientar(z: float) -> void:
	var asoma := _camino[0].x
	var mira := _camino[2].x
	# el temblor crece hasta que asoma, y vuelve con cada tranco al salir
	var tiembla := 0.075 * smoothstep(0.0, asoma, t) if t < asoma + 0.5 else (0.03 if t > mira else 0.0)
	get_tree().call_group("camara_accion", "sacudir", tiembla)
	_poner_haces(lerpf(1.0, HAZ_BAJO, smoothstep(0.0, 0.7, t)))
	_arena.emitting = t > 0.3 and t < mira + 0.8
	var prende := smoothstep(OJOS_PRENDEN, OJOS_PRENDEN + 0.12, t)
	if t > OJOS_PRENDEN + 0.45 and t < OJOS_PRENDEN + 0.57:  # parpadea
		prende = 0.1
	for ojo in _ojos:
		ojo.visible = prende > 0.0 and z + 1.6 * TAMANO < FONDO
		ojo.scale = Vector3(1.0, maxf(prende, 0.01), 1.0)
	_una_vez("temblor", 0.15, "escorpion_escarba", 3.0, 0.55)
	_una_vez("ojos", OJOS_PRENDEN, "escorpion_amenaza", 2.0, 0.6)
	_una_vez("temblor2", 1.1, "escorpion_escarba", 5.0, 0.65)
	_una_vez("pinzas", asoma + 0.75, "escorpion_pua", 0.0, 0.6)
	_una_vez("chasquido", _camino[1].x + 0.1, "escorpion_chasquido", 5.0, 0.85)
	_una_vez("chasquido2", _camino[1].x + 0.38, "escorpion_chasquido", 5.0, 0.85)
	_una_vez("sale", mira, "escorpion_amenaza", 3.0, 0.75)


func _una_vez(que: String, cuando: float, sonido: String, db: float, tono: float) -> void:
	if t >= cuando and not _hecho.has(que):
		_hecho[que] = true
		Sonidos.tocar(jefe, sonido, db, tono)


func _crear_ojo(lado: float) -> MeshInstance3D:
	var bola := SphereMesh.new()
	bola.radius = 0.34
	bola.height = 0.34
	bola.radial_segments = 10
	bola.rings = 5
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color("ff7a2b")
	bola.material = luz
	var ojo := MeshInstance3D.new()
	ojo.mesh = bola
	ojo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ojo.hide()
	var ceja := Node3D.new()  # inclinados hacia el medio: enojado
	ceja.position = OJOS * Vector3(lado, 1, 1)
	ceja.rotation.z = lado * 0.4
	ceja.add_child(ojo)
	add_child(ceja)
	return ojo


## Arena y piedritas que se desprenden del borde de la cueva.
func _crear_arena() -> CPUParticles3D:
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
	p.emission_box_extents = Vector3(3.6, 0.2, 0.3)
	p.direction = Vector3.DOWN
	p.spread = 15.0
	p.initial_velocity_max = 1.0
	p.gravity = Vector3.DOWN * 11.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.5
	p.position = BOCA
	p.emitting = false
	add_child(p)
	return p
