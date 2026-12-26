extends Node3D
## El cuerpo que se ve: viste el .glb al estilo del juego, pasa sus animaciones y les suma encima gestos
## chicos (respirar, parpadear, seguirla con la cabeza, acomodarse). No sabe nada de pelear.
## Su carácter es de templo: respira hondo y despacio, parpadea lento, sigue a la araña con la cabeza sin
## apurarse, casi no se inmuta cuando le pegan, saluda con una reverencia y, vencido, cierra los ojos.
## Las animaciones se hacen en jefes/sapo/fuentes/movimientos.py; cuándo va cada una lo decide sapo.gd.
## Para cambiar el aspecto se reemplaza sapo.glb, mientras conserve los nombres de los materiales y huesos.

const REPOSO := "reposo"
const GIRAR := "girar"
const BUCLES: Array[String] = [REPOSO, GIRAR, "lengua_tira", "mareado", "inflado"]
## Cuánto tarda en pasar de una animación a la otra, si no se pide otra cosa.
const MEZCLA := 0.15
const TINTA := {"piel": 3.2, "tambor": 2.6, "adornos": 2.0, "ojos": 2.0}
## Cuánto se agranda inflado, y de qué color se tiñe enojado.
const INFLADO := 0.20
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

## Cuánto se aplasta (menor que 1) o se estira (mayor) a lo alto. El ancho compensa.
var estirado := 1.0
## De 0 a 1: la panza inflada.
var inflado := 0.0
## Da pasos en el lugar, para girar. Solo se ve si no está haciendo otra cosa.
var girando := false
## Hacia dónde mira con la cabeza, en el mundo, mientras no ataca. INF: de frente.
var mirar_a := Vector3.INF
## De 0 a 1: los ojos entrecerrados, con la mirada fija de cuando se enoja.
var entrecerrado := 0.0
## Enojado respira más corto.
var agitado := false

## De 1 a 0: cuánto le queda de vida cuando se vuelve piedra. En 0 no se mueve más.
var vivo := 1.0
## Los párpados: media bola que baja por delante del ojo. Radio, y desde qué ángulo hasta cuál.
const PARPADO_RADIO := 0.505
const PARPADO_BAJA := Vector2(-1.45, 0.50)
const PARPADO_TARDA := 1.6
const PARPADO_COLOR := Color("7d7f41")

## Mientras la lanza no se le ve también la de adentro de la boca.
var lengua_afuera := false

var animacion: AnimationPlayer
var _huesos: Skeleton3D
var _lengua := -1
var _estirado := 1.0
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
var _parpados: Array[Node3D] = []
var _baja_parpado := 0.0
var _encaje := 0.0
var _entrecerrado := 0.0
var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	_lengua = _huesos.find_bone("lengua")
	_cabeza = _huesos.find_bone("cabeza")
	_pecho = _huesos.find_bone("pecho")
	_ojos = [_huesos.find_bone("ojo_L"), _huesos.find_bone("ojo_R")]
	_azar.randomize()
	_parpado = -1.0
	animacion = find_children("*", "AnimationPlayer", true, false)[0]
	for nombre in BUCLES:
		animacion.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	animacion.playback_default_blend_time = MEZCLA
	animacion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL  # para sumarle los gestos encima
	animacion.play(REPOSO)


func _physics_process(delta: float) -> void:
	delta *= vivo
	if vivo > 0.0:
		_caminar()
	_huesos.reset_bone_poses()  # los gestos se suman a la animación, no a los del cuadro anterior
	animacion.advance(_sin_pasarse(delta))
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


## Entre quieto y dando pasos, según esté girando.
func _caminar() -> void:
	var ahora := animacion.current_animation
	if girando and ahora == REPOSO:
		animacion.play(GIRAR)
	elif not girando and ahora == GIRAR:
		animacion.play(REPOSO, 0.25)


## Una animación que no tiene otra detrás se queda en su último cuadro.
func _sin_pasarse(delta: float) -> float:
	var nombre := animacion.current_animation
	if nombre in BUCLES or not animacion.get_queue().is_empty():
		return delta
	var falta := animacion.current_animation_length - animacion.current_animation_position - 0.001
	return minf(delta, maxf(falta, 0.0) / animacion.get_playing_speed())


## Respiración, cabeza y parpadeo: rotaciones encima de las que dejó la animación.
func _gestos(delta: float) -> void:
	_respiro = fmod(_respiro + delta * TAU / (RESPIRO_ENOJADO if agitado else RESPIRO), TAU)
	var lleno := 0.5 - 0.5 * cos(_respiro)
	# la cabeza la sigue despacio, y vuelve al frente cuando ataca
	var meta := 0.0
	if mirar_a.is_finite() and animacion.current_animation in [REPOSO, GIRAR]:
		var l := to_local(mirar_a)
		meta = clampf(atan2(l.x, l.z), -CABEZA_GIRO, CABEZA_GIRO)
	_giro = move_toward(_giro, meta, CABEZA_RAPIDEZ * delta * maxf(absf(meta - _giro), 0.15))
	_encaje = maxf(_encaje - delta * 1.6, 0.0)
	var pecho := Quaternion(Vector3.LEFT, 0.025 * lleno + 0.06 * _encaje)
	_huesos.set_bone_pose_rotation(_pecho, _huesos.get_bone_pose_rotation(_pecho) * pecho)
	var cabeza := Quaternion(Vector3.UP, _giro) * Quaternion(Vector3.LEFT, -0.02 * lleno)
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
	cerrado = 0.0 if _parpados else maxf(cerrado, 0.45 * _entrecerrado)
	if lengua_afuera:  # la que cuelga de la boca se guarda: la que se ve es la lanzada (lengua.gd)
		_huesos.set_bone_pose_scale(_lengua, Vector3.ONE * 0.01)
	if _parpados:
		_baja_parpado = minf(_baja_parpado + delta / PARPADO_TARDA, 1.0)
		for p in _parpados:
			p.rotation.x = lerpf(PARPADO_BAJA.x, PARPADO_BAJA.y, smoothstep(0.0, 1.0, _baja_parpado))
	for ojo in _ojos:
		_huesos.set_bone_pose_scale(ojo, Vector3(1.0, 1.0 - 0.88 * cerrado, 1.0))


## Pasa una animación y después sigue con "despues". Vacío: se queda en el último cuadro.
## "desde" la arranca ya empezada, en segundos de la animación.
func hacer(nombre: String, despues := REPOSO, mezcla := MEZCLA, rapidez := 1.0, desde := 0.0) -> void:
	animacion.clear_queue()
	if animacion.current_animation == nombre:
		animacion.stop(true)  # si es la misma otra vez, arranca de nuevo
	animacion.play(nombre, mezcla / rapidez, rapidez)
	if desde > 0.0:
		animacion.seek(desde)
	if despues != "":
		animacion.queue(despues)


## Le pegaron: apenas se acomoda y suelta el aire.
func encajar() -> void:
	_encaje = 1.0


## Vencido: tambalea, se sienta y baja la cabeza con los ojos cerrados, como meditando. Queda así.
func meditar() -> void:
	descansar()
	hacer("vencido", "")
	_poner_parpados()
	mirar_a = Vector3.INF


## Media bola del color de la piel en cada ojo, que gira hasta taparlo.
func _poner_parpados() -> void:
	if _parpados:
		return
	for ojo in _ojos:
		var union := BoneAttachment3D.new()
		union.bone_idx = ojo
		_huesos.add_child(union)
		var bola := SphereMesh.new()
		bola.radius = PARPADO_RADIO
		bola.height = PARPADO_RADIO
		bola.is_hemisphere = true
		bola.radial_segments = 28
		bola.rings = 12
		var m := MeshInstance3D.new()
		m.name = "Parpado"
		m.mesh = bola
		m.material_override = EstiloComic.pintura(null, PARPADO_COLOR)
		var ejes := Node3D.new()  # los del modelo: arriba es arriba y el frente es el frente
		ejes.basis = _huesos.get_bone_global_rest(ojo).basis.orthonormalized().inverse()
		union.add_child(ejes)
		ejes.add_child(m)
		EstiloComic.agregar_tinta(m, 0, 2.6, 8.0)
		m.rotation.x = PARPADO_BAJA.x
		_parpados.append(m)


## Un golpe suave en el tambor, sin levantar las manos: apenas se le mueve la panza.
func latir() -> void:
	_temblor = 0.45


## Suelta lo que esté haciendo y vuelve a respirar.
func descansar() -> void:
	animacion.clear_queue()
	animacion.play(REPOSO, 0.4)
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


## Arriba de la cabeza y arriba del tambor, en el mundo: donde se para la ranita (muerte_sapo.gd).
func lugar_cabeza() -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_cabeza) * Vector3(0, 1.6, 0)


func lugar_tambor() -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone("tambor_2")).origin


## Dónde está una mano ("L" o "R"), en el mundo.
func lugar_mano(lado: String) -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone("mano_" + lado)) * Vector3(0, 0.4, 0)


func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	var pintura := EstiloComic.pintura(original.albedo_texture)
	malla.material_override = pintura
	if original.resource_name == "piel":
		_pieles.append(pintura)
	EstiloComic.agregar_tinta_animada(malla, TINTA.get(original.resource_name, 2.5), 8.0)
