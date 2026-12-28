extends StaticBody3D
## La percha donde cuelga lo que dejó un jefe (la cola del escorpión, la lengua del sapo, los brazos de la mantis), atrás del mueble con su
## prenda. Regla del terrario: cada jefe vencido deja algo de su cuerpo atrás y, adelante, lo que la araña se pone.
## Aparece después de vencerlo. Lo que cuelga es colgado.gd. Los modelos salen de terrario/fuentes/trofeos/percha.py
## mantis.py, gekko.py y serpiente.py.

## De qué jefe es ("escorpion"), y su modelo.
@export var jefe := ""
@export var modelo: PackedScene
## A qué distancia del centro está cada poste.
@export var medio := MEDIO

## Las medidas de casi todas: lo mismo, y qué tan gruesos y altos son los postes para chocar.
const MEDIO := 4.95
const GRUESO := 0.34
const ALTO := 8.0


func _ready() -> void:
	if not Progreso.vencido(jefe):
		queue_free()
		return
	var m: Node3D = modelo.instantiate()
	EstiloMundo.vestir(m)
	add_child(m)
	for lado: float in [-1.0, 1.0]:
		var choque := CollisionShape3D.new()
		var forma := CylinderShape3D.new()
		forma.radius = GRUESO
		forma.height = ALTO
		choque.shape = forma
		choque.position = Vector3(lado * medio, ALTO / 2.0, 0)
		add_child(choque)
