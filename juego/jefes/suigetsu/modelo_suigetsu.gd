class_name ModeloSuigetsu
extends Node3D
## El cuerpo que se ve de uno de los dos peces de Suigetsu (getsu.glb, el blanco, o sui.glb, el negro): lo viste al estilo
## del juego y pasa sus animaciones. No sabe nada de pelear. Los modelos y los movimientos se hacen en jefes/suigetsu/fuentes.

const TINTA := 2.4
const TINTA_LEJOS := 20.0
const BRILLO := {"cuerpo": 0.4, "agallas": 0.4, "adorno": 0.35}
const BRILLO_CORTE := 0.93
const MEZCLA := 0.3
## Huesos y telas se calculan esta cantidad de veces por segundo, no en cada paso.
const PASO := 1.0 / 60.0
const EN_BUCLE := ["reposo", "nada"]
## El rojo de las agallas abiertas: es lo único rojo del pez, y quiere decir que ese ataque no se desvía.
const ROJO := Color(1.0, 0.10, 0.07)
## Entre estos dos ángulos (en radianes) la tapa de la agalla pasa de su color al rojo.
const AGALLA_DESDE := 0.25
const AGALLA_HASTA := 0.75

## Nada en vez de flotar en el lugar.
var nadando := false:
	set(valor):
		nadando = valor
		if is_node_ready() and _libre:
			en_guardia()
var rapidez := 1.0
## Cuánto están abiertas las agallas ahora, de 0 a 1.
var abiertas := 0.0

var _mallas := {}
var _junta := 0.0
var _libre := true
var _agalla := -1
var _cerrada := Quaternion.IDENTITY

@onready var animador: AnimationPlayer = find_children("*", "AnimationPlayer", true, false)[0]
@onready var esqueleto: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]


func _ready() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture, Color.WHITE, BRILLO.get(String(m.name), 0.0), BRILLO_CORTE)
		_mallas[String(m.name)] = m
		if m.name != "ojos":
			EstiloComic.agregar_tinta_animada(m, TINTA, TINTA_LEJOS)
	(malla("agallas").material_override as ShaderMaterial).set_shader_parameter("color_palido", ROJO)
	_agalla = esqueleto.find_bone("agalla_L")
	_cerrada = esqueleto.get_bone_rest(_agalla).basis.get_rotation_quaternion()
	for cual: String in EN_BUCLE:
		animador.get_animation(cual).loop_mode = Animation.LOOP_LINEAR
	animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animador.animation_finished.connect(func(_cual: StringName) -> void: en_guardia())
	en_guardia(0.0)


func _physics_process(delta: float) -> void:
	_junta += delta
	if _junta < PASO - 0.0001:
		return
	animador.advance(_junta * rapidez)
	_junta = 0.0
	var ahora := smoothstep(AGALLA_DESDE, AGALLA_HASTA, _cerrada.angle_to(esqueleto.get_bone_pose_rotation(_agalla)))
	if not is_equal_approx(ahora, abiertas):
		abiertas = ahora
		(malla("agallas").material_override as ShaderMaterial).set_shader_parameter("palidez", abiertas)


## Hace un movimiento (jefes/suigetsu/fuentes/movimientos_suigetsu.py) y vuelve solo a flotar.
func hacer(nombre: String, mezcla := 0.12) -> void:
	_libre = false
	if animador.current_animation == nombre:
		animador.stop(true)
	animador.play(nombre, mezcla)


func en_guardia(mezcla := MEZCLA) -> void:
	_libre = true
	animador.play("nada" if nadando else "reposo", mezcla)


func tiene(nombre: String) -> bool:
	return animador.has_animation(nombre)


func malla(nombre: String) -> MeshInstance3D:
	return _mallas[nombre]
