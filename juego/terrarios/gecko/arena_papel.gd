class_name ArenaPapel
extends Arena
## El puesto de guardia de Yamori, de noche: tatami, pasillo de madera y paredes de papel, donde el farol se nota de lejos.
## Provisoria: sin nada adentro.

## Medio lado del tatami, como en piso_guardia.gdshader.
const TATAMI := Vector2(20.4, 13.6)


func suelo_en(punto: Vector3) -> StringName:
	var p := to_local(punto).abs()
	return &"tatami" if p.x < TATAMI.x and p.z < TATAMI.y else &"tierra"


## El marco va en cada pared y se esconde con ella: no hay postes aparte.
func _marcos() -> Array[Node]:
	return []
