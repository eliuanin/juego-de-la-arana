class_name ModeloTsuchigumo
extends Node3D
## El cuerpo que se ve de la tsuchigumo: lo viste al estilo del juego y pasa sus animaciones. No sabe nada de pelear.
## El modelo y los movimientos se hacen en jefes/tsuchigumo/fuentes.

const TINTA := 2.4
const TINTA_LEJOS := 20.0
const BRILLO := {"cuerpo": 0.15, "katana": 0.5, "mascara_blanca": 0.25, "mascara_negra": 0.35, "ojos_blanca": 0.4, "ojos_negra": 0.4}
const BRILLO_CORTE := 0.93
const MEZCLA := 0.3
## Huesos se calculan esta cantidad de veces por segundo, no en cada paso.
const PASO := 1.0 / 60.0
const EN_BUCLE := ["reposo", "camina", "guardia", "camina2"]
## En qué momento de "arranca" la máscara blanca se vuelve negra: cuando agarra la katana.
const CAMBIA_MASCARA := 2.35

## Fase 1: la katana clavada y la máscara blanca. Fase 2: la katana en las patas y la máscara negra.
var fase := 1
var caminando := false:
	set(valor):
		caminando = valor
		if is_node_ready() and _libre:
			en_guardia()

var _mallas := {}
var _junta := 0.0
var _libre := true

@onready var animador: AnimationPlayer = find_children("*", "AnimationPlayer", true, false)[0]
@onready var esqueleto: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]


func _ready() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var nombre := String(m.name)
		var original: BaseMaterial3D = m.mesh.surface_get_material(0)
		m.material_override = EstiloComic.pintura(original.albedo_texture, Color.WHITE, BRILLO.get(nombre, 0.0), BRILLO_CORTE)
		_mallas[nombre] = m
		# los pelos y lo pintado en la máscara van sin borde, que si no son una mancha negra
		if not (nombre == "pelos" or nombre.begins_with("ojos")):
			EstiloComic.agregar_tinta_animada(m, TINTA, TINTA_LEJOS)
	for cual: String in EN_BUCLE:
		animador.get_animation(cual).loop_mode = Animation.LOOP_LINEAR
	animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animador.animation_finished.connect(func(cual: StringName) -> void:
		if cual == &"arranca":
			poner_fase(2)
		en_guardia(0.15))
	poner_fase(1)


func _physics_process(delta: float) -> void:
	_junta += delta
	if _junta < PASO - 0.0001:
		return
	animador.advance(_junta)
	_junta = 0.0
	if animador.current_animation == "arranca" and animador.current_animation_position >= CAMBIA_MASCARA:
		_mascara(2)


## Deja todo como en esa fase, sin pasar por el cambio.
func poner_fase(cual: int) -> void:
	fase = cual
	_mascara(cual)
	en_guardia(0.0)


## La escupe el lomo y la agarra con las dos patas de adelante: de la fase 1 a la 2.
func arrancar() -> void:
	if fase == 1 and animador.current_animation != "arranca":
		hacer("arranca")


func hacer(nombre: String, mezcla := 0.12) -> void:
	_libre = false
	if animador.current_animation == nombre:
		animador.stop(true)
	animador.play(nombre, mezcla)


func en_guardia(mezcla := MEZCLA) -> void:
	_libre = true
	var quieto := "reposo" if fase == 1 else "guardia"
	var andando := "camina" if fase == 1 else "camina2"
	animador.play(andando if caminando else quieto, mezcla)


func tiene(nombre: String) -> bool:
	return animador.has_animation(nombre)


func malla(nombre: String) -> MeshInstance3D:
	return _mallas[nombre]


func _mascara(cual: int) -> void:
	for n: String in ["mascara_", "ojos_"]:
		_ver_malla(n + "blanca", cual == 1)
		_ver_malla(n + "negra", cual == 2)


func _ver_malla(nombre: String, se_ve: bool) -> void:
	var m: MeshInstance3D = _mallas[nombre]
	m.visible = se_ve
	var borde := m.get_parent().get_node_or_null(nombre + "_tinta") as MeshInstance3D
	if borde:
		borde.visible = se_ve
