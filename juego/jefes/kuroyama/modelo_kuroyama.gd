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
## Cuánto antes se simplifica al alejarse (1 es lo normal): la malla y su tinta igual, para que no se despeguen.
const LEJOS := 0.6
## Los que se repiten solos, y los que al terminar se quedan en la última pose.
const EN_BUCLE := ["reposo", "camina", "costado", "pivota", "patalea", "reposo6", "camina6", "costado6", "pivota6"]
const QUEDA := ["cae", "cae6", "vencido"]
## A qué velocidad van los pies en el piso en cada paso (largo del paso en golpes_kuroyama.py): así no patinan. "pivota" es el
## paso en el lugar, y lo suyo va en radianes por segundo. Desde qué velocidad y desde qué giro da pasos.
const ANDA := {&"camina": 2.92, &"costado": 1.98, &"pivota": 1.6, &"camina6": 3.5, &"costado6": 2.56, &"pivota6": 1.6}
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

## Las alas de la fase 2: cuántas veces por segundo baten, cuánto, cuánto se pliegan para atrás y qué tan atrás viene la estela.
const BATE := 13.0
const BATE_ANCHO := 0.62
const BATE_ALTO := 0.22
const PLIEGA := 1.25
const ESTELA := 1.1
const AMBAR := Color(1.0, 0.66, 0.20, 0.62)
const AMBAR_ESTELA := Color(1.0, 0.80, 0.42, 0.26)
const VENAS := Color(0.42, 0.17, 0.05)

## Dónde está la punta del cuerno en el modelo parado.
const PUNTA_CUERNO := Vector3(0.0, 9.0, 2.8)

## La fase 2: en seis patas, sin el abanico y con las alas.
var bicho := false:
	set(valor):
		bicho = valor
		_mudar()
## Ya lo clavó en el borde.
var sin_abanico := false:
	set(valor):
		sin_abanico = valor
		_mudar()
## Cuánto zumban las alas ahora, de 0 a 1.
var zumba := 0.0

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
var _aletea := 0.0
var _punta := Vector3.ZERO

@onready var animador: AnimationPlayer = find_children("*", "AnimationPlayer", true, false)[0]
@onready var esqueleto: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]


func _ready() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		_mallas[String(m.name)] = [m]
		if m.name in ["alas", "estela", "venas"]:
			continue
		m.material_override = EstiloComic.pintura(original.albedo_texture, Color.WHITE, BRILLO.get(String(m.name), 0.0), BRILLO_CORTE)
		if m.name != "ojos":
			EstiloComic.agregar_tinta_animada(m, TINTA, TINTA_LEJOS)
			_mallas[String(m.name)].append(m.get_parent().get_node(m.name + "_tinta"))
	_punta = esqueleto.get_bone_global_rest(esqueleto.find_bone("cabeza")).affine_inverse() * PUNTA_CUERNO
	for n: String in ["alas", "estela", "venas"]:
		var ala := malla(n)
		var pinta := StandardMaterial3D.new()
		pinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pinta.cull_mode = BaseMaterial3D.CULL_DISABLED
		pinta.albedo_color = {"alas": AMBAR, "estela": AMBAR_ESTELA, "venas": VENAS}[n]
		if n != "venas":
			pinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ala.material_override = pinta
		if n != "alas":
			ala.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.lod_bias = LEJOS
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
	_batir(_junta)
	_junta = 0.0


## Las alas no vienen en los movimientos: ahí está solo cuánto se abren y cuánto zumban (el hueso "zumbido").
func _batir(delta: float) -> void:
	if not bicho:
		zumba = 0.0
		return
	var dice := esqueleto.get_bone_pose_position(esqueleto.find_bone("zumbido"))
	var abre := clampf(dice.x, 0.0, 1.0)
	zumba = clampf(dice.y, 0.0, 1.0)
	_aletea = fmod(_aletea + delta * BATE * TAU, TAU)
	malla("alas").visible = abre > 0.04
	malla("venas").visible = abre > 0.04
	malla("estela").visible = zumba > 0.2
	for cual: String in ["ala", "estela"]:
		var ancho := zumba * BATE_ANCHO
		var fase := _aletea - (ESTELA if cual == "estela" else 0.0)
		for l: String in ["L", "R"]:
			var lado := 1.0 if l == "L" else -1.0
			var pliega := Basis(Vector3.FORWARD, PLIEGA * (1.0 - abre) * lado)
			_girar_ala("%s1_%s" % [cual, l], Basis(Vector3.UP, (BATE_ALTO * abre + ancho * sin(fase)) * lado) * pliega, lerpf(0.6, 1.0, abre))
			_girar_ala("%s2_%s" % [cual, l], Basis(Vector3.UP, ancho * 0.7 * sin(fase - 0.9) * lado), 1.0)


## Gira ese hueso con ejes del cuerpo parado.
func _girar_ala(hueso: String, giro: Basis, grande: float) -> void:
	var h := esqueleto.find_bone(hueso)
	var suyo := esqueleto.get_bone_global_rest(h).basis.orthonormalized()
	var va := esqueleto.get_bone_rest(h).basis.orthonormalized() * (suyo.inverse() * giro * suyo)
	esqueleto.set_bone_pose_rotation(h, va.get_rotation_quaternion())
	esqueleto.set_bone_pose_scale(h, Vector3.ONE * grande)


## Da los pasos que tocan: de frente, de costado o en el lugar cuando gira. Entre uno y otro sigue con el mismo pie.
func _caminar() -> void:
	var ahora := StringName(animador.current_animation)
	var seis := "6" if bicho else ""
	var de_frente := StringName("camina" + seis)
	var de_costado := StringName("costado" + seis)
	var en_el_lugar := StringName("pivota" + seis)
	var quieto := StringName("reposo" + seis)
	var frente := absf(_suave.z) * (CAMBIA_PASO if ahora == de_frente else 1.0)
	var costado := absf(_suave.x) * (CAMBIA_PASO if ahora == de_costado else 1.0)
	var va := quieto
	var ritmo := 1.0
	if Vector2(_suave.x, _suave.z).length() > CAMINA_DESDE * (0.6 if ANDA.has(ahora) else 1.0):
		va = de_frente if frente >= costado else de_costado
		ritmo = Vector2(_suave.x, _suave.z).length() / ANDA[va] * signf(_suave.z if va == de_frente else _suave.x)
	elif absf(_gira) > PIVOTA_DESDE * (0.4 if ahora == en_el_lugar else 1.0):
		va = en_el_lugar
		ritmo = absf(_gira) / ANDA[va]
	if va != quieto:
		ritmo = clampf(absf(ritmo), 0.55, 2.2) * (1.0 if ritmo >= 0.0 else -1.0)
	if ahora != va:
		var paso := animador.current_animation_position if ANDA.has(ahora) else 0.0
		animador.play(va, MEZCLA)
		if ANDA.has(va):
			animador.seek(paso)
			animador.speed_scale = ritmo
	animador.speed_scale = lerpf(animador.speed_scale, ritmo, 0.15) if va != quieto else 1.0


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
	animador.play("reposo6" if bicho else "reposo", mezcla)


func dura(nombre: String) -> float:
	return animador.get_animation(nombre).length


## Se echa para atrás de golpe y vuelve. "lado": para el costado, de -1 a 1.
func encajar(fuerza := 1.0, lado := 0.0) -> void:
	_echando += Vector2(1.0, lado) * ECHA * fuerza * RESORTE * 0.14


## Dónde está ahora ese hueso, en el mundo. "corre" va en los ejes del hueso.
func lugar(hueso: String, corre := Vector3.ZERO) -> Vector3:
	return esqueleto.global_transform * (esqueleto.get_bone_global_pose(esqueleto.find_bone(hueso)) * corre)


## La punta del cuerno, en el mundo.
func cuerno() -> Vector3:
	return lugar("cabeza", _punta)


func malla(nombre: String) -> MeshInstance3D:
	return _mallas[nombre][0]


func _mudar() -> void:
	if _mallas.is_empty():
		return
	for m: MeshInstance3D in _mallas["delantal"]:
		m.visible = de_gala
	for m: MeshInstance3D in _mallas["flecos"]:
		m.visible = not de_gala
	for n: String in ["alas", "venas", "estela"]:
		malla(n).visible = false
	for m: MeshInstance3D in _mallas["gunbai"]:
		m.visible = not sin_abanico
	for i in PAPELES:
		esqueleto.set_bone_pose_scale(esqueleto.find_bone("papel%da" % (i + 1)), Vector3.ONE * (PAPEL_CHICO if de_gala else 1.0))
