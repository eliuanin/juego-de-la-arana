class_name GarrasArana
extends BoneAttachment3D
## Las garras fantasma de la mantis, en la espalda de la araña: chicas mientras anda, crecen a medida que carga el
## ataque y dan los cuatro cortes de la ráfaga junto con la katana. Son las mismas de la mantis
## (jefes/mantis/hoces.glb), con sus animaciones. Es solo dibujo: el daño lo hace katana.gd.

const MODELO := preload("res://jefes/mantis/hoces.glb")
## Dónde nacen, con los ejes de la araña, y a qué altura de su modelo está ese punto.
const LUGAR := Vector3(0, 1.30, -0.12)
const NACE := Vector3(0, 1.41, -0.15)
## Tamaños, sobre el de la mantis: puestas, con el cargado lleno, y en la ráfaga. Y qué tan rápido crecen y se achican (por segundo).
const CHICAS := 0.28
const CARGADAS := 0.50
const GRANDES := 0.88
const CRECE := 2.6
const SE_ACHICA := 1.6
## La parte de la animación de la mantis que se usa, y en qué momento pega cada uno de los cuatro cortes.
const ANIMACION := "combo_largo"
const ARMADA := 1.62
const PEGA := [1.83, 2.13, 2.43, 2.97]
## Cuánto sigue la animación después del último.
const COLA := 0.20
## Cuánto tarda en pasar de flotar a armarse, y al revés.
const CAMBIA := 0.18
const LUZ := 1.1

## Quién las lleva. Sin nadie, flotan solas.
var arana: Arana
var _hoces: Node3D
var _anima: AnimationPlayer
var _huesos: Skeleton3D
var _luz := OmniLight3D.new()
var _tamano := CHICAS
var _reloj := 0.0
var _armadas := false
var _desde: Array[Quaternion] = []   # cómo estaban al cambiar
var _cambio := 1.0


static func lugar() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * CHICAS), LUGAR)


## Unas sueltas, que flotan. El origen es donde nacen.
static func suelta() -> Node3D:
	var raiz := Node3D.new()
	var hoces: Node3D = MODELO.instantiate()
	hoces.position = -NACE
	raiz.add_child(hoces)
	ModeloMantis.vestir_fantasma(hoces.find_children("*", "MeshInstance3D", true, false)[0])
	var anima: AnimationPlayer = hoces.find_children("*", "AnimationPlayer", true, false)[0]
	anima.get_animation("flotar").loop_mode = Animation.LOOP_LINEAR
	anima.play("flotar")
	return raiz


## Se las pone a la araña de este esqueleto.
static func poner(esqueleto: Skeleton3D) -> GarrasArana:
	var g := GarrasArana.new()
	g.name = "Garras"
	g.bone_name = "cuerpo"
	esqueleto.add_child(g)
	var ejes := Node3D.new()  # los de la araña, en el lugar donde nacen
	ejes.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone("cuerpo")).affine_inverse() * Transform3D(Basis.IDENTITY, LUGAR)
	g.add_child(ejes)
	g._hoces = suelta()
	ejes.add_child(g._hoces)
	g._anima = g._hoces.find_children("*", "AnimationPlayer", true, false)[0]
	g._anima.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	g._huesos = g._hoces.find_children("*", "Skeleton3D", true, false)[0]
	g._luz.light_color = ModeloMantis.VIOLETA
	g._luz.omni_range = 6.0
	g._luz.position = Vector3(0, 1.0, 0.4)
	ejes.add_child(g._luz)
	g._crecer()
	return g


func tamano() -> float:
	return _tamano


func _process(delta: float) -> void:
	if not is_instance_valid(arana) or not arana.katana:
		return
	_reloj += delta
	var k := arana.katana
	var meta := CHICAS
	if k.en_rafaga():
		meta = GRANDES
	elif k.cargando:
		meta = lerpf(lerpf(CHICAS, CARGADAS, k.filo.carga), GRANDES, k.carga_de_veneno() * 0.6)
	_tamano = move_toward(_tamano, meta, delta * (CRECE if meta > _tamano else SE_ACHICA))
	_crecer()
	_posar(delta, k)


func _crecer() -> void:
	_hoces.scale = Vector3.ONE * _tamano
	_luz.light_energy = LUZ * clampf((_tamano - CHICAS) / (GRANDES - CHICAS), 0.0, 1.0)
	_luz.visible = _luz.light_energy > 0.02


## Flotan; cargando se arman en alto, y en la ráfaga cada una llega justo cuando sale su corte.
func _posar(delta: float, k: KatanaArana) -> void:
	var armar := k.en_rafaga() or (k.cargando and k.filo.carga > 0.0)
	if armar != _armadas:
		_armadas = armar
		_desde.clear()
		for i in _huesos.get_bone_count():
			_desde.append(_huesos.get_bone_pose_rotation(i))
		_cambio = 0.0
	if not _armadas:
		_poner("flotar", fposmod(_reloj, _anima.get_animation("flotar").length))
	elif k.cargando:
		_poner(ANIMACION, ARMADA + 0.03 * sin(_reloj * 3.0))
	else:
		_poner(ANIMACION, _momento(k))
	_cambio = minf(_cambio + delta / CAMBIA, 1.0)
	if _cambio < 1.0:
		for i in _huesos.get_bone_count():
			_huesos.set_bone_pose_rotation(i, _desde[i].slerp(_huesos.get_bone_pose_rotation(i), smoothstep(0.0, 1.0, _cambio)))


func _poner(nombre: String, cuando: float) -> void:
	_anima.play(nombre)
	_anima.seek(cuando, true)


## En qué momento de la animación van, según por dónde anda el corte de la katana.
func _momento(k: KatanaArana) -> float:
	var cual := KatanaArana.RAFAGA.find(k.golpe)
	var g: Dictionary = KatanaArana.GOLPES[k.golpe]
	var t := k.momento()
	var pega: float = g.prep + g.corte * 0.5
	if t < pega:
		var antes: float = ARMADA if cual == 0 else (PEGA[cual - 1] + PEGA[cual]) * 0.5
		return lerpf(antes, PEGA[cual], clampf(t / pega, 0.0, 1.0))
	if cual < PEGA.size() - 1:
		return lerpf(PEGA[cual], (PEGA[cual] + PEGA[cual + 1]) * 0.5, clampf((t - pega) / (g.corte * 0.5 + KatanaArana.SEGUIDO), 0.0, 1.0))
	return PEGA[cual] + minf(t - pega, COLA)
