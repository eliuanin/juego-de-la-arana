extends Node3D
## El cuerpo que se ve: viste el .glb al estilo del juego, lo deja respirando y le hace los gestos que
## no vienen animados (abrir la boca, agacharse, estirarse). No sabe nada de pelear.
## Su carácter es de templo: respira hondo y despacio, parpadea lento, sigue a la araña con la cabeza sin
## apurarse, casi no se inmuta cuando le pegan, saluda con una reverencia y, vencido, cierra los ojos.
## Son gestos encima de la animación: no cambian ningún tiempo de la pelea.
## Para cambiar el aspecto se reemplaza sapo.glb, mientras conserve los nombres de los materiales y huesos.

const REPOSO := "reposo"
const TINTA := {"piel": 3.2, "tambor": 2.6, "adornos": 2.0, "ojos": 2.0}
## Cuánto baja la mandíbula con la boca abierta del todo.
const MANDIBULA := 0.55
## Cuánto se agranda inflado, y de qué color se tiñe enojado.
const INFLADO := 0.24
const ENOJADO := Color(1.0, 0.70, 0.62)
## Una respiración entera, en segundos (enojado respira más corto), y cuánto se llena.
const RESPIRO := 4.6
const RESPIRO_ENOJADO := 3.0
const RESPIRO_PANZA := 0.035
## Cuánto puede girar la cabeza para seguirla, y qué tan rápido (lento: no se apura).
const CABEZA_GIRO := 0.6
const CABEZA_RAPIDEZ := 1.6
## Parpadeo lento: cuánto dura y cada cuánto, entre dos valores.
const PARPADEO := 0.5
const PARPADEO_CADA := Vector2(3.5, 7.5)
## Reverencia: cuánto se inclinan el pecho y la cabeza.
const REVERENCIA_PECHO := 0.42
const REVERENCIA_CABEZA := 0.25

## De 0 (cerrada) a 1. La persigue despacio, no salta.
var boca := 0.0
## Cuánto se aplasta (menor que 1) o se estira (mayor) a lo alto. El ancho compensa.
var estirado := 1.0
## De 0 a 1: la panza inflada.
var inflado := 0.0
## Da saltitos en el lugar, para girar.
var girando := false
## Hacia dónde mira con la cabeza, en el mundo, mientras no ataca. INF: de frente.
var mirar_a := Vector3.INF
## De 0 a 1: los ojos entrecerrados, con la mirada fija de cuando se enoja.
var entrecerrado := 0.0
## Enojado respira más corto.
var agitado := false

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
var _cabeza := -1
var _pecho := -1
var _ojos: Array[int] = []
var _respiro := 0.0
var _giro := 0.0
var _parpado := 0.0          # cuánto lleva del parpadeo en curso; < 0 = ojos abiertos
var _proximo_parpadeo := 2.0
var _ojos_cerrados := false
var _reverencia := 0.0
var _reverencia_meta := 0.0
var _encaje := 0.0
var _entrecerrado := 0.0
var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	_mandibula = _huesos.find_bone("mandibula")
	_lengua = _huesos.find_bone("lengua")
	_cabeza = _huesos.find_bone("cabeza")
	_pecho = _huesos.find_bone("pecho")
	_ojos = [_huesos.find_bone("ojo_L"), _huesos.find_bone("ojo_R")]
	_azar.randomize()
	_parpado = -1.0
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
	_gestos(delta)
	var lleno := 0.5 - 0.5 * cos(_respiro)
	var panza := 1.0 + INFLADO * _inflado * (1.0 + 0.03 * sin(_vueltas * 12.0)) + 0.10 * _temblor * sin(_vueltas * 50.0) \
		+ RESPIRO_PANZA * lleno - 0.03 * _encaje
	_vueltas += delta
	scale = Vector3(ancho * panza, _estirado * lerpf(1.0, panza, 0.5), ancho * panza)
	_paso = _paso + delta if girando or fmod(_paso, 0.3) > 0.02 else 0.0
	position.y = 0.4 * absf(sin(_paso * PI / 0.3))


## Respiración, cabeza, parpadeo y reverencia: rotaciones encima de las que dejó la animación.
func _gestos(delta: float) -> void:
	_respiro = fmod(_respiro + delta * TAU / (RESPIRO_ENOJADO if agitado else RESPIRO), TAU)
	var lleno := 0.5 - 0.5 * cos(_respiro)
	# la cabeza la sigue despacio, y vuelve al frente cuando ataca
	var meta := 0.0
	if mirar_a.is_finite():
		var l := to_local(mirar_a)
		meta = clampf(atan2(l.x, l.z), -CABEZA_GIRO, CABEZA_GIRO)
	_giro = move_toward(_giro, meta, CABEZA_RAPIDEZ * delta * maxf(absf(meta - _giro), 0.15))
	_reverencia = move_toward(_reverencia, _reverencia_meta, 0.9 * delta)
	_encaje = maxf(_encaje - delta * 1.6, 0.0)
	var inclina := ease(_reverencia, -1.8)
	var pecho := Quaternion(Vector3.LEFT, REVERENCIA_PECHO * inclina + 0.025 * lleno + 0.06 * _encaje)
	_huesos.set_bone_pose_rotation(_pecho, _huesos.get_bone_pose_rotation(_pecho) * pecho)
	var cabeza := Quaternion(Vector3.UP, _giro) * Quaternion(Vector3.LEFT, REVERENCIA_CABEZA * inclina - 0.02 * lleno)
	_huesos.set_bone_pose_rotation(_cabeza, _huesos.get_bone_pose_rotation(_cabeza) * cabeza)
	# parpadeo lento; enojado los entrecierra
	_proximo_parpadeo -= delta
	if _parpado < 0.0 and _proximo_parpadeo <= 0.0:
		_parpado = 0.0
		_proximo_parpadeo = _azar.randf_range(PARPADEO_CADA.x, PARPADEO_CADA.y)
	var cerrado := 0.0
	if _parpado >= 0.0:
		_parpado += delta
		cerrado = sin(PI * clampf(_parpado / PARPADEO, 0.0, 1.0))
		if _parpado >= PARPADEO:
			_parpado = -1.0
	_entrecerrado = move_toward(_entrecerrado, entrecerrado, delta)
	cerrado = 1.0 if _ojos_cerrados else maxf(cerrado, 0.45 * _entrecerrado)
	for ojo in _ojos:
		_huesos.set_bone_pose_scale(ojo, Vector3(1.0, 1.0 - 0.88 * cerrado, 1.0))


## Se inclina despacio y vuelve a erguirse después de "dura" segundos.
func reverencia(dura := 1.4) -> void:
	_reverencia_meta = 1.0
	get_tree().create_timer(dura, false).timeout.connect(func() -> void:
		if not _ojos_cerrados:
			_reverencia_meta = 0.0)


## Le pegaron: apenas se acomoda y suelta el aire.
func encajar() -> void:
	_encaje = 1.0


## Vencido: cierra los ojos y baja la cabeza, como meditando.
func meditar() -> void:
	_ojos_cerrados = true
	_reverencia_meta = 0.55
	mirar_a = Vector3.INF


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
	agitado = true
	entrecerrado = 1.0
	for m in _pieles:
		create_tween().tween_method(func(c: Color) -> void: m.set_shader_parameter("color", c), Color.WHITE, ENOJADO, 0.6)


func duracion(nombre: String) -> float:
	return animacion.get_animation(nombre).length


## Dónde nace la lengua, en el mundo.
func lugar_boca() -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_lengua).origin + Vector3.UP * 0.45


func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	var pintura := EstiloComic.pintura(original.albedo_texture)
	malla.material_override = pintura
	if original.resource_name == "piel":
		_pieles.append(pintura)
	EstiloComic.agregar_tinta_animada(malla, TINTA.get(original.resource_name, 2.5), 8.0)
