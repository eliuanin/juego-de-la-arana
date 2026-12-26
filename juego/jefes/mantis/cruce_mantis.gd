class_name CruceMantis
extends Node
## El último cruce. Con un hilo de vida la mantis no cae: aguanta de pie, se aleja, guarda las hoces y se agacha. La luz
## baja, la música se tapa, y todo queda quieto. Sale un solo tajo ("cruce" en ataques_mantis.gd): si la araña lo desvía,
## gana. Si no, lo repite, y cada vez espera un rato distinto. Los estados los lleva mantis.gd; acá están los tiempos.

## Cuánto tarda en recomponerse, y a qué distancia se para.
const AGUANTA := 1.1
const LEJOS := 9.0
## Cuánto espera quieta antes de cada tajo, en segundos, y hasta cuánto más al azar.
const ESPERAS: Array[float] = [1.7, 2.8, 1.0, 2.2]
const AZAR := 0.4
## Cuánta luz queda, y cuánto tarda en irse o volver.
const PENUMBRA := 0.35
const TARDA := 1.2

var vez := 0
var _azar := RandomNumberGenerator.new()
var _luces := {}
var _aire: Environment
var _aire_antes := 0.0
var _cuanta := 1.0
var _vuelve := false


func empezar(jefe: Mantis) -> void:
	_azar.seed = jefe.azar.randi()
	var padre := jefe.get_parent()
	for sol: DirectionalLight3D in padre.find_children("*", "DirectionalLight3D", true, false):
		_luces[sol] = sol.light_energy
	for mundo: WorldEnvironment in padre.find_children("*", "WorldEnvironment", true, false):
		_aire = mundo.environment
		_aire_antes = _aire.ambient_light_energy
	get_tree().call_group("ambiente", "tapar", true)


## Cuánto espera esta vez.
func espera() -> float:
	vez += 1
	return ESPERAS[(vez - 1) % ESPERAS.size()] + _azar.randf() * AZAR


func terminar() -> void:
	if _vuelve:
		return
	_vuelve = true
	get_tree().call_group("ambiente", "tapar", false)


func _process(delta: float) -> void:
	_cuanta = move_toward(_cuanta, 1.0 if _vuelve else PENUMBRA, delta * (1.0 - PENUMBRA) / TARDA)
	_alumbrar(_cuanta)
	if _vuelve and _cuanta >= 1.0:
		queue_free()


## Si la escena se cierra en el medio, la luz queda como estaba.
func _exit_tree() -> void:
	_alumbrar(1.0)


func _alumbrar(cuanta: float) -> void:
	for sol: DirectionalLight3D in _luces:
		if is_instance_valid(sol):
			sol.light_energy = _luces[sol] * cuanta
	if _aire:
		_aire.ambient_light_energy = _aire_antes * lerpf(cuanta, 1.0, 0.25)
