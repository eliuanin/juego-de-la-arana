extends Node3D
## El cuerpo que se ve: viste el .glb al estilo del juego, lo deja respirando y le hace los gestos que
## no vienen animados (abrir la boca, agacharse, estirarse). No sabe nada de pelear.
## Para cambiar el aspecto se reemplaza sapo.glb, mientras conserve los nombres de los materiales y huesos.

const REPOSO := "reposo"
const TINTA := {"piel": 3.2, "tambor": 2.6, "adornos": 2.0, "ojos": 2.0}
## Cuánto baja la mandíbula con la boca abierta del todo.
const MANDIBULA := 0.55
## Cuánto se agranda inflado, y de qué color se tiñe enojado.
const INFLADO := 0.36
const ENOJADO := Color(1.0, 0.70, 0.62)

## De 0 (cerrada) a 1. La persigue despacio, no salta.
var boca := 0.0
## Cuánto se aplasta (menor que 1) o se estira (mayor) a lo alto. El ancho compensa.
var estirado := 1.0
## De 0 a 1: la panza inflada.
var inflado := 0.0
## Da saltitos en el lugar, para girar.
var girando := false

var animacion: AnimationPlayer
var _huesos: Skeleton3D
var _mandibula := -1
var _lengua := -1
var _boca := 0.0
var _estirado := 1.0
var _paso := 0.0
var _inflado := 0.0
var _temblor := 0.0
var _vueltas := 0.0
var _pieles: Array[ShaderMaterial] = []


func _ready() -> void:
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	_mandibula = _huesos.find_bone("mandibula")
	_lengua = _huesos.find_bone("lengua")
	animacion = find_children("*", "AnimationPlayer", true, false)[0]
	animacion.get_animation(REPOSO).loop_mode = Animation.LOOP_LINEAR
	animacion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL  # para sumarle los gestos encima
	animacion.play(REPOSO)


func _physics_process(delta: float) -> void:
	animacion.advance(delta)
	_boca = move_toward(_boca, boca, 5.0 * delta)
	if _boca > 0.0:
		_huesos.set_bone_pose_rotation(_mandibula, _huesos.get_bone_pose_rotation(_mandibula) * Quaternion(Vector3.LEFT, MANDIBULA * _boca))
	_estirado = lerpf(_estirado, estirado, 1.0 - exp(-14.0 * delta))
	var ancho := 1.0 / sqrt(_estirado)
	_inflado = lerpf(_inflado, inflado, 1.0 - exp(-7.0 * delta))
	_temblor = maxf(_temblor - delta * 3.0, 0.0)
	var panza := 1.0 + INFLADO * _inflado * (1.0 + 0.03 * sin(_vueltas * 12.0)) + 0.10 * _temblor * sin(_vueltas * 50.0)
	_vueltas += delta
	scale = Vector3(ancho * panza, _estirado * lerpf(1.0, panza, 0.5), ancho * panza)
	_paso = _paso + delta if girando or fmod(_paso, 0.3) > 0.02 else 0.0
	position.y = 0.28 * absf(sin(_paso * PI / 0.3))


## Un golpe entero, y vuelve solo a respirar.
func golpear(nombre: String, rapidez := 1.0) -> void:
	animacion.stop(true)  # si es el mismo golpe otra vez, arranca de nuevo
	animacion.play(nombre, 0.15 / rapidez, rapidez)
	animacion.queue(REPOSO)


func descansar() -> void:
	animacion.play(REPOSO, 0.4)
	boca = 0.0
	estirado = 1.0
	inflado = 0.0
	girando = false


## Le rebotó un corte.
func temblar() -> void:
	_temblor = 1.0


## Se pone colorado, y queda así.
func enojarse() -> void:
	for m in _pieles:
		create_tween().tween_method(func(c: Color) -> void: m.set_shader_parameter("color", c), Color.WHITE, ENOJADO, 0.6)


func duracion(nombre: String) -> float:
	return animacion.get_animation(nombre).length


## Dónde nace la lengua, en el mundo.
func lugar_boca() -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_lengua).origin + Vector3.UP * 0.3


func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	var pintura := EstiloComic.pintura(original.albedo_texture)
	malla.material_override = pintura
	if original.resource_name == "piel":
		_pieles.append(pintura)
	EstiloComic.agregar_tinta_animada(malla, TINTA.get(original.resource_name, 2.5), 8.0)
