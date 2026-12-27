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

## La fase 2, suelta. "cinta": una punta del obi. "embestida": la cabeza a ras, con todo el cuerpo atrás. "cuerpo": el tramo que
## le pasó al lado le pega de costado. "barre": la cabeza a ras, de un lado al otro. "campana": se la tira con el obi.
const FASE2 := {
	# cerca: tres picadas de cobra; en la última se le clavan los colmillos en el piso
	"cobra": {"descansa": 2.4, "golpes": [
		{"a": 0.95, "con": "boca", "dano": 18.0, "lejos": 99.0},
		{"a": 1.50, "con": "boca", "dano": 18.0, "lejos": 99.0},
		{"a": 2.75, "con": "boca", "dano": 28.0, "lejos": 99.0, "fuerte": true, "postura": 1.3}]},
	# a media distancia: una punta del obi, la otra, y la picada
	"cintas": {"descansa": 1.9, "golpes": [
		{"a": 1.10, "con": "cinta", "dano": 16.0, "va": 1.0},
		{"a": 1.75, "con": "cinta", "dano": 16.0, "va": -1.0},
		{"a": 2.60, "con": "boca", "dano": 22.0, "lejos": 99.0}]},
	# si se escapa: la corre, y al pasar le tira el cuerpo encima
	"persecucion": {"descansa": 2.0, "golpes": [
		{"a": 1.55, "con": "embestida", "dano": 24.0},
		{"a": 2.65, "con": "cuerpo", "dano": 18.0}]},
	# lejos: le tira la campana, la corre, y se le deja caer encima entera
	"campana": {"descansa": 3.3, "golpes": [
		{"a": 2.00, "con": "campana_vuela", "dano": 24.0, "postura": 0.5},
		{"a": 3.70, "con": "embestida", "dano": 22.0},
		{"a": 5.70, "con": "caida", "dano": 36.0, "rojo": true, "postura": 1.5}]},
	# con poca vida: el abrazo de verdad
	"abrazo": {"descansa": 3.0, "golpes": [
		{"a": 1.00, "con": "cinta", "dano": 16.0, "va": 1.0},
		{"a": 1.55, "con": "cinta", "dano": 16.0, "va": -1.0},
		{"a": 2.40, "con": "barre", "dano": 18.0, "va": 1.0},
		{"a": 4.10, "con": "abrazo", "dano": 36.0, "rojo": true, "postura": 1.5}]},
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
const AGARRA := 2.6
const APRIETA := 0.95

## La cinta: cuánto antes viene y cuánto sigue de largo.
const CINTA_VIENE := 0.30
const CINTA_SIGUE := 0.22
## La embestida: cuánto dura la corrida, y cuánto sigue después de pasar.
const CORRE := 0.55
const CORRE_SIGUE := 0.34
## El cuerpo de costado: desde cuánto antes viene.
const COSTADO_VIENE := 0.26
## La campana arrojada: cuánto vuela, a cuánto toca, cuánto tarda en volverle y lo que le hace.
const CAMPANA_VUELA := 0.75
const CAMPANA_TOCA := 3.2
const CAMPANA_VUELVE := 0.5
const CAMPANA_LE_HACE := 40.0
const CAMPANA_POSTURA := 1.0
## La caída roja: cuánto se alza, cuánto tarda en caer, desde cuánto antes no corrige, y el ancho de lo que aplasta.
const CAIDA_ALTO := 15.0
const CAIDA_DURA := 0.30
const CAIDA_FIJA := 0.40
const CAIDA_ANCHO := 2.1
