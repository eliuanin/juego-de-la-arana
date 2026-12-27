class_name AtaquesKiyohime
## Los números de los ataques de Kiyohime, en segundos y en metros. Cómo se mueven está en combate_kiyohime.gd.
##
## Cada combo es siempre igual, así se aprende. De cada golpe: "a", cuándo pega; "con", qué pega (boca, cola, campana, piedra
## o abrazo); "dano"; "lejos", cuánto cuerpo puede sacar de la rosca para llegar; "postura", cuánto le gasta que se lo
## desvíen; "fuerte", si raja el piso y toma más envión. "descansa" es lo que deja la cabeza en el piso al terminar.

const FASE1 := {
	# a media distancia: levanta la cabeza, se queda dura, y muerde como quien espanta algo
	"desprecio": {"descansa": 1.9, "golpes": [
		{"a": 1.15, "con": "boca", "dano": 18.0, "lejos": 11.0},
		{"a": 2.50, "con": "boca", "dano": 24.0, "lejos": 16.0, "fuerte": true}]},
	# a un costado: la cola va y vuelve, y recién ahí se digna a mirar
	"bicho": {"descansa": 1.7, "golpes": [
		{"a": 1.00, "con": "cola", "dano": 16.0, "va": 1.0},
		{"a": 1.85, "con": "cola", "dano": 16.0, "va": -1.0},
		{"a": 2.70, "con": "boca", "dano": 20.0, "lejos": 11.0}]},
	# pegada a la campana: dos lentos y uno rápido
	"tesoro": {"descansa": 1.7, "golpes": [
		{"a": 1.10, "con": "campana", "dano": 16.0},
		{"a": 2.20, "con": "campana", "dano": 16.0},
		{"a": 2.85, "con": "boca", "dano": 16.0, "lejos": 7.0}]},
	# la leyenda: rodea al que se escondió y lo quema
	"leyenda": {"descansa": 3.4, "golpes": [
		{"a": 1.10, "con": "boca", "dano": 18.0, "lejos": 11.0},
		{"a": 2.05, "con": "cola", "dano": 18.0, "va": 1.0},
		{"a": 4.10, "con": "abrazo", "dano": 32.0, "rojo": true, "postura": 1.5}]},
	# si se queda lejos
	"fuera": {"descansa": 2.0, "golpes": [
		{"a": 1.45, "con": "piedra", "dano": 16.0},
		{"a": 2.55, "con": "piedra", "dano": 16.0},
		{"a": 4.00, "con": "boca", "dano": 24.0, "lejos": 34.0, "fuerte": true, "ras": true}]},
	# después de que le pegaron mucho
	"paciencia": {"descansa": 2.2, "golpes": [
		{"a": 1.10, "con": "boca", "dano": 14.0, "lejos": 11.0, "postura": 1.2},
		{"a": 1.62, "con": "boca", "dano": 14.0, "lejos": 13.0, "postura": 1.2},
		{"a": 2.14, "con": "boca", "dano": 14.0, "lejos": 15.0, "postura": 1.2},
		{"a": 3.40, "con": "boca", "dano": 26.0, "lejos": 22.0, "postura": 1.4, "fuerte": true}]},
}

## La mordida: cuánto dura el envión, desde cuánto antes ya no corrige, y cuánto queda clavada.
const LANZA := 0.17
const FIJA := 0.13
const QUEDA := 0.15
## La cola: desde cuánto antes viene, y cuánto sigue de largo.
const COLA_VIENE := 0.40
const COLA_SIGUE := 0.32
## Hasta dónde llega el calor del campanazo.
const CALOR := 11.0
const CALOR_EMPUJA := 13.0
## La piedra: cuánto vuela, cuánto tarda en volverle si se la desvían, y lo que le hace.
const PIEDRA_VUELA := 0.58
const PIEDRA_VUELVE := 0.42
const PIEDRA_LE_HACE := 22.0
const PIEDRA_POSTURA := 0.7
## El abrazo: el radio del anillo, a cuánto la sigue, desde cuánto antes se queda quieto, y hasta dónde agarra al cerrarse.
const ANILLO := 5.2
const ANILLO_SIGUE := 9.5
const ANILLO_FIJO := 0.42
const AGARRA := 3.4
const APRIETA := 0.95
