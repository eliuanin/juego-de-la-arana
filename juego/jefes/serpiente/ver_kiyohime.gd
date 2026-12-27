extends Node3D
## Para mirar a Kiyohime mientras no pelea, en la pecera vacía: se entra por su portal. Sola, va alternando entre quedarse enroscada
## en su campana y salir a dar una vuelta. 1: que se enrosque. 2: que se deslice. 3: que abra la boca. 4: fase 2, y de nuevo 4 abre y
## cierra la capucha.
## La araña camina entre medio, pero todavía la atraviesa: no hay golpes ni choque del cuerpo.

const RAPIDEZ := 6.0
const QUIETA := 14.0
const PASEA := 32.0
## La vuelta que da: un óvalo alrededor de la campana, y cuánto se adelanta el punto que persigue.
const OVALO := Vector2(15.0, 11.5)
const ADELANTE := 0.7
const BOCA_DURA := 1.6
const CAPUCHA_ABRE := 0.35

@onready var kiyohime: ModeloKiyohime = $Kiyohime
@onready var arana: Node3D = $Arana

var paseando := false
var cobra := false
var _falta := QUIETA
var _boca := 0.0


func _physics_process(delta: float) -> void:
	kiyohime.mirar_a = arana.global_position
	_falta -= delta
	if paseando:
		var a := (kiyohime.cuerpo.guia / OVALO).angle() + ADELANTE
		kiyohime.deslizar(delta, Vector2(cos(a), sin(a)) * OVALO, RAPIDEZ)
		if _falta <= 0.0:
			paseando = false
			_falta = QUIETA
	elif kiyohime.enroscar(delta, Vector2.ZERO, RAPIDEZ):
		_falta = QUIETA
	elif _falta <= 0.0:
		_salir()
	_boca = maxf(_boca - delta, 0.0)
	kiyohime.boca = move_toward(kiyohime.boca, 1.0 if _boca > 0.0 else 0.0, delta * (5.0 if _boca > 0.0 else 2.5))
	kiyohime.capucha = move_toward(kiyohime.capucha, 1.0 if cobra else 0.0, delta / CAPUCHA_ABRE)
	kiyohime.posar(delta)


func _salir() -> void:
	paseando = true
	_falta = PASEA


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if not tecla.pressed or tecla.echo:
		return
	match tecla.physical_keycode:
		KEY_1:
			paseando = false
			_falta = QUIETA
		KEY_2:
			_salir()
		KEY_3:
			_boca = BOCA_DURA
		KEY_4:
			fase_2()


## Se le caen la máscara, el cordón y el obi, y abre la capucha.
func fase_2() -> void:
	cobra = not cobra
	_boca = BOCA_DURA if cobra else 0.0
	if not kiyohime.desatada:
		kiyohime.soltar("mascara")
		kiyohime.soltar("obi")
