class_name Golpe
extends RefCounted
## Los datos de un golpe. Lo mismo para la araña, el muñeco y los jefes.

## Cómo terminó: de lleno, frenado a medias, desviado, o sin efecto (recién la habían golpeado).
enum Resultado { RECIBIDO, GUARDIA, DESVIADO, IGNORADO }

var dano := 0.0
var fuerza := 1.0          ## cuánto sacude (1 = normal)
var direccion := Vector3.ZERO
var punto := Vector3.ZERO
var autor: Node
var desviable := true      ## falso = ni desvío ni guardia sirven (la tenaza del escorpión)
var resultado := Resultado.RECIBIDO


func _init(dano_ := 0.0, fuerza_ := 1.0, autor_: Node = null) -> void:
	dano = dano_
	fuerza = fuerza_
	autor = autor_
