class_name FarolArana
extends BoneAttachment3D
## El farol del gekko, encadenado al lomo de la araña (cadena_lomo.gd). Mientras anda lo lleva a la rastra por el piso; trepada o
## en el aire, cuelga. Alumbra un poco. Cargando crece la llama; al soltar da la vuelta entera alrededor de ella, al ras, dejando
## una hoz de fuego en el aire, y la cadena lo trae de vuelta. A la rastra no quema, no la frena y no se traba con nada.
## Es solo dibujo: el daño es combate/farolazo.gd, y los tiempos, el golpe FAROLAZO de arana/katana.gd.
## Los modelos salen de terrario/fuentes/trofeos/gekko.py.

const MODELO := preload("res://trofeos/farol.glb")
const PINTURA := preload("res://jefes/gekko/gekko_gekko_puesto.jpg")
## De dónde sale la cadena, con los ejes de la araña: de la punta de la cola. Cuando el
## farol pasa por adelante sale de arriba del lomo, así no la atraviesa.
const PUNTA := Vector3(0, 0.98, -1.86)
const PEGANDO := Vector3(0, 1.62, -1.15)
const PEGANDO_ANCHO := 0.40
## Tamaños, sobre el del gekko: colgado, y en el ataque. Y qué tan rápido crece y se achica (por segundo).
const CHICO := 0.44
const GRANDE := 0.78
const CRECE := 2.2
const SE_ACHICA := 1.0
## Del nudo al medio del farol, en su tamaño.
const MEDIO := 1.05
## Suelto: cuánta cadena tiene, cuánto pesa, cuánto se frena en el aire y en el piso, y a qué rapidez la cadena lo recoge.
const CADENA := 1.25
const CAIDA := 32.0
const ROCE := 6.0
const ROCE_PISO := 16.0
const RECOGE := 9.0
## Qué tan gordo es, acostado, y el nudo; y a qué distancia de la araña se queda en el piso, para no metérsele entre las patas.
const GORDO := 0.62
const NUDO := 0.14
const LEJOS := 2.5
## La hoz que dibuja en el aire: cuánto dura cada parte, qué tan ancha es, y cuánto se asoma la tinta.
const ESTELA := 0.26
const ESTELA_ANCHO := 1.9
const TINTA := Color(0.106, 0.071, 0.094)
## Cuánto tarda en ir a su lugar al armarse, y cuánto espera al terminar la vuelta.
const SALE := 0.24
const QUEDA := 0.06
const LUZ := 0.40
const LUZ_FURIA := 0.95
const ALCANCE := 7.0

enum Va { SUELTO, JUNTA, BARRE, APAGADO }

## Quién lo lleva.
var arana: Arana
var va := Va.SUELTO
var _suelto: Node3D
var _papel: StandardMaterial3D
var _luz: OmniLight3D
var _cadena := CadenaLomo.new()
var _llamas := CPUParticles3D.new()
var _tamano := CHICO
var _llama := 0.0
var _nudo := Vector3.INF     # dónde está el nudo de arriba, en el mundo
var _nudo_antes := Vector3.ZERO
var _peso := Vector3.ZERO     # el medio del farol
var _peso_antes := Vector3.ZERO
var _largo := CADENA         # cuánta cadena hay afuera
var _pega := 0.0             # de 0 a 1: la cadena sale de arriba
var _gira := 0.0             # para qué lado sale
var _lado := Vector3.RIGHT   # cómo está rodado
var _cuelga := Vector3.DOWN  # para dónde queda el farol desde el nudo
var _desde := Vector3.ZERO   # dónde estaba, y para dónde colgaba, al cambiar de estado
var _colgaba := Vector3.DOWN
var _cambio := 0.0           # segundos desde que cambió
var _t := 0.0
var _estela := []             # por dónde pasó al barrer, y cuándo
var _dibujo := ImmediateMesh.new()
var _pinturas: Array[StandardMaterial3D] = []


static func lugar() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * CHICO), PUNTA)


## Uno solo, prendido. El origen es el nudo de arriba.
static func suelto() -> Node3D:
	var raiz := Node3D.new()
	var modelo: Node3D = MODELO.instantiate()
	raiz.add_child(modelo)
	var cuerpo: MeshInstance3D = modelo.get_node("farol")
	cuerpo.set_surface_override_material(0, EstiloComic.pintura(PINTURA))
	EstiloComic.agregar_tinta(cuerpo, 0, 1.8, 9.0)
	var papel: MeshInstance3D = modelo.get_node("papel")
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = PINTURA
	m.albedo_color = FarolGekko.PAPEL
	papel.set_surface_override_material(0, m)
	papel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	EstiloComic.agregar_tinta(papel, 0, 2.2, 9.0)
	var luz := OmniLight3D.new()
	luz.name = "luz"
	luz.light_color = Color("ff9a48")
	luz.light_energy = LUZ
	luz.omni_range = ALCANCE
	luz.position.y = -MEDIO
	raiz.add_child(luz)
	return raiz


## Se lo cuelga a la araña de este esqueleto.
static func poner(esqueleto: Skeleton3D) -> FarolArana:
	var f := FarolArana.new()
	f.name = "Farol"
	f.bone_name = "abdomen"
	esqueleto.add_child(f)
	return f


func _ready() -> void:
	_suelto = suelto()
	_suelto.top_level = true
	add_child(_suelto)
	_luz = _suelto.get_node("luz")
	_papel = (_suelto.get_child(0).get_node("papel") as MeshInstance3D).get_surface_override_material(0)
	add_child(_cadena)
	_armar_llamas()
	var hoz := MeshInstance3D.new()
	hoz.mesh = _dibujo
	hoz.top_level = true
	hoz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hoz.custom_aabb = AABB(Vector3(-80, -50, -80), Vector3(160, 100, 160))
	add_child(hoz)
	for i in 3:  # la tinta abajo y los colores encima
		var pintura := StandardMaterial3D.new()
		pintura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pintura.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pintura.cull_mode = BaseMaterial3D.CULL_DISABLED
		pintura.vertex_color_use_as_albedo = true
		pintura.render_priority = i
		_pinturas.append(pintura)


## Las llamas que va dejando atrás mientras vuela.
func _armar_llamas() -> void:
	var lengua := CylinderMesh.new()
	lengua.top_radius = 0.0
	lengua.bottom_radius = 0.30
	lengua.height = 0.95
	lengua.radial_segments = 6
	lengua.rings = 1
	var fuego := StandardMaterial3D.new()
	fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fuego.vertex_color_use_as_albedo = true
	lengua.material = fuego
	_llamas.mesh = lengua
	_llamas.amount = 48
	_llamas.lifetime = 0.32
	_llamas.local_coords = false
	_llamas.direction = Vector3.UP
	_llamas.spread = 20.0
	_llamas.initial_velocity_min = 0.4
	_llamas.initial_velocity_max = 1.4
	_llamas.gravity = Vector3(0, 3.0, 0)
	_llamas.scale_amount_min = 0.6
	_llamas.scale_amount_max = 1.15
	var encoge := Curve.new()
	encoge.add_point(Vector2(0, 0.9))
	encoge.add_point(Vector2(1, 0.0))
	_llamas.scale_amount_curve = encoge
	var tono := Gradient.new()
	tono.set_color(0, Color("ffd166"))
	tono.set_color(1, Color("c8321a"))
	tono.add_point(0.45, Color("ff8a2b"))
	_llamas.color_ramp = tono
	_llamas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_llamas.emission_sphere_radius = 0.28
	_llamas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_llamas.emitting = false
	_llamas.top_level = true
	add_child(_llamas)


## La araña murió: queda tirado donde está, y se apaga.
func apagar() -> void:
	_cambiar(Va.APAGADO)


func tamano() -> float:
	return _tamano


func _cambiar(a: Va) -> void:
	va = a
	_cambio = 0.0
	_desde = _nudo
	_colgaba = _cuelga


func _process(delta: float) -> void:
	if not is_instance_valid(arana) or not arana.katana or delta <= 0.0:
		return
	_t += delta
	_cambio += delta
	var k := arana.katana
	_mirar_estado(k)
	var punta := _de_donde_sale(delta, k)
	if not _nudo.is_finite() or (va == Va.SUELTO and _nudo.distance_to(punta) > 9.0):  # recién puesto, o cambió de lugar de golpe
		_aquietar(punta)
	match va:
		Va.JUNTA:
			_juntar(k, punta)
		Va.BARRE:
			_barrer(k, punta)
		_:
			_arrastrar(delta, punta)
	_crecer(delta, k)
	_poner(k, delta)
	_cadena.pasar(delta, punta, _nudo)
	_dibujar_estela()


func _mirar_estado(k: KatanaArana) -> void:
	if va == Va.APAGADO:
		return
	var pega := k.golpe == KatanaArana.FAROLAZO
	var baja: bool = pega and not k.cargando and k.momento() >= KatanaArana.GOLPES[KatanaArana.FAROLAZO].prep
	if pega and not baja and va == Va.SUELTO:
		_cambiar(Va.JUNTA)
	elif baja and va == Va.JUNTA:
		_cambiar(Va.BARRE)
	elif not pega and va == Va.JUNTA or va == Va.BARRE and (not pega or _desde_que_barrio(k) > QUEDA):
		_soltar()


## Terminó: la cadena, que quedó larga, lo trae.
func _soltar() -> void:
	_cambiar(Va.SUELTO)
	_peso = _nudo + _cuelga * MEDIO * _tamano
	_nudo_antes = _nudo
	_peso_antes = _peso
	_largo = maxf(_nudo.distance_to(_cadena.lomo * _cadena.sale), CADENA)


## Segundos desde que terminó de barrer.
func _desde_que_barrio(k: KatanaArana) -> float:
	var g: Dictionary = KatanaArana.GOLPES[KatanaArana.FAROLAZO]
	return k.momento() - g.prep - g.corte


## De dónde sale la cadena, en el mundo.
func _de_donde_sale(delta: float, k: KatanaArana) -> Vector3:
	var pega := va in [Va.JUNTA, Va.BARRE]
	if pega:
		var d := arana.to_local(k.farol_lugar)
		_gira = atan2(d.x, d.z)
	_pega = lerpf(_pega, smoothstep(-0.6, 0.2, cos(_gira)) if pega else 0.0, 1.0 - exp(-20.0 * delta))
	_cadena.lomo = arana.lugar_farol() * lugar().affine_inverse()
	_cadena.sale = PUNTA.lerp(PEGANDO + Vector3(sin(_gira), 0, cos(_gira)) * PEGANDO_ANCHO, _pega)
	return _cadena.lomo * _cadena.sale


## Dos pesos atados: el nudo, que lo tira la cadena, y el medio del farol. Los dos caen y se arrastran por el piso.
func _arrastrar(delta: float, punta: Vector3) -> void:
	_largo = move_toward(_largo, CADENA, RECOGE * delta)
	var mide := MEDIO * _tamano
	var suelo := Farolazo.piso(arana, _peso).y
	var zona := Terrario.INTERIOR.grow(-GORDO * _tamano)
	var pasos := maxi(ceili(delta * 120.0), 1)
	var dt := delta / pasos
	for i in pasos:
		var n := _nudo
		var p := _peso
		_nudo += _envion(_nudo - _nudo_antes, _nudo.y < suelo + NUDO + 0.03, dt)
		_peso += _envion(_peso - _peso_antes, _peso.y < suelo + GORDO * _tamano + 0.03, dt)
		_nudo_antes = n
		_peso_antes = p
		_peso.y = maxf(_peso.y, suelo + GORDO * _tamano)
		if va != Va.APAGADO and _peso.y < suelo + 1.0:
			_peso = _afuera(_peso)
		for vuelta in 3:
			_nudo = punta + (_nudo - punta).limit_length(_largo)
			var d := _peso - _nudo
			var corrige := d * (1.0 - mide / maxf(d.length(), 0.001)) * 0.5
			_nudo += corrige
			_peso -= corrige
			_peso.y = maxf(_peso.y, suelo + GORDO * _tamano)
			_nudo.y = maxf(_nudo.y, suelo + NUDO)
		_peso = _peso.clamp(zona.position, zona.end)
	_cuelga = (_peso - _nudo).normalized()


func _envion(va_: Vector3, en_el_piso: bool, dt: float) -> Vector3:
	return va_.limit_length(0.4) * exp(-(ROCE_PISO if en_el_piso else ROCE) * dt) + Vector3.DOWN * CAIDA * dt * dt


## En el piso, si ella retrocede o gira lo empuja.
func _afuera(p: Vector3) -> Vector3:
	var d := (p - arana.global_position) * Vector3(1, 0, 1)
	if d.length() >= LEJOS or absf(p.y - arana.global_position.y) > 1.0:
		return p
	var hacia := d.normalized() if d.length() > 0.1 else -(arana.global_basis.z * Vector3(1, 0, 1)).normalized()
	return p + hacia * (LEJOS - d.length()) * 0.2


## Colgando derecho, sin envión.
func _aquietar(punta: Vector3) -> void:
	_cuelga = Vector3.DOWN
	_largo = CADENA
	_nudo = punta - arana.global_basis.z * 0.5
	_peso = _nudo - arana.global_basis.z * MEDIO * _tamano
	_nudo_antes = _nudo
	_peso_antes = _peso


## Atrás, en el piso, con la cadena tirante, listo para salir.
func _juntar(k: KatanaArana, punta: Vector3) -> void:
	var s := smoothstep(0.0, 1.0, _cambio / SALE)
	var tira := _acostado(k.farol_lugar - punta)
	_cuelga = _colgaba.lerp(tira, s).normalized()
	_nudo = _desde.lerp(k.farol_lugar + Vector3(sin(_t * 31.0), 0.0, cos(_t * 37.0)) * 0.03 - tira * MEDIO * _tamano, s)


## El farol viene un poco atrás de la cadena.
func _barrer(k: KatanaArana, punta: Vector3) -> void:
	var tira := _acostado(k.farol_lugar - punta)
	if _desde_que_barrio(k) <= 0.0:
		tira = (tira - Vector3.UP.cross(tira) * 0.6).normalized()
		_estela.push_front([k.farol_lugar, _t])
	_cuelga = _cuelga.lerp(tira, 0.5).normalized()
	_nudo = k.farol_lugar - _cuelga * MEDIO * _tamano


func _acostado(d: Vector3) -> Vector3:
	return (d * Vector3(1, 0.35, 1)).normalized()


## Una hoz: ancha y clara donde va el farol, y se afina hacia atrás. El filo de afuera es por donde pasa.
func _dibujar_estela() -> void:
	while _estela and _t - _estela[-1][1] > ESTELA:
		_estela.pop_back()
	_dibujo.clear_surfaces()
	if _estela.size() < 2:
		return
	var centro := arana.global_position
	for capa: Array in [[TINTA, 1.0, 0.10, 0.0, 0], [Color("e8501c"), 1.0, 0.0, 0.02, 1], [Color("ffc24a"), 0.5, -0.05, 0.04, 2]]:
		_dibujo.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _pinturas[capa[4]])
		for i in _estela.size():
			var p: Vector3 = _estela[i][0]
			var queda: float = 1.0 - (_t - _estela[i][1]) / ESTELA
			var afuera := ((p - centro) * Vector3(1, 0, 1)).normalized()
			var ancho: float = ESTELA_ANCHO * capa[1] * sin(minf(queda * 1.15, 1.0) * PI * 0.5) * queda
			_dibujo.surface_set_color(Color(capa[0], minf(queda * 3.0, 0.9)))
			_dibujo.surface_add_vertex(p + afuera * (0.45 + capa[2]) * minf(queda * 2.0, 1.0) + Vector3.UP * capa[3])
			_dibujo.surface_set_color(Color(capa[0], minf(queda * 3.0, 0.9)))
			_dibujo.surface_add_vertex(p + afuera * (0.45 - ancho - capa[2]) * minf(queda * 2.0, 1.0) + Vector3.UP * capa[3])
		_dibujo.surface_end()


func _crecer(delta: float, k: KatanaArana) -> void:
	var meta := CHICO
	var arde := 0.0
	if va in [Va.JUNTA, Va.BARRE]:
		meta = GRANDE
		arde = 1.0
	elif va == Va.APAGADO:
		arde = -1.0
	elif k.cargando:
		arde = k.filo.carga * 0.35 + k.carga_de_veneno() * 0.65
	_tamano = move_toward(_tamano, meta, delta * (CRECE if meta > _tamano else SE_ACHICA))
	_llama = lerpf(_llama, arde, 1.0 - exp(-(14.0 if arde >= 0.0 else 3.0) * delta))


func _poner(k: KatanaArana, delta: float) -> void:
	var y := -_cuelga
	if va in [Va.SUELTO, Va.APAGADO]:  # a la rastra de costado, rueda
		var costado := Vector3.UP.cross(y)
		_lado = _lado.rotated(y, clampf(costado.dot(_peso - _peso_antes) * delta * 120.0 / (GORDO * _tamano), -0.6, 0.6))
	_lado = _lado.slide(y)
	_lado = _lado.normalized() if _lado.length() > 0.05 else y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	_suelto.global_transform = Transform3D(Basis(_lado, y, _lado.cross(y)) * Basis.from_scale(Vector3.ONE * _tamano), _nudo)
	var titila := 1.0 + 0.05 * sin(_t * 13.0) + 0.04 * sin(_t * 21.7 + 1.0)
	_papel.albedo_color = FarolGekko.PAPEL.lerp(FarolGekko.FURIA, _llama) if _llama >= 0.0 else FarolGekko.PAPEL.lerp(Color(0.32, 0.29, 0.30), -_llama)
	_luz.light_energy = (lerpf(LUZ, LUZ_FURIA, _llama) if _llama >= 0.0 else LUZ * (1.0 + _llama)) * titila
	_luz.visible = _llama > -0.97
	_llamas.global_position = _nudo + _cuelga * MEDIO * _tamano
	_llamas.emitting = va == Va.JUNTA or va == Va.BARRE and _desde_que_barrio(k) < 0.0
