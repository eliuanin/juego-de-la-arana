extends Node3D
## El cuerpo que se ve: viste el .glb, reproduce sus animaciones y apoya las patas.
## No sabe nada de pelear. Para cambiar el aspecto se reemplaza escorpion.glb:
## mientras tenga los mismos huesos y animaciones, no hay que tocar escorpion.gd.

const TAMANO: float = preload("res://jefes/escorpion/ataques_escorpion.gd").TAMANO

const TINTA := {"quitina": 3.1, "tela": 2.6, "ojos": 2.4, "acero": 3.0, "filo": 2.4, "brillo": 2.6}
const BRILLO := {"ojos": Vector2(0.95, 0.955), "acero": Vector2(0.45, 0.90), "filo": Vector2(0.45, 0.90), "brillo": Vector2(0.5, 0.95)}
const EN_BUCLE := ["reposo", "caminar"]

## Partes que reciben golpes: hueso -> medida de la caja y su centro, en ejes del hueso (Y va a lo largo).
const PARTES := {
	"cuerpo": [Vector3(1.6, 1.9, 0.85), Vector3(0, 0.95, 0)],
	"abdomen1": [Vector3(1.8, 1.0, 0.75), Vector3(0, 0.5, 0)],
	"abdomen2": [Vector3(1.6, 0.95, 0.7), Vector3(0, 0.5, 0)],
	"cola1": [Vector3(0.7, 0.8, 0.65), Vector3(0, 0.4, 0)],
	"cola2": [Vector3(0.65, 0.8, 0.6), Vector3(0, 0.4, 0)],
	"cola3": [Vector3(0.6, 0.85, 0.6), Vector3(0, 0.43, 0)],
	"cola4": [Vector3(0.55, 0.9, 0.55), Vector3(0, 0.45, 0)],
	"cola5": [Vector3(0.55, 0.95, 0.55), Vector3(0, 0.48, 0)],
	"aguijon": [Vector3(0.55, 0.9, 0.6), Vector3(0, 0.45, 0)],
	"antebrazo_L": [Vector3(0.6, 0.85, 0.65), Vector3(0, 0.4, 0)],
	"antebrazo_R": [Vector3(0.6, 0.85, 0.65), Vector3(0, 0.4, 0)],
	"pinza_L": [Vector3(0.95, 1.4, 0.95), Vector3(0.05, 0.7, 0)],
	"pinza_R": [Vector3(1.2, 1.7, 1.1), Vector3(-0.08, 0.85, 0)],
	"tibia_1_L": [Vector3(0.18, 1.3, 0.2), Vector3(0, 0.65, 0)], "tibia_1_R": [Vector3(0.18, 1.3, 0.2), Vector3(0, 0.65, 0)],
	"tibia_2_L": [Vector3(0.18, 1.4, 0.2), Vector3(0, 0.7, 0)], "tibia_2_R": [Vector3(0.18, 1.4, 0.2), Vector3(0, 0.7, 0)],
	"tibia_3_L": [Vector3(0.18, 1.4, 0.2), Vector3(0, 0.7, 0)], "tibia_3_R": [Vector3(0.18, 1.4, 0.2), Vector3(0, 0.7, 0)],
	"tibia_4_L": [Vector3(0.18, 1.5, 0.2), Vector3(0, 0.75, 0)], "tibia_4_R": [Vector3(0.18, 1.5, 0.2), Vector3(0, 0.75, 0)],
}

## Cuánto más gruesa que lo que se ve es la zona golpeable de cada tramo de cola. La lleva en alto y la
## katana pasa por abajo: sin esto, cortando desde el costado no le daba.
const COLA_GOLPEABLE := {"cola1": 1.8, "cola2": 2.4, "cola3": 2.0, "cola4": 1.5, "cola5": 1.5, "aguijon": 1.4}

## Al morir la cola cae estirada. Si atrás está el vidrio, se queda enroscada lo que haga falta.
const COLA := ["cola1", "cola2", "cola3", "cola4", "cola5", "aguijon"]
const LARGO_AGUIJON := 1.1
## La cola entera exagerada, nada realista: cada segmento más largo (Y, a lo largo del hueso) y más
## grueso que el anterior, y el aguijón el más grande. Va de cola1 al aguijón.
## Como los filos y las zonas golpeables se miden en ejes de cada hueso, también llegan más lejos.
const COLA_ESTIRADA := [Vector3(1.1, 1.2, 1.1), Vector3(1.15, 1.3, 1.15), Vector3(1.2, 1.4, 1.2),
		Vector3(1.25, 1.5, 1.25), Vector3(1.3, 1.6, 1.3), Vector3(1.45, 1.9, 1.45)]
## El sombrero de paja de ronin, apoyado en la cabeza, apenas torcido y echado para atrás para que se le vea la cara. En ejes del
## hueso "cuerpo" (Y va hacia adelante, Z hacia arriba). La vincha y el barbijo están hechos para este lugar: si cambia, cambiar también modelos.py.
const SOMBRERO := Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + 0.27) * Basis(Vector3.BACK, 0.17) * Basis(Vector3(0.74, 0, 0), Vector3(0, 0.74, 0), Vector3(0, 0, 0.74)), Vector3(0.04, 0.82, 0.50))

const GRUPOS := [["1_L", "2_R", "3_L", "4_R"], ["1_R", "2_L", "3_R", "4_L"]]
const ALTURA_PASO := 0.28 * TAMANO
const DURACION_PASO := 0.22
## Cuánto se atrasa una pata antes de dar un paso, andando y quieta.
const TOLERANCIA := 0.26 * TAMANO
const TOLERANCIA_QUIETA := 0.12 * TAMANO
## Más estirada que esto, la pata da el paso sin esperar a su grupo.
const ESTIRADA_MAX := 0.95

class Pata extends Pierna:
	var pie: int
	var pie_quieto: Basis
	var grupo: int
	var pos: Vector3     # tobillo en el mundo
	var desde: Vector3
	var t := 1.0         # 1 = apoyada

var patas: Array[Pata] = []
## Cuánto mide la pinza derecha: 1 normal. Al cortársela queda en casi nada y le vuelve a crecer más grande.
var pinza_derecha := 1.0
## Cuánto late y se enciende la tierna, para que llame: de 0 a 1.
var tierna_late := 0.0
var _t_late := 0.0
var _tiernas: Array[ShaderMaterial] = []
## La cola desde cola4: 1 entera, casi 0 cuando se le parte (tercera fase).
var cola_entera := 1.0
const MALLA := preload("res://jefes/escorpion/escorpion.glb")
const PinzaNueva := preload("res://jefes/escorpion/pinza_nueva.gd")
## Gestos por encima de la animación: hueso -> giro extra (en ejes del hueso). Los pone escorpion.gd.
var gestos := {}
const MALLA_SOMBRERO := preload("res://jefes/escorpion/sombrero.glb")
const MALLA_BARBIJO := preload("res://jefes/escorpion/barbijo.glb")
var zonas: Array[ZonaGolpeable] = []
var sombrero_nodo: MeshInstance3D
## Los cordones que lo atan a la cabeza. Se cortan cuando se le vuela.
var barbijo: Node3D
## De 0 a 1: cuánto tiene la cola enterrada en el piso (la segunda fase del escorpión).
var enterrada := 0.0
## Cuánto gira la base de la cola hacia abajo para clavarla detrás de él.
const GIRO_ENTERRADA := 2.2
## De 0 a 1: cuánto echa la cola para atrás para pasar por debajo de algo sin atravesarlo (los salientes altos; la rama le queda muy arriba).
var cola_baja := 0.0
## Cuánto gira cada segmento, de la base al aguijón: la base se acuesta y el resto se enrosca sobre el lomo.
const GIRO_BAJA := [-0.95, 0.0, 0.6, 0.4, 0.0, -0.4]
const ALTO_COLA := 5.6 * TAMANO
## De 0 a 1: la cola estirada para atrás, a ras del piso, para pasar por un lugar bajo (la entrada).
var cola_tendida := 0.0
## De 0 a 1: la cola encogida, para barrer en redondo sin llegar al vidrio.
var cola_corta := 0.0
const CORTA := 0.7
var esqueleto: Skeleton3D
var animacion: AnimationPlayer
## Zona de la que no puede salir un pie, en el mundo. Sin tamaño = sin límite.
var limites := AABB()

var _cuerpo: int
var _desde_cuerpo: Transform3D
var _peso_patas := 1.0      # 0 = manda la animación, 1 = patas apoyadas en el piso
var _ultimo_grupo := 1
var _enroscada := 0.0
var _cola: Array[int] = []
var _previo := Transform3D.IDENTITY


func _ready() -> void:
	esqueleto = find_children("*", "Skeleton3D", true, false)[0]
	animacion = find_children("*", "AnimationPlayer", true, false)[0]
	animacion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animacion.deterministic = true
	for nombre: String in EN_BUCLE:
		animacion.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	_espejar("pinzazo", "zurdazo")
	_espejar("coletazo", "coletazo_espejo")
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	_cuerpo = esqueleto.find_bone("cuerpo")
	_desde_cuerpo = esqueleto.get_bone_global_rest(_cuerpo).affine_inverse()
	for nombre: String in COLA:
		_cola.append(esqueleto.find_bone(nombre))
	for g in 2:
		for nombre: String in GRUPOS[g]:
			var p := Pata.new()
			p.pie = esqueleto.find_bone("pie_" + nombre)
			p.pie_quieto = esqueleto.get_bone_global_rest(p.pie).basis
			p.medir(esqueleto, esqueleto.find_bone("muslo_" + nombre), esqueleto.find_bone("tibia_" + nombre), p.pie)
			p.grupo = g
			patas.append(p)
	_poner_sombrero()
	apoyar()
	animacion.play("reposo")


## Arma una animación nueva que es otra en espejo: lo que hacía un lado lo hace el otro. Se arma una sola vez; la comparten
## todos los que cargan el modelo.
func _espejar(de: String, nombre: String) -> void:
	var libro := animacion.get_animation_library(&"")
	if libro.has_animation(nombre):
		return
	var original := animacion.get_animation(de)
	var nueva := Animation.new()
	nueva.length = original.length
	var ruta := String(original.track_get_path(0)).get_slice(":", 0) + ":"
	var espejo := func(b: Basis) -> Basis: return Basis.FLIP_X * b * Basis.FLIP_X
	var pistas := {}
	for p in original.get_track_count():
		var hueso := String(original.track_get_path(p)).get_slice(":", 1)
		if original.track_get_type(p) == Animation.TYPE_ROTATION_3D:
			pistas[hueso] = p
	var giros := {}  # hueso -> su pista en la nueva
	for h in esqueleto.get_bone_count():
		var i := nueva.add_track(Animation.TYPE_ROTATION_3D)
		nueva.track_set_path(i, ruta + esqueleto.get_bone_name(h))
		giros[h] = i
	var t := 0.0
	while t < nueva.length + 0.001:
		var globales: Array[Basis] = []  # la original, sin escala: los huesos vienen ordenados, el padre antes
		for h in esqueleto.get_bone_count():
			var nombre_h := esqueleto.get_bone_name(h)
			var giro := Basis(original.rotation_track_interpolate(pistas[nombre_h], t)) if pistas.has(nombre_h) else esqueleto.get_bone_rest(h).basis.orthonormalized()
			var padre := esqueleto.get_bone_parent(h)
			globales.append(globales[padre] * giro if padre >= 0 else giro)
		var espejados: Array[Basis] = []
		for h in esqueleto.get_bone_count():
			var otro := esqueleto.find_bone(_del_otro_lado(esqueleto.get_bone_name(h)))
			var movido := globales[otro] * esqueleto.get_bone_global_rest(otro).basis.orthonormalized().inverse()
			espejados.append((espejo.call(movido) as Basis) * esqueleto.get_bone_global_rest(h).basis.orthonormalized())
			var padre := esqueleto.get_bone_parent(h)
			var suyo := espejados[padre].inverse() * espejados[h] if padre >= 0 else espejados[h]
			nueva.rotation_track_insert_key(giros[h], t, suyo.get_rotation_quaternion())
		t += 1.0 / 30.0
	for p in original.get_track_count():
		if original.track_get_type(p) != Animation.TYPE_POSITION_3D:
			continue
		var i := nueva.add_track(Animation.TYPE_POSITION_3D)
		nueva.track_set_path(i, original.track_get_path(p))
		for k in original.track_get_key_count(p):
			nueva.position_track_insert_key(i, original.track_get_key_time(p, k), original.track_get_key_value(p, k) * Vector3(-1, 1, 1))
	libro.add_animation(nombre, nueva)


func _del_otro_lado(hueso: String) -> String:
	if hueso.ends_with("_L"):
		return hueso.trim_suffix("_L") + "_R"
	if hueso.ends_with("_R"):
		return hueso.trim_suffix("_R") + "_L"
	return hueso


## Crea una zona golpeable pegada a cada parte del cuerpo. Todas comparten la misma vida.
func crear_zonas(vida: Vida) -> void:
	for hueso: String in PARTES:
		if esqueleto.find_bone(hueso) < 0:
			push_warning("El modelo del escorpión no tiene el hueso " + hueso)
			continue
		var union := BoneAttachment3D.new()
		union.bone_name = hueso
		esqueleto.add_child(union)
		var zona := ZonaGolpeable.new()
		zona.name = "zona_" + hueso
		zona.vida = vida
		zona.position = PARTES[hueso][1]
		var caja := BoxShape3D.new()
		var gruesa: float = COLA_GOLPEABLE.get(hueso, 1.0)
		caja.size = PARTES[hueso][0] * Vector3(gruesa, 1.0, gruesa)
		var forma := CollisionShape3D.new()
		forma.shape = caja
		zona.add_child(forma)
		union.add_child(zona)
		zonas.append(zona)


## Cuánto mide un tramo de la cola en el mundo: radio y largo. Son las de lo que se ve (la zona golpeable es más gruesa).
func medida_cola(i: int) -> Vector2:
	var caja: Vector3 = PARTES[COLA[i]][0] * COLA_ESTIRADA[i] * TAMANO
	return Vector2(maxf(caja.x, caja.z) / 2.0, caja.y)


## Dónde está ahora el medio de ese tramo, en el mundo y sin escala.
func lugar_cola(i: int) -> Transform3D:
	var t := esqueleto.global_transform * esqueleto.get_bone_global_pose(_cola[i])
	return Transform3D(t.basis.orthonormalized(), t * (PARTES[COLA[i]][1] as Vector3))


## Dónde está ahora un hueso, en el mundo.
func hueso_en_mundo(hueso: String) -> Transform3D:
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(esqueleto.find_bone(hueso))


## Un cadáver ya no recibe golpes ni atrae los cortes.
func quitar_zonas() -> void:
	for z in zonas:
		z.collision_layer = 0
		z.remove_from_group("objetivos")


func reproducir(nombre: String, mezcla := 0.2, desde_cero := false) -> void:
	if desde_cero:
		animacion.stop(true)
	if desde_cero or animacion.current_animation != nombre:
		animacion.play(nombre, mezcla)


## Pone todos los pies en su lugar de una, por ejemplo después de teletransportarlo.
func apoyar() -> void:
	for p in patas:
		p.pos = _apoyo(p, Vector3.ZERO)
		p.t = 1.0
	_previo = global_transform


## ritmo: velocidad de la animación. pisar: si las patas buscan el piso o las lleva la animación.
func actualizar(delta: float, ritmo := 1.0, pisar := true) -> void:
	for p in patas:
		for h: int in [p.femur, p.tibia, p.pie]:
			esqueleto.reset_bone_pose(h)
	for h in _cola:
		esqueleto.reset_bone_pose(h)
	esqueleto.reset_bone_pose(esqueleto.find_bone("pinza_R"))
	for hueso: String in gestos:  # sin esto los gestos se sumarían cuadro a cuadro donde no hay animación
		if hueso not in COLA:
			esqueleto.reset_bone_pose(esqueleto.find_bone(hueso))
	animacion.speed_scale = ritmo
	animacion.advance(delta)
	_estirar_cola()
	_gesticular()
	_t_late += delta
	var late := pow(maxf(sin(_t_late * TAU * 1.3), 0.0), 3.0) * tierna_late  # un latido, y descansa
	_achicar("pinza_R", pinza_derecha * (1.0 + 0.09 * late))
	for m in _tiernas:
		m.set_shader_parameter("color", PinzaNueva.CARNE.lerp(PinzaNueva.LATIDO, clampf(0.25 * tierna_late + 0.75 * late, 0.0, 1.0)))
	_achicar("cola4", cola_entera)
	_peso_patas = move_toward(_peso_patas, 1.0 if pisar else 0.0, delta * 3.0)
	_dar_pasos(delta)
	if _peso_patas > 0.0:
		_doblar_patas()
	if not pisar and limites.size != Vector3.ZERO:
		_guardar_cola()
	_previo = global_transform


func _gesticular() -> void:
	for hueso: String in gestos:
		var h := esqueleto.find_bone(hueso)
		if h < 0:
			continue
		var pose := esqueleto.get_bone_pose(h)
		pose.basis = pose.basis * (gestos[hueso] as Basis)
		esqueleto.set_bone_pose(h, pose)


func _achicar(hueso: String, cuanto: float) -> void:
	if is_equal_approx(cuanto, 1.0):
		return
	var h := esqueleto.find_bone(hueso)
	var pose := esqueleto.get_bone_pose(h)
	pose.basis = pose.basis * Basis.from_scale(Vector3.ONE * maxf(cuanto, 0.001))
	esqueleto.set_bone_pose(h, pose)


## Una copia suelta del modelo, en la misma pose de ahora, que muestra solo este hueso y lo que cuelga
## de él: el pedazo que se le cae. Se agrega a "padre" en el mismo lugar del mundo.
func pedazo(hueso: String, padre: Node) -> Node3D:
	var nueva: Node3D = MALLA.instantiate()
	padre.add_child(nueva)
	nueva.global_transform = get_node("Malla").global_transform
	for m: MeshInstance3D in nueva.find_children("*", "MeshInstance3D", true, false):
		_vestir(m)
	var sk: Skeleton3D = nueva.find_children("*", "Skeleton3D", true, false)[0]
	var raiz := esqueleto.find_bone(hueso)
	var corte := esqueleto.get_bone_global_pose(raiz).origin
	for h in esqueleto.get_bone_count():
		var g := esqueleto.get_bone_global_pose(h)
		if not _cuelga_de(h, raiz):
			g = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), corte)
		sk.set_bone_global_pose(h, g)
	return nueva


## Cambia la pinza derecha por la tierna, la que le brota después del corte. La vieja se esconde aplastándola
## en su hueso (con una copia de la piel, para no tocar el modelo de los demás escorpiones ni el pedazo que cae).
func estrenar_pinza() -> void:
	if esqueleto.has_node("PinzaNueva"):
		return
	for m: MeshInstance3D in get_node("Malla").find_children("*", "MeshInstance3D", true, false):
		if not m.skin:
			continue
		m.skin = m.skin.duplicate()
		for i in m.skin.get_bind_count():
			var hueso: String = m.skin.get_bind_name(i)
			if hueso.is_empty():
				hueso = esqueleto.get_bone_name(m.skin.get_bind_bone(i))
			if hueso in ["pinza_R", "dedo_R"]:
				m.skin.set_bind_pose(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	for c: Array in [["pinza_R", PinzaNueva.palma()], ["dedo_R", PinzaNueva.dedo()]]:
		var union := BoneAttachment3D.new()
		union.name = c[1].name
		union.bone_name = c[0]
		esqueleto.add_child(union)
		union.add_child(c[1])
		_tiernas.append((c[1] as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial)  # la carne


func _cuelga_de(h: int, raiz: int) -> bool:
	while h >= 0:
		if h == raiz:
			return true
		h = esqueleto.get_bone_parent(h)
	return false


## Un escorpión chiquito entero (las crías), con su propia animación de caminar.
func cria() -> Node3D:
	var nueva: Node3D = MALLA.instantiate()
	for m: MeshInstance3D in nueva.find_children("*", "MeshInstance3D", true, false):
		_vestir(m, 0.45, Color(1.0, 0.93, 0.72))  # tinta más fina (si no, de chiquita es un borrón negro) y más clarita, de cría
	return nueva


## Estira cada segmento sin deformar a los de más adelante: cada hueso deshace la escala de su padre
## antes de girar, así el hijo solo hereda que el padre es más largo (y queda más lejos).
func _estirar_cola() -> void:
	var previo := Vector3.ONE
	for i in _cola.size():
		var pose := esqueleto.get_bone_pose(_cola[i])
		var estirada: Vector3 = COLA_ESTIRADA[i] * Vector3(1.0, lerpf(1.0, CORTA, smoothstep(0.0, 1.0, cola_corta)), 1.0)
		var giro := pose.basis.orthonormalized()
		if i == 0 and enterrada > 0.0:
			giro = giro * Basis(Vector3.RIGHT, -GIRO_ENTERRADA * smoothstep(0.0, 1.0, enterrada))
		elif i > 0 and enterrada > 0.0:  # el resto se estira derecho para meterse en el piso
			giro = giro.slerp(Basis.IDENTITY, enterrada * 0.8)
		elif cola_baja > 0.0:
			giro = giro * Basis(Vector3.RIGHT, GIRO_BAJA[i] * smoothstep(0.0, 1.0, cola_baja))
		if cola_tendida > 0.0:  # al levantarla se enrosca primero la punta: si no, barrería lo que tiene atrás
			var suelta := smoothstep(0.0, 1.0, clampf((cola_tendida - 0.65 + 0.13 * (_cola.size() - 1 - i)) / 0.35, 0.0, 1.0))
			giro = giro.slerp(Basis.IDENTITY, suelta)
		esqueleto.set_bone_pose(_cola[i], Transform3D(Basis.from_scale(Vector3.ONE / previo) * giro * Basis.from_scale(estirada), pose.origin))
		previo = estirada


## Si tiene algo encima, a la altura de la cola. Los salientes bajos no cuentan: la cola les pasa por arriba.
func techo_bajo() -> bool:
	for z: float in [-3.2, -1.6, 0.0, 1.6]:
		var p := global_transform * Vector3(0, 0, z)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, global_position.y + 4.6, p.z), Vector3(p.x, global_position.y + ALTO_COLA, p.z), 1)
		if get_world_3d().direct_space_state.intersect_ray(q):
			return true
	return false


## Sombrero de paja gastado, echado para atrás y torcido: deja la cara a la vista.
func _poner_sombrero() -> void:
	var union := BoneAttachment3D.new()
	union.bone_name = "cuerpo"
	esqueleto.add_child(union)
	var modelo: Node3D = MALLA_SOMBRERO.instantiate()
	EstiloMundo.vestir(modelo)
	sombrero_nodo = modelo.find_children("*", "MeshInstance3D", true, false)[0]
	sombrero_nodo.owner = null
	sombrero_nodo.get_parent().remove_child(sombrero_nodo)
	modelo.free()
	sombrero_nodo.name = "Sombrero"
	sombrero_nodo.transform = SOMBRERO
	union.add_child(sombrero_nodo)
	barbijo = MALLA_BARBIJO.instantiate()
	EstiloMundo.vestir(barbijo)
	barbijo.transform = SOMBRERO
	union.add_child(barbijo)


func _guardar_cola() -> void:
	var poses := _cola.map(func(h: int) -> Transform3D: return esqueleto.get_bone_pose(h))
	for intento in 8:
		for i in _cola.size():
			esqueleto.set_bone_pose(_cola[i], poses[i].interpolate_with(esqueleto.get_bone_rest(_cola[i]), _enroscada))
		if _enroscada >= 1.0 or _cola_adentro():
			return
		_enroscada = minf(_enroscada + 0.02, 1.0)


func _cola_adentro() -> bool:
	for h in _cola:
		var t := esqueleto.global_transform * esqueleto.get_bone_global_pose(h)
		var p := t * Vector3(0, LARGO_AGUIJON, 0) if h == _cola.back() else t.origin
		if p.x < limites.position.x or p.x > limites.end.x or p.z < limites.position.z or p.z > limites.end.z:
			return false
	return true


# ---- pasos

func _suelo_en(punto: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(punto.x, global_position.y + 1.5, punto.z), Vector3(punto.x, global_position.y - 3.0, punto.z), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else global_position.y


## Dónde tendría que ir un tobillo: su lugar natural, dentro del terrario y a la altura del piso.
func _apoyo(p: Pata, adelanto: Vector3) -> Vector3:
	var ideal := esqueleto.global_transform * p.punta + adelanto
	if limites.size != Vector3.ZERO:
		ideal.x = clampf(ideal.x, limites.position.x, limites.end.x)
		ideal.z = clampf(ideal.z, limites.position.z, limites.end.z)
	ideal.y = _suelo_en(ideal) + p.punta.y * TAMANO
	return ideal


func _dar_pasos(delta: float) -> void:
	var en_aire := [0, 0]
	var atraso := [0.0, 0.0]
	var apoya := false
	var mover := _mover_cuerpo()
	var al_modelo := esqueleto.global_transform.affine_inverse()
	var en_ejes := global_transform.affine_inverse() * esqueleto.global_transform
	for p in patas:
		# a qué velocidad se mueve el lugar de esta pata, contando el giro
		var lugar := en_ejes * p.punta
		var vel := (global_transform * lugar - _previo * lugar) / delta
		vel.y = 0.0
		if p.t < 1.0:
			p.t = minf(p.t + delta / DURACION_PASO, 1.0)
			apoya = apoya or p.t >= 1.0
			var hasta := _apoyo(p, (vel * 0.13).limit_length(0.3 * TAMANO))
			p.pos = p.desde.lerp(hasta, smoothstep(0.0, 1.0, p.t)) + Vector3.UP * sin(p.t * PI) * ALTURA_PASO
			if p.t < 1.0:
				en_aire[p.grupo] += 1
		elif _estirada(p, mover, al_modelo) > ESTIRADA_MAX:  # se quedó muy atrás: da el paso ya, aunque no le toque
			p.desde = p.pos
			p.t = 0.0
			en_aire[p.grupo] += 1
		else:
			var d := _apoyo(p, Vector3.ZERO) - p.pos
			d.y = 0.0
			var quieta := vel.length() < 0.25
			if quieta or d.dot(vel) > 0.0:  # adelantada no cuenta: ya le va a tocar
				atraso[p.grupo] = maxf(atraso[p.grupo], d.length() / (TOLERANCIA_QUIETA if quieta else TOLERANCIA))
	if apoya:
		Sonidos.tocar(self, "escorpion_paso")
	if en_aire[0] + en_aire[1] > 0:
		return
	for g: int in [1 - _ultimo_grupo, _ultimo_grupo]:
		if atraso[g] > 1.0:
			for p in patas:
				if p.grupo == g:
					p.desde = p.pos
					p.t = 0.0
			_ultimo_grupo = g
			return


## Cuánto se movió el cuerpo desde el descanso.
func _mover_cuerpo() -> Transform3D:
	return esqueleto.get_bone_global_pose(_cuerpo) * _desde_cuerpo


## Qué tan estirada queda la pata hasta su apoyo: 1 = del todo, y ahí el pie ya no llega y se arrastra.
func _estirada(p: Pata, mover: Transform3D, al_modelo: Transform3D) -> float:
	return (al_modelo * p.pos).distance_to(mover * p.cadera) / p.largo


## Dobla cada pata hasta su apoyo.
func _doblar_patas() -> void:
	# antes de mover ninguna: leer un hueso después de tocar otro hace recalcular el esqueleto entero
	var mover := _mover_cuerpo()
	var al_modelo := esqueleto.global_transform.affine_inverse()
	var al_padre := esqueleto.get_bone_global_pose(esqueleto.get_bone_parent(patas[0].femur)).affine_inverse()
	for p in patas:
		p.doblar(mover, al_modelo * p.pos)
		_poner(p.femur, al_padre * p.femur_doblado)
		_poner(p.tibia, p.femur_doblado.affine_inverse() * p.tibia_doblada)
		_poner(p.pie, p.tibia_doblada.affine_inverse() * Transform3D(p.pie_quieto, p.punta_doblada))


func _poner(hueso: int, pose: Transform3D) -> void:
	if _peso_patas < 1.0:
		pose = esqueleto.get_bone_pose(hueso).interpolate_with(pose, smoothstep(0.0, 1.0, _peso_patas))
	esqueleto.set_bone_pose(hueso, pose)


# ---- aspecto

func _vestir(malla: MeshInstance3D, tinta := 1.0, color := Color.WHITE) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	var tipo := original.resource_name.get_slice(".", 0)
	var b: Vector2 = BRILLO.get(tipo, Vector2(0.0, 0.95))
	malla.material_override = EstiloComic.pintura(original.albedo_texture, color, b.x, b.y)
	EstiloComic.agregar_tinta_animada(malla, TINTA.get(tipo, 2.5) * tinta, 5.6)
