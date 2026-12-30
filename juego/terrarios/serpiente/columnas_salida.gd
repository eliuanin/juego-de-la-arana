extends PuertaPared
## Dos columnas de basalto de la fila del fondo se hunden en el piso, y atrás queda el túnel que hizo la lava, con brasa
## adentro. "Columnas" y "Tunel" salen de volcan.py, en las medidas de la arena: las columnas bajan hasta que no se ven.

@export var columnas: Node3D

const TARDA := 2.0
const BAJA := 13.0


func _mover() -> void:
	Sonidos.tocar(self, "escorpion_escarba", 6.0, 0.6)
	var t := columnas.create_tween()
	for i in 6:  # se aflojan
		t.tween_property(columnas, "position:x", 0.09 if i % 2 else -0.09, 0.05)
	t.tween_property(columnas, "position:x", 0.0, 0.05)
	t.tween_property(columnas, "position:y", -BAJA, TARDA).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(_sacar)
	create_tween().tween_callback(polvo.bind(self, Vector3(0, 0.2, 2.6), Vector3(medio, 0.1, 0.4), Color("5f5e68"), 60, 4.0)).set_delay(0.4)


## No se borran: el terrario las tiene anotadas entre lo que puede tapar a la araña.
func _sacar() -> void:
	columnas.hide()
	for cuerpo: CollisionObject3D in columnas.find_children("*", "CollisionObject3D", true, false):
		cuerpo.collision_layer = 0
