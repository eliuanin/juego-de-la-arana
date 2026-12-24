class_name AtaquesMantis
## Los tiempos de los ataques de la mantis, en segundos desde que arranca cada animación. Las animaciones se hacen en
## jefes/mantis/fuentes/ataques.py y ataques_hoces.py, a 30 cuadros por segundo: si cambia una, cambia la otra.
## TODAVÍA NO HACEN DAÑO: por ahora los usan las pruebas que los filman.

## golpes: cuándo pega y con qué hoja (L, R o las dos). avances: desde cuándo, hasta cuándo y cuánto se adelanta.
## roja: no se puede desviar. sigue: la que viene pegada atrás. suelta: qué sale de las hoces y cuándo (efecto_hoz.gd).
## levanta: el golpe que tira a la araña para arriba.
const FASE1 := {
	"combo": {
		"golpes": [[0.60, "R"], [0.90, "L"], [1.93, "R"], [2.23, "L"], [2.77, "LR"]],
		"avances": [[0.45, 0.62, 1.1], [0.78, 0.92, 0.7], [1.75, 1.95, 1.4], [2.10, 2.25, 0.7], [2.60, 2.78, 1.0]],
	},
	"guardia": {"golpes": [], "avances": [], "sigue": "contesta"},
	"contesta": {
		"golpes": [[0.90, "R"]],
		"avances": [[0.0, 0.14, -0.7], [0.72, 0.92, 1.5]],
	},
	"desenvaine": {
		"golpes": [[1.32, "R"]],
		"avances": [[1.13, 1.38, 12.0]],
	},
	"tijera": {
		"golpes": [[0.60, "L"], [0.90, "R"], [1.97, "LR"]],
		"avances": [[0.45, 0.62, 1.1], [0.78, 0.92, 0.7], [1.0, 1.3, -1.0], [1.82, 1.98, 2.6]],
		"roja": 1.97,
	},
	"rafaga": {
		"golpes": [[1.23, "R"], [1.47, "L"], [1.70, "R"], [1.93, "L"], [2.17, "R"]],
		"avances": [[1.10, 1.25, 1.3], [1.33, 1.48, 1.1], [1.57, 1.72, 1.1], [1.80, 1.95, 1.1], [2.03, 2.18, 1.3]],
	},
}

const FASE2 := {
	"guardia_2": {"golpes": [], "avances": [], "sigue": "contesta_2"},
	"contesta_2": {
		"golpes": [[0.83, "R"]],
		"avances": [[0.0, 0.14, -0.7], [0.67, 0.85, 1.6]],
	},
	"combo_largo": {
		"golpes": [[0.57, "R"], [0.90, "L"], [1.83, "R"], [2.13, "L"], [2.43, "R"], [2.97, "LR"], [3.60, "LR"]],
		"avances": [[0.42, 0.60, 0.9], [0.76, 0.92, 0.6], [1.68, 1.85, 1.2], [2.00, 2.15, 0.6], [2.30, 2.45, 0.6], [2.80, 2.98, 0.9], [3.10, 3.35, -0.6], [3.45, 3.62, 1.4]],
	},
	"medialunas": {
		"golpes": [[0.77, "L"], [1.27, "R"], [2.17, "LR"]],
		"avances": [[1.85, 2.17, 7.0]],
		"suelta": [[0.77, "medialuna"], [1.27, "medialuna"]],
	},
	"clavada": {
		"golpes": [[1.17, "LR"]],
		"avances": [],
		"roja": 1.17,
		"suelta": [[1.25, "piso"]],
	},
	"gancho": {
		"golpes": [[0.57, "L"], [1.33, "R"], [2.00, "LR"]],
		"avances": [[0.42, 0.58, 0.8], [1.15, 1.35, 1.6], [1.80, 2.00, 1.3]],
		"levanta": 1.33,
	},
}


## Cuánto se adelanta entre dos momentos.
static func avanza(ataque: Dictionary, desde: float, hasta: float) -> float:
	var suma := 0.0
	for a: Array in ataque.avances:
		suma += a[2] * (smoothstep(a[0], a[1], hasta) - smoothstep(a[0], a[1], desde))
	return suma
