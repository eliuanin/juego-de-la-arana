extends Node3D
## Un pedazo de corteza del tronco del ring se afloja y se cae para afuera: atrás está el túnel de un escarabajo.
## "Corteza" y "Tunel" salen de ring.py. El choque del tronco no cambia: la araña lo pasa cuando la lleva la boca.

const AFLOJA := 0.45
const CAE := 0.7
## Cómo queda acostada, apenas torcida.
const ACOSTADA := Vector3(1.50, 0.10, 0.0)

@onready var _corteza := $Corteza as Node3D


func _ready() -> void:
	$Tunel.hide()


func abrir() -> void:
	$Tunel.show()
	($Fondo as FondoLuz).abrir()
	Sonidos.tocar(self, "madera_cruje", 14.0, 0.8)
	var t := _corteza.create_tween()
	for i in 6:
		t.tween_property(_corteza, "rotation", Vector3(0.05 + 0.012 * i, 0, 0.02 if i % 2 else -0.02), AFLOJA / 6.0)
	t.tween_property(_corteza, "rotation", ACOSTADA, CAE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(_golpe)
	t.tween_property(_corteza, "rotation:x", ACOSTADA.x - 0.07, 0.09)
	t.tween_property(_corteza, "rotation:x", ACOSTADA.x, 0.09)


## Ya en el piso se la puede pisar.
func _golpe() -> void:
	var caja := BoxShape3D.new()
	caja.size = Vector3(6.8, 0.8, 3.0)
	var forma := CollisionShape3D.new()
	forma.shape = caja
	var cuerpo := StaticBody3D.new()
	cuerpo.add_child(forma)
	cuerpo.position = _corteza.position + Vector3(0, 0.0, 1.9)
	add_child(cuerpo)
	Sonidos.tocar(self, "golpe_paja", 3.0, 0.6)
	PuertaPared.polvo(self, _corteza.position + Vector3(0, 0.2, 1.8), Vector3(3.4, 0.1, 1.6), Color("b98a5c"), 50, 3.5)
