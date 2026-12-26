class_name AtaquesGecko
## Los números de los ataques de Yamori en la fase 1. Los tiempos son segundos de su animación (movimientos_gecko.py en
## jefes/gecko/fuentes): si cambia una, cambia la otra. Los daños los eligió Claude; la araña tiene 100 de vida.

## Por cada golpe: cuándo, con qué, cuánto daño, si es rojo (no se desvía) y cuánta postura le gasta contestarlo.
## avances: desde cuándo, hasta cuándo y cuánto se adelanta como mucho. giros: lo mismo, girando todo el cuerpo (radianes).
## gira_hasta: hasta cuándo la sigue con el cuerpo.
const FUERTE := 0.45
const CHICO := 0.15

const PISO := {
	# Mordida, mordida, y el farol por arriba: todo se desvía. Donde cae queda fuego.
	"ronda": {
		"dura": 2.7,
		"golpes": [[0.50, "boca", 10.0, false, CHICO], [1.05, "boca", 10.0, false, CHICO], [2.0, "farol", 20.0, false, FUERTE]],
		"avances": [[0.36, 0.50, 3.4], [0.92, 1.05, 3.0]],
	},
	# Gira entero con el farol al ras: se salta. La vuelta a veces viene a media altura, y esa se desvía.
	"barrida": {
		"dura": 2.5,
		"golpes": [[0.87, "soga", 16.0, true, FUERTE], [1.77, "soga", 16.0, true, FUERTE]],
		"giros": [[0.20, 0.70, -0.55], [0.72, 1.02, TAU + 0.55], [1.20, 1.60, 0.55], [1.62, 1.92, -TAU - 0.55]],
		"avances": [],
		"gira_hasta": 0.2,
	},
	# Se aplasta y sale disparado, derecho: un dash para el costado.
	"embestida": {
		"dura": 2.1,
		"golpes": [[1.0, "cuerpo", 24.0, true, FUERTE]],
		"avances": [[0.83, 1.17, 15.0]],
		"derecho": true,
		"gira_hasta": 0.70,
	},
}

## Cuáles hace en el piso: qué tan seguido, y desde qué distancia hasta cuál.
const ELIGE := {
	"ronda": {"peso": 4.0, "desde": 0.0, "hasta": 7.5},
	"barrida": {"peso": 3.0, "desde": 0.0, "hasta": 9.0},
	"embestida": {"peso": 3.0, "desde": 6.5, "hasta": 17.0},
}

## El péndulo: entre cada par de tiempos cruza de una punta a la otra, y por el medio pasa sobre la araña. Cada vez más rápido.
const PENDULO := [0.75, 1.65, 2.40, 2.95]
const PENDULO_DANO := 14.0
const PENDULO_LEJOS := 8.5
const PENDULO_DURA := 3.5
## La pesca: el farol se le pone arriba, la sigue, y cae. Cuándo cae cada vez, cuánto tarda en caer y cuánto queda clavado.
const PESCA := [1.05, 2.45]
const PESCA_CAE := 0.17
const PESCA_QUEDA := 0.55
const PESCA_ALTO := 7.5
const PESCA_DANO := 20.0
const PESCA_DURA := 3.5
## El salto desde la pared: cuánto se prepara, a qué velocidad vuela, y el daño. Se desvía, y desviado lo tira.
const SALTO_PREPARA := 0.75
const SALTO_VUELA := 38.0
const SALTO_DANO := 20.0
## Los tres chasquidos, la llave: se queda duro y chasquea. Si una telaraña lo agarra antes del tercero, se cae. Si no, se
## le tira encima, y eso no se desvía.
const CHASQUIDOS := [0.75, 1.45, 2.15]
const CHASQUIDOS_SALE := 2.4
const CHASQUIDOS_VUELA := 46.0
const CHASQUIDOS_DANO := 32.0
