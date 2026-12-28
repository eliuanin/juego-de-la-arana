class_name AtaquesGekko
## Los números de los ataques de Yamori. Los tiempos son segundos de su animación (movimientos_gekko.py en
## jefes/gekko/fuentes): si cambia una, cambia la otra. Los daños los eligió Claude; la araña tiene 100 de vida.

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
	# Gira entero con el farol al ras: se desvía o se salta. La vuelta a veces viene a media altura, y esa solo se desvía.
	"barrida": {
		"dura": 2.5,
		"golpes": [[0.87, "soga", 16.0, false, FUERTE], [1.77, "soga", 16.0, false, FUERTE]],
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
		"lento": [0.28, 0.74, 0.5],  # se menea agazapado, sin apuro: es el aviso
		"gira_hasta": 0.70,
	},
}

## Los dos combos largos: pedazos de los de arriba pegados uno atrás del otro, cada uno [cuál, desde qué segundo, hasta cuál].
const TANDAS := {
	# Una vuelta con el farol, una mordida, y se para a revolearlo por arriba: todo se desvía.
	"vaiven": [["barrida", 0.0, 1.15], ["ronda", 0.0, 0.70], ["ronda", 1.22, 2.7]],
	# Mordida, mordida y de ahí mismo la embestida: dos se desvían y la última es roja.
	"caceria": [["ronda", 0.0, 1.20], ["embestida", 0.20, 2.1]],
}

## Cuáles hace en el piso: qué tan seguido, y desde qué distancia hasta cuál.
const ELIGE := {
	"ronda": {"peso": 4.0, "desde": 0.0, "hasta": 7.5},
	"barrida": {"peso": 3.0, "desde": 0.0, "hasta": 9.0},
	"embestida": {"peso": 3.0, "desde": 6.5, "hasta": 17.0},
	"vaiven": {"peso": 3.0, "desde": 0.0, "hasta": 7.5},
	"caceria": {"peso": 2.5, "desde": 0.0, "hasta": 7.5},
}

## Hasta dónde llega el farol desde el techo, medido en el piso desde abajo de él: en la pesca, y el medio del péndulo. Más
## lejos no la alcanza: pega donde llega.
const PESCA_LLEGA := 6.0
const PENDULO_LLEGA := 4.5
## Mientras pega se le acerca a esta parte de lo que trepa: alejándose se sale del alcance.
const TECHO_APURO := 0.3
## El péndulo: entre cada par de tiempos cruza de una punta a la otra, y por el medio pasa sobre la araña. Cada vez más rápido.
const PENDULO := [0.75, 1.65, 2.40, 2.95]
const PENDULO_DANO := 14.0
const PENDULO_LEJOS := 6.5
const PENDULO_DURA := 3.5
## La pesca: el farol se le pone arriba, la sigue, y cae. Cuándo cae cada vez, cuánto tarda en caer y cuánto queda clavado.
const PESCA := [1.05, 2.45]
const PESCA_CAE := 0.17
const PESCA_QUEDA := 0.55
const PESCA_ALTO := 7.5
## Con el techo bajo, el farol queda más abajo: siempre esto por debajo del techo, para que cuelgue de la cola.
const PESCA_CUELGA := 8.5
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

# ---- la fase 2, a oscuras (oscuras_gekko.gd y cola_gekko.gd)

## Después de caerle encima, a veces sigue con dos mordidas más: es el principio de la ronda.
const MORDIDA := {
	"dura": 1.45,
	"golpes": [[0.50, "boca", 10.0, false, CHICO], [1.05, "boca", 12.0, false, CHICO]],
	"avances": [[0.36, 0.50, 3.4], [0.92, 1.05, 3.0]],
}
## El picotazo: chasquea, se le tira encima desde donde esté, muerde y se va. Se desvía, y desviado queda abierto.
const PICOTAZO_PREPARA := 0.70
const PICOTAZO_VUELA := 44.0
const PICOTAZO_DANO := 16.0
## La cazada: ella está trepada, y él salta hasta ahí mismo a arrancarla de una mordida. Se desvía; si entra, se cae.
const CAZADA_PREPARA := 0.70
const CAZADA_DANO := 24.0
## El rebote: cuántas veces salta de la pared, cae al piso mordiendo y vuelve a saltar desde ahí a la pared de enfrente; cuánto
## para en la pared, cuánto queda en el piso y a qué altura llega. A la última muerde y se queda. Todo se desvía.
const REBOTES := 2
const REBOTE_PAUSA := 0.42
const REBOTE_PISO := 0.48
const REBOTE_ALTO := 8.0
const REBOTE_VUELA := 42.0
const REBOTE_DANO := 13.0
const REBOTE_FINAL := 20.0
## La lengua: cuándo pega cada lengüetazo, cuánto tarda en salir y en volver. Va derecha a donde estaba ella.
const LENGUA := [1.20, 2.35]
## Cuánto antes la asoma y le suena la garganta, y cuánto antes la guarda: ese silencio es el aviso de que sale.
const LENGUA_AVISA := 0.80
const LENGUA_GUARDA := 0.22
const LENGUA_SALE := 0.12
const LENGUA_VUELVE := 0.38
const LENGUA_DANO := 14.0
## La llave: la sigue por el techo con tres chasquidos y se deja caer. Cuándo deja de seguirla, cuándo se suelta y cuánto
## tarda en caer. Desde que se fija, un dash para salir lo hace caer mal y queda panza arriba.
const CAIDA := [0.55, 1.10, 1.65]
const CAIDA_FIJA := 1.65
const CAIDA_SALE := 2.10
const CAIDA_CAE := 0.32
const CAIDA_ANCHO := 2.6
## Saliendo con un dash alcanza con haberse corrido esto.
const CAIDA_ZAFA := 1.3
const CAIDA_DANO := 30.0
