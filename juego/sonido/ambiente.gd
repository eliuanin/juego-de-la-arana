class_name Ambiente
extends Node
## El sonido de fondo de un terrario: uno que se repite, y cada tanto algo suelto (una ráfaga, una gota).
## También dice cómo suenan los pasos en ese piso.

@export var fondo := "casa"
@export var sueltos: Array[String] = []
## Segundos entre uno suelto y el siguiente, al azar entre estos dos.
@export var cada := Vector2(6, 14)
@export var pasos := "paso_tierra"

const APARECE := 1.5
## Cuánto baja cuando la araña está adentro de la panza del sapo.
const TAPADO := -30.0

var _espera := 0.0
var _tapado := false
var _nivel := 0.0
var _sonido: AudioStreamPlayer


func _ready() -> void:
	add_to_group("ambiente")
	Sonidos.pasos = pasos
	_sonido = Sonidos.repetido(self, fondo)
	_nivel = _sonido.volume_db
	_sonido.volume_db = _nivel + TAPADO
	_sonido.play()
	_subir(0.0, APARECE)
	_espera = randf_range(cada.x, cada.y)


func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0 or sueltos.is_empty():
		return
	_espera = randf_range(cada.x, cada.y)
	if not _tapado:
		Sonidos.tocar(self, sueltos.pick_random(), randf_range(-5.0, 0.0))


## Lo apaga casi del todo, o lo devuelve.
func tapar(si: bool) -> void:
	_tapado = si
	_subir(TAPADO if si else 0.0, 0.3)


func _subir(db: float, segundos: float) -> void:
	create_tween().tween_property(_sonido, "volume_db", _nivel + db, segundos)
