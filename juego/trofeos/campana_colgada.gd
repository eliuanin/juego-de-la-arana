extends Colgado
## La campana que Kiyohime abrazaba, colgada atrás de su obi. Es la misma de la pelea, más chica y sin choque: adentro sigue
## prendida. El origen es la viga; la soga la pone percha_serpiente.glb.

const MODELO := preload("res://jefes/serpiente/campana.glb")
const TAMANO := 0.52
## De la viga a la punta del asa, en metros.
const CUELGA := 0.35
## Lo que mide la campana con el asa, en su tamaño.
const LARGA := 8.35


func _jefe() -> String:
	return "serpiente"


func _modelo() -> Node3D:
	var campana := CampanaKiyohime.new()
	campana.add_child(MODELO.instantiate())
	campana.scale = Vector3.ONE * TAMANO
	campana.position.y = -CUELGA - LARGA * TAMANO
	campana.ready.connect(campana.chocar.bind(false))
	return campana
