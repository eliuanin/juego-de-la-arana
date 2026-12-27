class_name Musica
extends Node
## La música de una pelea contra un jefe. Cada tema son capas que duran lo mismo (generar_musica.py):
## suenan todas juntas desde el principio, así nunca se desfasan, y esta sube o baja cada una según
## cómo va la pelea:
##   fondo    desde que se entra, más bajo mientras el jefe se presenta
##   pulso    cuando el jefe termina de presentarse (y hasta la fase pulso_hasta, si la tiene)
##   furia    en la segunda fase
##   tercera  en la tercera fase (solo si el tema la tiene)
## Cuando alguien cae se apaga despacio. Va por el bus Ambiente ("Música y ambiente" en Opciones), y
## está en el grupo "ambiente": adentro de la panza del sapo se oye tapada, como el resto del fondo.

## El nombre del tema: los archivos son res://sonido/musica/<tema>_<capa>.ogg.
@export var tema := "escorpion"
## El jefe del que se lee la fase. Vacío: el "jefe" de la pelea donde está.
@export var jefe: Node3D
## En qué fase se calla el pulso; 0: nunca. El gekko lo usa: en la 2 se le cae la armadura y la marcha se desarma.
@export var pulso_hasta := 0

const CAPAS := ["fondo", "pulso", "furia", "tercera"]
## Volumen de todo el tema, en decibeles.
const NIVEL := -8.0
const APAGADA := -60.0
## El fondo mientras el jefe entra, cuánto más bajo.
const ESPERA := -9.0
## Adentro de la panza del sapo.
const TAPADO := -16.0
## Segundos que tarda una capa en entrar o salir, y el tema entero en apagarse al final.
const CAMBIO := 2.5
const APAGA := 4.5

## 0 mientras el jefe se presenta; después, la fase de la pelea.
var fase := 0
var termino := false
var _capas := {}
var _tapado := false


func _ready() -> void:
	add_to_group("ambiente")
	if not jefe and get_parent().get("jefe") is Node3D:
		jefe = get_parent().jefe
	for capa: String in CAPAS:
		var ruta := "res://sonido/musica/%s_%s.ogg" % [tema, capa]
		if not ResourceLoader.exists(ruta):
			continue
		var s := (load(ruta) as AudioStream).duplicate()
		s.set("loop", true)
		var p := AudioStreamPlayer.new()
		p.name = capa.capitalize()
		p.stream = s
		p.bus = &"Ambiente"
		p.volume_db = APAGADA
		add_child(p)
		_capas[capa] = p
	for p: AudioStreamPlayer in _capas.values():  # todas en el mismo cuadro: van parejas
		p.play()
	if not jefe:
		fase = 1
		return
	jefe.vida.agotada.connect(_terminar)
	if jefe.has_signal("se_presento"):
		jefe.se_presento.connect(_empezar)
	_mirar.call_deferred()


## Ya está todo armado: la araña, y si el jefe va a entrar o no (como en pelea.gd: solo jugando).
func _mirar() -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if arana:
		arana.vida.agotada.connect(_terminar)
	var hay_entrada := jefe.has_method("entrar") and get_tree().current_scene == get_parent()
	if not hay_entrada:
		_empezar()


func _empezar() -> void:
	fase = maxi(fase, 1)


func _terminar() -> void:
	termino = true


## Lo apaga casi del todo, o lo devuelve. La llama la panza del sapo, como a ambiente.gd.
func tapar(si: bool) -> void:
	_tapado = si


func _process(delta: float) -> void:
	if fase > 0 and not termino:
		fase = maxi(fase, _fase_del_jefe())
	for capa: String in _capas:
		var p: AudioStreamPlayer = _capas[capa]
		var quiere := objetivo(capa)
		var rapidez := (NIVEL - APAGADA) / (APAGA if termino else CAMBIO)
		if _tapado:
			rapidez *= 6.0
		p.volume_db = move_toward(p.volume_db, quiere, rapidez * delta)


## El volumen al que va una capa ahora.
func objetivo(capa: String) -> float:
	if termino:
		return APAGADA
	var db := APAGADA
	match capa:
		"fondo":
			db = NIVEL + (ESPERA if fase == 0 else 0.0)
		"pulso":
			db = NIVEL if fase >= 1 and (pulso_hasta == 0 or fase < pulso_hasta) else APAGADA
		"furia":
			db = NIVEL if fase >= 2 else APAGADA
		"tercera":
			db = NIVEL if fase >= 3 else APAGADA
	return db + (TAPADO if _tapado and db > APAGADA else 0.0)


## En qué segundo va, para pegar a compás (sapo.gd). -1: no hay música, o no suena (las pruebas sin parlantes).
func lugar() -> float:
	if _capas.is_empty() or termino or AudioServer.get_driver_name() == "Dummy":
		return -1.0
	var p: AudioStreamPlayer = _capas.values()[0]
	return p.get_playback_position() + AudioServer.get_time_since_last_mix() if p.playing else -1.0


func _fase_del_jefe() -> int:
	if "fase" in jefe:
		return jefe.fase
	if "enojado" in jefe:
		return 2 if jefe.enojado else 1
	return 1
