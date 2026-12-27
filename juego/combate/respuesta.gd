class_name Respuesta
## Cómo se le contesta a un golpe rojo, de los que no se pueden desviar. Escaparse antes siempre sirve, pero hacerlo a
## último momento, y como pide ese golpe, vale lo mismo que un desvío: le gasta la postura al jefe y le devuelve estamina
## a la araña. Además el jefe queda abierto un rato.
##
## El jefe pregunta cuando pega, y si acertó llama a premiar(). Tiene que tener al_ser_esquivado(), que devuelve si le hizo efecto.

## ADELANTE: un dash hacia él, por entre las pinzas. SALTAR: por arriba de la hoja. SALIR: un dash para irse de lo que cae o brota.
## COSTADO: un dash para el costado, del que cae derecho.
enum Cual { ADELANTE, SALTAR, SALIR, COSTADO }

## Hasta cuánto antes del golpe vale el dash, y el salto, en segundos.
const DASH_ANTES := 0.32
const SALTO_ANTES := 0.55
## Cuánto más lejos que el borde del golpe puede haber quedado: si estaba más lejos no la iba a tocar.
const AFUERA := 3.0
## Cuánto queda abierto el jefe. Alcanza para un combo, pero no se le puede clavar la katana.
const ABRE := 1.7


## "lejos" es a cuánto está ahora de donde pega, y "borde" hasta dónde llega el golpe. "antes" es hasta cuánto antes vale
## el dash para salir: más largo si el golpe avisa con tiempo dónde va a caer.
static func acierta(arana: Arana, cual: Cual, hacia_el_jefe: Vector3, lejos: float, borde: float, antes := DASH_ANTES) -> bool:
	if arana.vida.actual <= 0.0 or arana.agarrada or arana.aturdida() or lejos > borde + AFUERA:
		return false
	match cual:
		Cual.ADELANTE:
			return arana.salto.desde_dash() < DASH_ANTES and arana.salto.lado().dot((hacia_el_jefe * Vector3(1, 0, 1)).normalized()) > 0.5
		Cual.SALTAR:
			return arana.en_aire and arana.salto.desde_salto() < SALTO_ANTES
		Cual.COSTADO:
			return arana.salto.desde_dash() < DASH_ANTES and absf(arana.salto.lado().dot((hacia_el_jefe * Vector3(1, 0, 1)).normalized())) < 0.75
	return lejos > borde and arana.salto.desde_dash() < antes


static func premiar(arana: Arana, jefe: Node) -> void:
	if not jefe.al_ser_esquivado():
		return
	arana.estamina.sumar(EstaminaArana.DESVIO)
	arana.esquivo_rojo.emit(jefe)
	Impacto.esquive(arana.get_parent(), arana.global_position + Vector3.UP * 1.2)
