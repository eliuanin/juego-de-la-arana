class_name FarolArana
extends BoneAttachment3D
## El farol del gekko, colgado de una caña de bambú atada al lomo de la araña. Mientras anda se hamaca y alumbra un poco.
## Cargando crece la llama; después se descuelga, lo revolea con un hilo de seda atado a la punta de la katana y lo estrella.
## Es solo dibujo: el daño es combate/farolazo.gd, y los tiempos, el golpe FAROLAZO de arana/katana.gd.
## Los modelos salen de terrario/fuentes/trofeos/gekko.py.

const MODELO := preload("res://trofeos/farol.glb")
const CANA := preload("res://trofeos/cana_farol.glb")
const PINTURA := preload("res://jefes/gekko/gekko_gekko_puesto.jpg")
## La punta de la caña, con los ejes de la araña. Está también en gekko.py (PUNTA_CANA).
const PUNTA := Vector3(0, 2.70, -2.55)
## Tamaños, sobre el del gekko: colgado, y en el ataque. Y qué tan rápido crece y se achica (por segundo).
const CHICO := 0.44
const GRANDE := 0.78
const CRECE := 2.2
const SE_ACHICA := 1.0
## Del nudo al medio del farol, y al fondo, en su tamaño.
const MEDIO := 1.05
const FONDO := 1.75
## Colgado: qué tan largo es el hilo, cuánto pesa, cuánto se frena y hasta qué ángulo se hamaca.
const HILO := 0.10
const CAIDA := 32.0
const ROCE := 3.0
const HAMACA := 0.55
## El revoleo: a qué distancia de la punta de la katana va el nudo, y cuánto baja.
const VUELO := 2.0
const BAJA := 0.75
## Cuánto tarda en descolgarse, en qué parte de la vuelta del golpe queda en el piso, y cuánto tarda en volver.
const SALE := 0.28
const QUEDA := 0.30
const VUELVE := 0.34
## Al morir la araña, con qué envión cae al costado de ella.
const RUEDA := 5.0
const LUZ := 0.40
const LUZ_FURIA := 0.95
const ALCANCE := 7.0

enum Va { COLGADO, REVOLEA, CAE, VUELVE, APAGADO }

## Quién lo lleva.
var arana: Arana
var va := Va.COLGADO
var _suelto: Node3D
var _papel: StandardMaterial3D
var _luz: OmniLight3D
var _hilo := MeshInstance3D.new()
var _llamas := CPUParticles3D.new()
var _tamano := CHICO
var _llama := 0.0
var _nudo := Vector3.INF     # dónde está el nudo de arriba, en el mundo
var _peso := Vector3.ZERO     # el medio del farol, colgado: dónde está y dónde estaba en el paso de antes
var _antes := Vector3.ZERO
var _baja := 0.0             # con qué velocidad cae al morir la araña
var _cuelga := Vector3.DOWN  # para dónde queda el farol desde el nudo
var _desde := Vector3.ZERO   # dónde estaba, y para dónde colgaba, al cambiar de estado
var _colgaba := Vector3.DOWN
var _cambio := 0.0           # segundos desde que cambió
var _t := 0.0
var _cae_a := 0.0            # la altura del piso donde cae al morir la araña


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
	var cana: Node3D = CANA.instantiate()
	EstiloMundo.vestir(cana)
	cana.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone("abdomen")).affine_inverse()
	f.add_child(cana)
	return f


func _ready() -> void:
	_suelto = suelto()
	_suelto.top_level = true
	add_child(_suelto)
	_luz = _suelto.get_node("luz")
	_papel = (_suelto.get_child(0).get_node("papel") as MeshInstance3D).get_surface_override_material(0)
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.028
	tubo.bottom_radius = 0.028
	tubo.height = 1.0
	tubo.radial_segments = 6
	_hilo.mesh = tubo
	_hilo.material_override = EstiloMundo.material("seda")
	_hilo.top_level = true
	_hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hilo)
	_armar_llamas()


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


## La araña murió: se corta el hilo, cae y se apaga.
func apagar() -> void:
	_cambiar(Va.APAGADO)
	_baja = 0.0
	_cae_a = Farolazo.piso(arana, _nudo).y if is_instance_valid(arana) and _nudo.is_finite() else 0.0
	Sonidos.tocar(self, "tela_tira", -4.0, 0.7)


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
	var punta := arana.lugar_farol().origin
	if not _nudo.is_finite() or (va == Va.COLGADO and _nudo.distance_to(punta) > 4.0):  # recién puesto, o cambió de lugar de golpe
		_aquietar(punta)
	_mirar_estado(k)
	match va:
		Va.COLGADO:
			_colgar(delta, punta)
		Va.REVOLEA:
			_revolear(k)
		Va.CAE:
			_caer(k)
		Va.VUELVE:
			var s := smoothstep(0.0, 1.0, _cambio / VUELVE)
			_nudo = _desde.lerp(punta + Vector3.DOWN * HILO, s) + Vector3.UP * sin(s * PI) * 1.2
			_cuelga = _colgaba.slerp(Vector3.DOWN, s) if _colgaba.dot(Vector3.DOWN) > -0.99 else Vector3.DOWN
			if s >= 1.0:
				_aquietar(punta)
				va = Va.COLGADO
		Va.APAGADO:
			_desplomarse(delta)
	_crecer(delta, k)
	_poner(k, punta)


func _mirar_estado(k: KatanaArana) -> void:
	if va == Va.APAGADO:
		return
	var pega := k.golpe == KatanaArana.FAROLAZO
	var baja: bool = pega and not k.cargando and k.momento() >= KatanaArana.GOLPES[KatanaArana.FAROLAZO].prep
	if pega and not baja and va in [Va.COLGADO, Va.VUELVE]:
		_cambiar(Va.REVOLEA)
	elif baja and va == Va.REVOLEA:
		_cambiar(Va.CAE)
	elif not pega and va == Va.REVOLEA or va == Va.CAE and (not pega or _en_el_piso(k) > QUEDA):
		_cambiar(Va.VUELVE)


## Segundos desde que se estrelló.
func _en_el_piso(k: KatanaArana) -> float:
	var g: Dictionary = KatanaArana.GOLPES[KatanaArana.FAROLAZO]
	return k.momento() - g.prep - g.corte


## Un péndulo: el peso está en el medio del farol, y lo arrastra la punta de la caña.
func _colgar(delta: float, punta: Vector3) -> void:
	var largo := HILO + MEDIO * _tamano
	var pasos := maxi(ceili(delta * 120.0), 1)
	var dt := delta / pasos
	for i in pasos:
		var ahora := _peso
		_peso += (_peso - _antes) * exp(-ROCE * dt) + Vector3.DOWN * CAIDA * dt * dt
		_antes = ahora
		_peso = punta + (_peso - punta).normalized() * largo
	var hacia := (_peso - punta).normalized()
	if hacia.angle_to(Vector3.DOWN) > HAMACA:
		var eje := Vector3.DOWN.cross(hacia)
		hacia = Vector3.DOWN.rotated(eje.normalized() if eje.length() > 0.001 else Vector3.RIGHT, HAMACA)
		_peso = punta + hacia * largo
	_cuelga = hacia
	_nudo = punta + hacia * HILO


## Quieto, colgando derecho.
func _aquietar(punta: Vector3) -> void:
	_cuelga = Vector3.DOWN
	_nudo = punta + Vector3.DOWN * HILO
	_peso = punta + Vector3.DOWN * (HILO + MEDIO * _tamano)
	_antes = _peso


## En círculo alrededor de la punta de la katana, tirando para afuera.
func _revolear(k: KatanaArana) -> void:
	var mano := k.filo.punta()
	var frente := arana.global_basis.orthonormalized()
	var afuera := frente * Vector3(sin(k.farol_giro), 0.0, cos(k.farol_giro))
	var meta := mano + afuera * VUELO + Vector3.DOWN * BAJA
	var s := smoothstep(0.0, 1.0, _cambio / SALE)
	_nudo = _desde.lerp(meta, s)
	_cuelga = _colgaba.lerp((meta - mano).normalized(), s).normalized()


## Pasa por arriba y baja derecho al blanco.
func _caer(k: KatanaArana) -> void:
	var g: Dictionary = KatanaArana.GOLPES[KatanaArana.FAROLAZO]
	var s := clampf((k.momento() - g.prep) / g.corte, 0.0, 1.0)
	s = s * s * (2.0 - s)
	var fin := k.farol_blanco + Vector3.UP * (0.45 + FONDO * _tamano * 0.35)
	var arriba := (_desde + fin) * 0.5
	arriba.y = maxf(_desde.y, fin.y) + 2.2
	_nudo = _desde.lerp(arriba, s).lerp(arriba.lerp(fin, s), s)
	var hacia := (k.farol_blanco - arana.global_position) * Vector3(1, 0, 1)
	var echado := (hacia.normalized() * 0.9 + Vector3.DOWN * 0.45).normalized()
	_cuelga = _colgaba.lerp(echado, s).normalized()


func _desplomarse(delta: float) -> void:
	_baja -= 22.0 * delta
	var s := clampf(_cambio / 0.8, 0.0, 1.0)
	var de_costado := (arana.global_basis.x * Vector3(1, 0, 1)).normalized()
	_nudo += (Vector3.UP * _baja + de_costado * RUEDA * (1.0 - s)) * delta
	_nudo = _nudo.clamp(Terrario.INTERIOR.position + Vector3(1, 0, 1), Terrario.INTERIOR.end - Vector3(1, 0, 1))
	_cuelga = Vector3.DOWN.slerp((de_costado + Vector3.DOWN * 0.12).normalized(), s * s)
	var apoya := _cae_a + lerpf(FONDO, 0.62, s * s) * _tamano
	if _nudo.y < apoya:
		_nudo.y = apoya
		_baja = maxf(-_baja * 0.25, 0.0) if _baja < -1.5 else 0.0


func _crecer(delta: float, k: KatanaArana) -> void:
	var meta := CHICO
	var arde := 0.0
	if va in [Va.REVOLEA, Va.CAE]:
		meta = GRANDE
		arde = 1.0
	elif va == Va.APAGADO:
		arde = -1.0
	elif k.cargando:
		arde = k.filo.carga * 0.35 + k.carga_de_veneno() * 0.65
	_tamano = move_toward(_tamano, meta, delta * (CRECE if meta > _tamano else SE_ACHICA))
	_llama = lerpf(_llama, arde, 1.0 - exp(-(14.0 if arde >= 0.0 else 3.0) * delta))


func _poner(k: KatanaArana, punta: Vector3) -> void:
	var y := -_cuelga
	var x := y.cross(arana.global_basis.z)
	x = x.normalized() if x.length() > 0.05 else y.cross(arana.global_basis.x).normalized()
	_suelto.global_transform = Transform3D(Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3.ONE * _tamano), _nudo)
	var titila := 1.0 + 0.05 * sin(_t * 13.0) + 0.04 * sin(_t * 21.7 + 1.0)
	_papel.albedo_color = FarolGekko.PAPEL.lerp(FarolGekko.FURIA, _llama) if _llama >= 0.0 else FarolGekko.PAPEL.lerp(Color(0.32, 0.29, 0.30), -_llama)
	_luz.light_energy = (lerpf(LUZ, LUZ_FURIA, _llama) if _llama >= 0.0 else LUZ * (1.0 + _llama)) * titila
	_luz.visible = _llama > -0.97
	_llamas.global_position = _nudo + _cuelga * MEDIO * _tamano
	_llamas.emitting = va == Va.REVOLEA or va == Va.CAE and _en_el_piso(k) < 0.0
	# el hilo: de la caña, o de la punta de la katana. Al volver lo recoge la caña
	var de := punta
	if va in [Va.REVOLEA, Va.CAE]:
		de = punta.lerp(k.filo.punta(), smoothstep(0.0, 1.0, _cambio / SALE) if va == Va.REVOLEA else 1.0)
	var d := _nudo - de
	_hilo.visible = va != Va.APAGADO and d.length() > 0.02
	if _hilo.visible:
		var eje := d.normalized()
		var lado := eje.cross(Vector3.RIGHT if absf(eje.x) < 0.9 else Vector3.BACK).normalized()
		_hilo.global_transform = Transform3D(Basis(lado, eje * d.length(), lado.cross(eje)), (de + _nudo) * 0.5)
