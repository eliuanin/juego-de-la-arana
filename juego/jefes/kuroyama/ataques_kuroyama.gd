class_name AtaquesKuroyama
## Los combos de Kuroyama en la fase 1: cuándo pega cada golpe, con qué, y desde dónde los arranca. Los momentos son los de los
## movimientos (jefes/kuroyama/fuentes/golpes_kuroyama.py), en segundos: si se mueve uno, se mueve el otro.

## Con qué pega. llega: hasta qué distancia de su centro. ancho: cuántos grados para cada lado. alto: hasta qué altura sobre el
## piso. empuja: a qué velocidad la tira si le entra. paso: cuánto terreno pierde él si se lo desvían. con: dónde brilla el aviso.
const CON := {
	"palma": {"llega": 7.4, "ancho": 55.0, "alto": 4.5, "empuja": 9.0, "paso": 2.0, "con": "mano_L"},
	"abanico": {"llega": 8.4, "ancho": 45.0, "alto": 5.0, "empuja": 9.0, "paso": 2.0, "con": "abanico"},
	"tajo": {"llega": 8.6, "ancho": 105.0, "alto": 4.0, "empuja": 11.0, "paso": 2.4, "con": "abanico"},
	"vuelta": {"llega": 8.6, "ancho": 180.0, "alto": 4.0, "empuja": 11.0, "paso": 2.0, "con": "abanico"},
	"helice": {"llega": 8.2, "ancho": 70.0, "alto": 4.0, "empuja": 5.0, "paso": 1.4, "con": "abanico"},
	"cava": {"llega": 8.4, "ancho": 50.0, "alto": 7.0, "empuja": 9.0, "paso": 2.0, "con": "abanico"},
	"rapida": {"llega": 7.6, "ancho": 60.0, "alto": 4.5, "empuja": 3.0, "paso": 1.3, "con": "mano_L"},
	"rapida_abanico": {"llega": 8.0, "ancho": 60.0, "alto": 4.5, "empuja": 3.0, "paso": 1.3, "con": "abanico"},
	"empujon": {"llega": 8.2, "ancho": 60.0, "alto": 5.0, "empuja": 17.0, "paso": 2.6, "con": "mano_L"},
	"pisa": {"llega": 9.0, "ancho": 180.0, "alto": 1.1, "empuja": 8.0, "paso": 2.4, "con": "pie"},
	"cuerno": {"llega": 8.2, "ancho": 50.0, "alto": 7.0, "empuja": 13.0, "paso": 2.4, "con": "cabeza"},
	"choca": {"llega": 5.0, "ancho": 75.0, "alto": 4.5, "empuja": 18.0, "paso": 3.4, "con": "cabeza"},
	"levante": {"llega": 6.8, "ancho": 60.0, "alto": 4.5, "empuja": 0.0, "paso": 0.0, "con": "pecho"},
}

## golpes: [cuándo, con qué, daño, hasta cuánto se le acerca antes de pegar (si no dice, ACERCA)]. El último remata.
## corre: [desde, hasta], la embestida. esquina: [desde, hasta], el paso al costado de la falsa. tira: cuándo suelta algo.
const ACERCA := 2.6
const COMBOS := {
	"saludo": {"golpes": [[0.60, "palma", 11.0, 6.0], [1.24, "abanico", 11.0], [2.10, "tajo", 15.0]]},
	"gran_levante": {"golpes": [[0.60, "palma", 11.0, 6.0], [1.24, "abanico", 11.0], [2.40, "levante", 8.0, 4.0]], "roja": 2.40},
	"lluvia": {"golpes": [[0.52, "rapida", 7.0, 4.0], [0.90, "rapida_abanico", 7.0], [1.28, "rapida", 7.0], [1.66, "rapida_abanico", 7.0], [3.18, "empujon", 18.0, 4.0]], "aplauso": 2.20},
	"tiembla": {"golpes": [[1.10, "pisa", 14.0], [2.70, "pisa", 14.0], [3.32, "palma", 11.0, 4.0]], "pie": ["R", "L"]},
	"danza": {"golpes": [[1.15, "helice", 8.0, 6.0], [1.65, "helice", 8.0], [2.15, "helice", 8.0], [3.08, "cava", 13.0, 3.5], [4.26, "pisa", 14.0]], "pie": ["", "", "", "", "R"]},
	"salida": {"golpes": [], "corre": [0.98, 1.94]},
	"media_vuelta": {"golpes": [[0.62, "tajo", 14.0, 4.0]]},
	"salida_falsa": {"golpes": [[1.62, "palma", 14.0, 4.0]], "esquina": [0.94, 1.18]},
	"molinete": {"golpes": [[0.76, "vuelta", 13.0], [1.94, "cuerno", 15.0, 4.0]]},
	"sal": {"golpes": [], "tira": [0.80, 1.68], "dano": 8.0},
	"onda": {"golpes": [], "tira": [1.40], "dano": 8.0},
	"chupa": {"golpes": [], "chupa": 1.32, "dano": 4.0},
	"tiron": {"golpes": [[1.08, "palma", 14.0, 2.0]]},
}

## Cuándo elige cada uno: qué tan seguido, a qué distancia, y desde qué parte de la vida.
const CUANDO := {
	"saludo": {"peso": 4.0, "desde": 3.0, "hasta": 11.0, "vida": 1.0},
	"gran_levante": {"peso": 3.0, "desde": 3.0, "hasta": 11.0, "vida": 0.85},
	"lluvia": {"peso": 4.0, "desde": 0.0, "hasta": 8.5, "vida": 1.0},
	"tiembla": {"peso": 3.0, "desde": 0.0, "hasta": 8.5, "vida": 1.0},
	"danza": {"peso": 3.5, "desde": 4.0, "hasta": 11.0, "vida": 1.0},
	"salida": {"peso": 4.0, "desde": 10.0, "hasta": 40.0, "vida": 1.0},
	"salida_falsa": {"peso": 3.0, "desde": 10.0, "hasta": 24.0, "vida": 0.7},
	"sal": {"peso": 3.0, "desde": 15.0, "hasta": 60.0, "vida": 1.0},
}
