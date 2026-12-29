class_name ModeloKuroyama
extends Node3D
## El cuerpo que se ve de Kuroyama, el escarabajo luchador de sumo: viste kuroyama.glb al estilo del juego y pasa sus
## animaciones. No sabe nada de pelear. El modelo y los movimientos se hacen en jefes/kuroyama/fuentes.

const TINTA := 2.4
const TINTA_LEJOS := 14.0
## La laca brilla con una mancha dura; la tela y el pelo, nada.
const BRILLO := {"cuerpo": 0.5, "elitros": 0.4, "gunbai": 0.35, "vientre": 0.12}
const BRILLO_CORTE := 0.93
const MEZCLA := 0.32
## Con el delantal puesto, los papeles del cordón se achican para no tapar el bordado.
const PAPELES := 5
const PAPEL_CHICO := 0.55
## Huesos y tela se calculan esta cantidad de veces por segundo, no en cada paso: es el jefe con más triángulos.
const PASO := 1.0 / 60.0
## Los que se repiten solos, y los que al terminar se quedan en la última pose.
const EN_BUCLE := ["reposo", "camina", "costado", "pivota", "patalea"]
const QUEDA := ["cae", "vencido"]
## A qué velocidad van los pies en el piso en cada paso (largo del paso en golpes_kuroyama.py): así no patinan. "pivota" es el
## paso en el lugar, y lo suyo va en radianes por segundo. Desde qué velocidad y desde qué giro da pasos.
const ANDA := {&"camina": 2.92, &"costado": 1.98, &"pivota": 1.6}
const CAMINA_DESDE := 0.3
const PIVOTA_DESDE := 0.5
## Pasa de frente a costado recién cuando le gana por esto, para no ir y venir.
const CAMBIA_PASO := 1.25
## Cuánto se echa atrás cuando le desvían un golpe o le entra uno, en radianes, y cómo vuelve (resorte).
const ECHA := 0.16
const RESORTE := 130.0
const FRENO_RESORTE := 13.0
## Cuánto se inclina para donde arranca, en radianes por cada unidad de aceleración, y hasta cuánto.
const INCLINA := 0.006
const INCLINA_TOPE := 0.07

## El delantal bordado es solo para la entrada. Para pelear van los flecos.
var de_gala := false:
	set(valor):
		de_gala = valor
		_mudar()

## A qué velocidad se mueve, en el mundo: camina solo si no está haciendo otra cosa. Y a qué rapidez va lo que hace.
var velocidad := Vector3.ZERO
var rapidez := 1.0

var _mallas := {}
var _junta := 0.0
var _libre := true          # en guardia o caminando
var _echado := Vector2.ZERO # cuánto está echado para atrás y para el costado
var _echando := Vector2.ZERO
var _suave := Vector3.ZERO  # la velocidad, en sus ejes y sin sacudones
var _gira := 0.0            # cuánto está girando
var _miraba := 0.0

@onready var animador: AnimationPlayer = find_children("*", "AnimationPlayer", true, false)[0]
@onready var esqueleto: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]


func _ready() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture, Color.WHITE, BRILLO.get(String(m.name), 0.0), BRILLO_CORTE)
		_mallas[String(m.name)] = [m]
		if m.name != "ojos":
			EstiloComic.agregar_tinta_animada(m, TINTA, TINTA_LEJOS)
			_mallas[String(m.name)].append(m.get_parent().get_node(m.name + "_tinta"))
	for cual: String in EN_BUCLE:
		animador.get_animation(cual).loop_mode = Animation.LOOP_LINEAR
	animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animador.animation_finished.connect(func(cual: StringName) -> void:
		if String(cual) not in QUEDA:
			en_guardia())
	animador.play("reposo")
	_mudar()


func _physics_process(delta: float) -> void:
	var va := global_basis.inverse() * velocidad
	var suave := _suave.lerp(va, 1.0 - exp(-10.0 * delta))
	var empuje := (suave - _suave) / delta
	_suave = suave
	var mira := (get_parent() as Node3D).global_rotation.y
	_gira = lerpf(_gira, angle_difference(_miraba, mira) / delta, 1.0 - exp(-10.0 * delta))
	_miraba = mira
	var busca := Vector2(-empuje.z, -empuje.x) * INCLINA
	_echando += ((busca.limit_length(INCLINA_TOPE) - _echado) * RESORTE - _echando * FRENO_RESORTE) * delta
	_echado += _echando * delta
	rotation = Vector3(-_echado.x, 0.0, _echado.y)
	_junta += delta
	if _junta < PASO - 0.0001:
		return
	if _libre:
		_caminar()
	animador.advance(_junta * rapidez)
	_junta = 0.0


## Da los pasos que tocan: de frente, de costado o en el lugar cuando gira. Entre uno y otro sigue con el mismo pie.
func _caminar() -> void:
	var ahora := StringName(animador.current_animation)
	var frente := absf(_suave.z) * (CAMBIA_PASO if ahora == &"camina" else 1.0)
	var costado := absf(_suave.x) * (CAMBIA_PASO if ahora == &"costado" else 1.0)
	var va := &"reposo"
	var ritmo := 1.0
	if Vector2(_suave.x, _suave.z).length() > CAMINA_DESDE * (0.6 if ANDA.has(ahora) else 1.0):
		va = &"camina" if frente >= costado else &"costado"
		ritmo = Vector2(_suave.x, _suave.z).length() / ANDA[va] * signf(_suave.z if va == &"camina" else _suave.x)
	elif absf(_gira) > PIVOTA_DESDE * (0.4 if ahora == &"pivota" else 1.0):
		va = &"pivota"
		ritmo = absf(_gira) / ANDA[va]
	if va != &"reposo":
		ritmo = clampf(absf(ritmo), 0.55, 2.2) * (1.0 if ritmo >= 0.0 else -1.0)
	if ahora != va:
		var paso := animador.current_animation_position if ANDA.has(ahora) else 0.0
		animador.play(va, MEZCLA)
		if ANDA.has(va):
			animador.seek(paso)
			animador.speed_scale = ritmo
	animador.speed_scale = lerpf(animador.speed_scale, ritmo, 0.15) if va != &"reposo" else 1.0


func gesto(nombre: String) -> void:
	hacer(nombre, MEZCLA)


## Hace un movimiento (jefes/kuroyama/fuentes/golpes_kuroyama.py), desde ese momento.
func hacer(nombre: String, mezcla := 0.1, desde := 0.0) -> void:
	_libre = false
	animador.speed_scale = 1.0
	if animador.current_animation == nombre:
		animador.stop(true)
	animador.play(nombre, mezcla)
	animador.seek(desde)


## Deja lo que estaba haciendo y vuelve a la guardia.
func en_guardia(mezcla := MEZCLA) -> void:
	_libre = true
	animador.speed_scale = 1.0
	animador.play("reposo", mezcla)


func dura(nombre: String) -> float:
	return animador.get_animation(nombre).length


## Se echa para atrás de golpe y vuelve. "lado": para el costado, de -1 a 1.
func encajar(fuerza := 1.0, lado := 0.0) -> void:
	_echando += Vector2(1.0, lado) * ECHA * fuerza * RESORTE * 0.14


## Dónde está ahora ese hueso, en el mundo. "corre" va en los ejes del hueso.
func lugar(hueso: String, corre := Vector3.ZERO) -> Vector3:
	return esqueleto.global_transform * (esqueleto.get_bone_global_pose(esqueleto.find_bone(hueso)) * corre)


func malla(nombre: String) -> MeshInstance3D:
	return _mallas[nombre][0]


func _mudar() -> void:
	if _mallas.is_empty():
		return
	for m: MeshInstance3D in _mallas["delantal"]:
		m.visible = de_gala
	for m: MeshInstance3D in _mallas["flecos"]:
		m.visible = not de_gala
	for i in PAPELES:
		esqueleto.set_bone_pose_scale(esqueleto.find_bone("papel%da" % (i + 1)), Vector3.ONE * (PAPEL_CHICO if de_gala else 1.0))
