class_name KatanaArana
extends Node
## Los golpes de la araña: tres combos de seis golpes que se van turnando, y uno cargado si se mantiene apretado.
## Mueve la katana, y los brazos la siguen.

signal cortando
## La carga llegó a lo máximo; y salió el corte cargado, con cuánta fuerza de 0 a 1.
signal carga_llena
signal carga_soltada(fuerza: float)
## Con el sombrero del escorpión: siguió cargando después de llena y el corte se volvió aguijón.
signal carga_envenenada
## Con el tambor del sapo: lo mismo, y el corte se volvió coletazo.
signal carga_retumba
## Con las garras fantasma de la mantis: lo mismo, y el corte se volvió ráfaga, con sus hoces fantasma.
signal carga_fantasma
## Con el farol del gekko: lo mismo, y el corte se volvió barrida con el farol.
signal carga_farol
## Con el obi de Kiyohime: siguió cargando después de llena y se lo desata del cuerpo; y ya quedó atado a la katana.
signal carga_obi
signal obi_atado
## Con el abanico de Kuroyama: lo mismo, y la katana se volvió abanico.
signal carga_viento

## Cada pose: dónde está la mano, hacia dónde apunta la hoja y hacia dónde mira el filo.
## Ejes de la araña: +Z adelante, +X su izquierda.
## Los del combo no dicen cuánto pegan: eso depende de por cuál va (ver PASOS). El daño del 2 es para cuando sale en el aire.
const GOLPES := [
	{ # de arriba a la izquierda hacia abajo a la derecha
		"prep": 0.15, "corte": 0.11, "vuelta": 0.30, "impulso": 3.5, "torso": [0.35, -0.35],
		"poses": [[Vector3(0.30, 1.15, 0.80), Vector3(0.60, 0.75, -0.30), Vector3(0.2, 0.3, 1)],
			[Vector3(0.05, 1.00, 1.15), Vector3(0.20, 0.30, 1.0), Vector3(-0.7, -0.6, 0.2)],
			[Vector3(-0.25, 0.80, 0.95), Vector3(-0.85, -0.05, 0.50), Vector3(-0.4, -0.5, -0.7)]],
	},
	{ # vuelve de derecha a izquierda, parejo
		"prep": 0.13, "corte": 0.11, "vuelta": 0.30, "impulso": 3.5, "torso": [-0.40, 0.35],
		"poses": [[Vector3(-0.28, 0.90, 0.85), Vector3(-0.95, 0.20, -0.10), Vector3(0, 0, 1)],
			[Vector3(0.0, 0.94, 1.17), Vector3(0.0, 0.20, 1.0), Vector3(1, 0, 0)],
			[Vector3(0.28, 0.95, 0.92), Vector3(0.95, 0.15, 0.20), Vector3(0.2, 0, -1)]],
	},
	{ # de arriba hacia abajo, pesado: cierra el primer combo
		"dano": 25.0, "estamina": 14.0, "fuerza": 1.7, "prep": 0.27, "corte": 0.10, "vuelta": 0.45, "impulso": 5.0, "torso": [0.0, 0.0],
		"poses": [[Vector3(0.0, 1.55, 0.70), Vector3(0.05, 0.75, -0.65), Vector3(0, 0.65, 0.75)],
			[Vector3(0.0, 1.35, 1.10), Vector3(0.0, 0.70, 0.72), Vector3(0, -0.72, 0.70)],
			[Vector3(0.0, 0.85, 1.15), Vector3(0.0, -0.10, 1.0), Vector3(0, -1, -0.1)]],
	},
	{ # cayendo sobre alguien: empieza igual que el anterior y termina clavando hacia abajo
		"dano": 15.0, "estamina": 14.0, "fuerza": 1.7, "prep": 0.27, "corte": 0.10, "vuelta": 0.45, "impulso": 0.0, "torso": [0.0, 0.0],
		"poses": [[Vector3(0.0, 1.55, 0.70), Vector3(0.05, 0.75, -0.65), Vector3(0, 0.65, 0.75)],
			[Vector3(0.0, 1.10, 1.15), Vector3(0.0, 0.0, 1.0), Vector3(0, -1, 0)],
			[Vector3(0.0, 0.65, 1.00), Vector3(0.0, -1.0, -0.15), Vector3(0, 0.15, -1)]],
	},
	{ # sube en diagonal, de abajo a la izquierda hacia arriba a la derecha: deja la katana lista para el cierre
		"prep": 0.14, "corte": 0.11, "vuelta": 0.32, "impulso": 4.0, "torso": [0.40, -0.35],
		"poses": [[Vector3(0.28, 0.72, 0.88), Vector3(0.80, -0.35, 0.30), Vector3(-0.4, 0.4, 0.9)],
			[Vector3(0.02, 0.95, 1.15), Vector3(0.10, 0.20, 1.0), Vector3(-0.7, 0.7, 0.0)],
			[Vector3(-0.20, 1.28, 0.92), Vector3(-0.50, 0.85, 0.25), Vector3(-0.5, -0.1, -0.8)]],
	},
	{ # el cargado: junta fuerza con la katana en alto a la derecha y barre todo el frente. Daño y fuerza salen de CARGA_*
		"dano": 60.0, "fuerza": 2.6, "prep": 0.20, "corte": 0.13, "vuelta": 0.50, "impulso": 9.0, "torso": [-0.85, 0.75],
		"poses": [[Vector3(-0.26, 1.22, 0.78), Vector3(-0.60, 0.80, -0.35), Vector3(-0.2, 0.3, 0.9)],
			[Vector3(0.0, 0.92, 1.18), Vector3(0.0, 0.05, 1.0), Vector3(1, 0.1, 0)],
			[Vector3(0.28, 1.05, 0.90), Vector3(0.95, 0.35, 0.05), Vector3(0.1, 0, -1)]],
	},
	{ # el aguijón: la katana espera en alto apuntando adelante, y sale derecha como una lanza. Llega LANZA más lejos
		"dano": 60.0, "fuerza": 2.6, "prep": 0.22, "corte": 0.13, "vuelta": 0.55, "impulso": 11.0, "torso": [0.0, 0.0],
		"poses": [[Vector3(0.0, 1.45, 0.52), Vector3(0.0, 0.18, 1.0), Vector3(0, -1, 0.18)],
			[Vector3(0.0, 1.20, 0.98), Vector3(0.0, 0.0, 1.0), Vector3(0, -1, 0)],
			[Vector3(0.0, 0.95, 1.20), Vector3(0.0, -0.10, 1.0), Vector3(0, -1, -0.1)]],
	},
	{ # el coletazo: la katana se cruza adelante, la cola sube (ver cola()) y baja con el tambor. No corta: pega la onda
		"dano": 75.0, "fuerza": 2.4, "prep": 0.26, "corte": 0.10, "vuelta": 0.60, "impulso": 0.0, "torso": [0.0, 0.0],
		"poses": [[Vector3(-0.05, 0.86, 1.02), Vector3(-0.95, 0.28, 0.10), Vector3(0.1, 0.3, 1)],
			[Vector3(-0.05, 0.98, 1.04), Vector3(-0.95, 0.18, 0.15), Vector3(0.1, 0.3, 1)],
			[Vector3(-0.05, 1.05, 1.00), Vector3(-0.95, 0.10, 0.20), Vector3(0.1, 0.3, 1)]],
	},
	# la ráfaga de la mantis: cuatro cortes pegados, con las hoces fantasma. Uno sigue al otro solo (ver SEGUIDO).
	# Los tres primeros son los del combo, más rápidos y largos; el último baja de arriba con las dos hoces juntas
	{
		"dano": 18.0, "fuerza": 2.1, "prep": 0.16, "corte": 0.10, "vuelta": 0.45, "impulso": 7.0, "torso": [0.55, -0.45],
		"poses": [[Vector3(0.30, 1.20, 0.80), Vector3(0.70, 0.75, -0.40), Vector3(0.2, 0.3, 1)],
			[Vector3(0.05, 1.00, 1.18), Vector3(0.20, 0.25, 1.0), Vector3(-0.7, -0.6, 0.2)],
			[Vector3(-0.28, 0.80, 0.95), Vector3(-0.95, -0.05, 0.40), Vector3(-0.4, -0.5, -0.7)]],
	},
	{
		"dano": 18.0, "fuerza": 2.1, "prep": 0.10, "corte": 0.10, "vuelta": 0.45, "impulso": 4.5, "torso": [-0.50, 0.45],
		"poses": [[Vector3(-0.28, 0.88, 0.85), Vector3(-0.95, 0.10, -0.10), Vector3(0, 0, 1)],
			[Vector3(0.0, 0.92, 1.20), Vector3(0.0, 0.10, 1.0), Vector3(1, 0, 0)],
			[Vector3(0.28, 1.00, 0.92), Vector3(0.95, 0.20, 0.10), Vector3(0.2, 0, -1)]],
	},
	{
		"dano": 20.0, "fuerza": 2.1, "prep": 0.10, "corte": 0.10, "vuelta": 0.45, "impulso": 4.5, "torso": [0.50, -0.45],
		"poses": [[Vector3(0.28, 0.74, 0.88), Vector3(0.85, -0.30, 0.25), Vector3(-0.4, 0.4, 0.9)],
			[Vector3(0.02, 0.95, 1.18), Vector3(0.10, 0.18, 1.0), Vector3(-0.7, 0.7, 0.0)],
			[Vector3(-0.20, 1.28, 0.92), Vector3(-0.55, 0.85, 0.20), Vector3(-0.5, -0.1, -0.8)]],
	},
	{
		"dano": 34.0, "fuerza": 2.8, "prep": 0.24, "corte": 0.10, "vuelta": 0.60, "impulso": 9.0, "torso": [0.0, 0.0],
		"poses": [[Vector3(0.0, 1.55, 0.70), Vector3(0.05, 0.75, -0.65), Vector3(0, 0.65, 0.75)],
			[Vector3(0.0, 1.35, 1.12), Vector3(0.0, 0.65, 0.76), Vector3(0, -0.72, 0.70)],
			[Vector3(0.0, 0.82, 1.18), Vector3(0.0, -0.12, 1.0), Vector3(0, -1, -0.1)]],
	},
	{ # el farolazo: la katana se cruza adelante y no se mueve de ahí; ella tira la cola al costado, y con ese envión la cadena hace girar el farol
		"dano": 62.0, "fuerza": 2.6, "prep": 0.20, "corte": 0.74, "vuelta": 0.45, "impulso": 0.0, "torso": [-0.22, 0.28],
		"poses": [[Vector3(-0.05, 0.86, 1.02), Vector3(-0.95, 0.28, 0.10), Vector3(0.1, 0.3, 1)],
			[Vector3(-0.05, 0.92, 1.04), Vector3(-0.95, 0.22, 0.15), Vector3(0.1, 0.3, 1)],
			[Vector3(-0.05, 0.96, 1.02), Vector3(-0.95, 0.18, 0.18), Vector3(0.1, 0.3, 1)]],
	},
	{ # estocada: recoge la katana y la clava derecho. La hoja se tuerce contra el torso, así va casi derecha
		"prep": 0.13, "corte": 0.10, "vuelta": 0.30, "impulso": 6.0, "torso": [-0.45, 0.20],
		"poses": [[Vector3(-0.12, 0.98, 0.70), Vector3(0.42, 0.10, 0.90), Vector3(1, 0, 0.2)],
			[Vector3(-0.04, 0.98, 1.00), Vector3(0.12, 0.05, 1.0), Vector3(1, 0, 0)],
			[Vector3(0.0, 0.96, 1.20), Vector3(-0.05, 0.0, 1.0), Vector3(1, 0, 0)]],
	},
	{ # de arriba a la derecha hacia abajo a la izquierda: el primero, espejado
		"prep": 0.14, "corte": 0.11, "vuelta": 0.30, "impulso": 3.5, "torso": [-0.40, 0.40],
		"poses": [[Vector3(-0.28, 1.18, 0.80), Vector3(-0.65, 0.75, -0.30), Vector3(-0.2, 0.3, 1)],
			[Vector3(-0.02, 1.00, 1.15), Vector3(-0.15, 0.30, 1.0), Vector3(0.7, -0.6, 0.2)],
			[Vector3(0.25, 0.80, 0.95), Vector3(0.85, -0.05, 0.50), Vector3(0.4, -0.5, -0.7)]],
	},
	{ # barre de izquierda a derecha, con todo el cuerpo. Va a media altura: más abajo le pasa por debajo a las pinzas
		"prep": 0.13, "corte": 0.12, "vuelta": 0.32, "impulso": 4.0, "torso": [0.60, -0.55],
		"poses": [[Vector3(0.28, 0.92, 0.85), Vector3(0.95, 0.25, -0.10), Vector3(0, 0, 1)],
			[Vector3(0.0, 0.98, 1.16), Vector3(0.0, 0.26, 1.0), Vector3(-1, 0, 0)],
			[Vector3(-0.28, 0.96, 0.92), Vector3(-0.95, 0.20, 0.20), Vector3(-0.2, 0, -1)]],
	},
	{ # sube derecho por el medio, de abajo hacia arriba
		"prep": 0.15, "corte": 0.11, "vuelta": 0.32, "impulso": 4.5, "torso": [0.15, -0.10],
		"poses": [[Vector3(0.05, 0.62, 0.95), Vector3(0.10, -0.55, 0.85), Vector3(0, 0.85, 0.55)],
			[Vector3(0.0, 0.98, 1.16), Vector3(0.0, 0.15, 1.0), Vector3(0, 1, -0.15)],
			[Vector3(0.0, 1.42, 0.90), Vector3(0.0, 0.95, 0.10), Vector3(0, 0.1, -1)]],
	},
	{ # cierra el segundo combo: junta todo el cuerpo a la derecha y barre el frente entero
		"prep": 0.22, "corte": 0.13, "vuelta": 0.45, "impulso": 6.0, "torso": [-0.85, 0.80],
		"poses": [[Vector3(-0.28, 1.10, 0.78), Vector3(-0.85, 0.50, -0.35), Vector3(-0.2, 0.3, 0.9)],
			[Vector3(0.0, 0.92, 1.18), Vector3(0.0, 0.08, 1.0), Vector3(1, 0.1, 0)],
			[Vector3(0.28, 0.95, 0.90), Vector3(0.95, 0.10, 0.05), Vector3(0.1, 0, -1)]],
	},
	{ # cierra el tercero: espera con la katana atrás y clava a fondo, con un paso largo
		"prep": 0.24, "corte": 0.11, "vuelta": 0.45, "impulso": 6.0, "torso": [-0.65, 0.35],
		"poses": [[Vector3(-0.10, 1.15, 0.66), Vector3(0.60, 0.10, 0.80), Vector3(1, 0, 0.2)],
			[Vector3(-0.04, 1.06, 1.00), Vector3(0.20, 0.04, 1.0), Vector3(1, 0, 0)],
			[Vector3(0.0, 0.95, 1.22), Vector3(-0.05, -0.05, 1.0), Vector3(1, 0, 0)]],
	},
	{ # se desata el obi: baja la katana al costado, la pasa por adelante llevándose la tela, y la levanta con el obi ya atado. No pega
		"dano": 0.0, "fuerza": 1.0, "prep": 0.24, "corte": 0.62, "vuelta": 0.34, "impulso": 0.0, "torso": [-0.75, 0.55],
		"poses": [[Vector3(-0.26, 0.74, 0.86), Vector3(-0.90, -0.20, 0.20), Vector3(0, 0, 1)],
			[Vector3(0.10, 0.92, 1.14), Vector3(0.55, 0.25, 0.80), Vector3(1, 0, -0.4)],
			[Vector3(0.0, 1.42, 0.92), Vector3(0.06, 1.0, 0.16), Vector3(0, 0.1, -1)]],
	},
	{ # el Vendaval: con la katana vuelta abanico, lo echa atrás a la derecha y barre todo el frente. No corta: pega el viento
		"dano": 26.0, "fuerza": 2.4, "prep": 0.26, "corte": 0.17, "vuelta": 0.62, "impulso": 0.0, "torso": [-0.90, 0.80],
		"poses": [[Vector3(-0.26, 1.24, 0.78), Vector3(-0.66, 0.74, -0.30), Vector3(-0.2, 0.3, 0.9)],
			[Vector3(0.0, 0.98, 1.18), Vector3(0.0, 0.22, 1.0), Vector3(1, 0.1, 0)],
			[Vector3(0.28, 1.08, 0.90), Vector3(0.92, 0.42, 0.05), Vector3(0.1, 0, -1)]],
	},
]
## Los combos del piso. Cada vez que se empieza uno toca el siguiente de la lista, así dos seguidos nunca son iguales.
## En cada uno, un golpe termina del lado del que sale el otro. En el aire sale EN_CAIDA o CLAVADA.
const COMBOS := [
	[0, 1, 4, 14, 15, 2],
	[14, 15, 1, 13, 16, 17],
	[13, 1, 0, 16, 15, 18],
]
## Lo que pega cada golpe según por cuál va, salga el que salga: el combo entero suma 127, y paga llegar al final.
const PASOS := [
	{"dano": 12.0, "estamina": 5.0, "fuerza": 1.0},
	{"dano": 12.0, "estamina": 5.0, "fuerza": 1.0},
	{"dano": 15.0, "estamina": 6.0, "fuerza": 1.2},
	{"dano": 20.0, "estamina": 7.0, "fuerza": 1.3},
	{"dano": 26.0, "estamina": 8.0, "fuerza": 1.5},
	{"dano": 42.0, "estamina": 9.0, "fuerza": 2.0},
]
## Las que clavan derecho: también le entran al que está pegado, entre ella y la hoja.
const ESTOCADAS := [13, 18]
## Cuánto se enciende la estela del corte con el que cierra el combo; los de antes van subiendo hasta ahí. Solo se ve.
const BRILLO_CIERRE := 0.9
## Colgada de la pared o del techo son siempre estos dos, y no se carga.
const COMBO_COLGADA := [0, 1]
const EN_CAIDA := 2
const CLAVADA := 3
const CARGADO := 5
const AGUIJON := 6
const RETUMBO := 7
const RAFAGA := [8, 9, 10, 11]
const FAROLAZO := 12
const DESATA := 19
const VENDAVAL := 20
const MANO := Vector3(0.14, 0.66, 1.06)
## Cuánto más grande que en el modelo se ve la katana, agrandada desde la empuñadura. Lo que corta crece igual.
const ESCALA := 1.15
const HOJA := Vector3(0.50, 0.86, 0.12)
const FILO := Vector3(0.86, -0.50, 0.0)
## Desde qué momento de la vuelta se puede encadenar el golpe siguiente.
const ENLACE := 0.06
## Lo mismo después del cierre: una pausa corta que marca que el combo terminó.
const ENLACE_CIERRE := 0.16
## Después de terminar un corte, cuánto se espera el toque siguiente antes de volver a empezar el combo.
const GRACIA := 0.35

## Mantener apretado: si se suelta antes de CARGA_MINIMA sale el corte común; en CARGA_LLENA pega lo máximo.
## Se puede aguantar cargada todo lo que se quiera.
## Cada corte gasta su "estamina" al arrancar, y si no alcanza no sale. El combo entero gasta 40
## (ver PASOS): con la barra llena salen dos seguidos y quedan dos dashes, pero no sale un tercero. Cargar gasta además esto por
## segundo hasta llenarse (25 en total con el corte del que sale); si se acaba, la carga queda por ahí.
const ESTAMINA_CARGA := 20.0
const CARGA_MINIMA := 0.35
const CARGA_LLENA := 1.0
## Con la carga mínima, qué parte del daño y de la fuerza del cargado tiene.
const PARTE_MINIMA := 0.40
## Con el sombrero del escorpión: si se sigue apretando este tiempo después de llenarse, el cargado se vuelve
## aguijón. Pega lo mismo y además deja este veneno, que entra de a poco (ver combate/vida.gd).
const CARGA_VENENO := 0.6
const VENENO := 30.0
## Cuánto más allá de la hoja llega la punta del aguijón al clavar, en metros. La dibuja aura_carga.gd.
const LANZA := 2.4
## Con el tambor del sapo atado a la cola: el mismo rato de más, y al soltar da un coletazo contra el piso.
## Salen tres olas rectas seguidas hacia adelante, cada una con un tercio del daño (ver combate/onda_tambor.gd).
## Cuánto levanta la cola mientras junta fuerza, armada, y al pegar, en radianes.
const COLA_JUNTA := 0.30
const COLA_ARMADA := 0.80
const COLA_PEGA := -0.30
const COLA_REBOTA := 0.55
## Con las garras fantasma de la mantis: el mismo rato de más, y al soltar salen los cuatro cortes de RAFAGA. Suman 90, como
## el aguijón con su veneno. Entre uno y otro queda esta pausa, en la que se puede salir con un dash.
const SEGUIDO := 0.04
## Cuánto más allá de la hoja cortan las hoces fantasma, en metros. Las dibuja trofeos/garras.gd.
const HOCES := 1.3
## Con el farol del gekko: el mismo rato de más. Al soltar tira la cola al costado, y por la inercia el farol da la vuelta entera alrededor de ella, arrastrándose por el
## piso, como la barrida del gekko: sale de atrás, abre hasta donde está el enemigo (o a FAROL_SUELTO si no hay ninguno), vuelve
## atrás, y deja fuego por donde pasa. El golpe y el fuego entero suman 90, como los demás premios (ver combate/farolazo.gd).
const FAROL_CERCA := 3.4
const FAROL_LEJOS := 6.8
const FAROL_SUELTO := 5.2
## A qué distancia arranca y termina, y desde qué ángulo sale (0 es adelante; negativo, su derecha).
const FAROL_PUNTAS := 2.8
const FAROL_DESDE := -3.4
## El coletazo que lo hace girar: cuánto la echa para el otro lado al cargar, hasta dónde la tira, y cuánto la corre el farol
## cuando llega de vuelta (radianes; positivo, a su derecha). En qué parte de la vuelta termina de tirarla, y desde cuál se mueve
## el farol, que sale tarde.
const COLETAZO := Vector3(-0.60, 0.95, -0.28)
const COLETAZO_ALZA := 0.20
const COLETAZO_DURA := 0.20
const FAROL_TARDA := 0.10
## A qué altura va, y hasta cuál sube si el enemigo está trepado (si está más abajo que FAROL_SUBE, va al ras).
const FAROL_RAS := 0.50
const FAROL_SUBE := 2.4
const FAROL_ALTO := 6.0
## Con el obi de Kiyohime: el mismo rato de más, pero no es un golpe. Se lo desata del cuerpo y lo ata a la katana (golpe DESATA),
## y por OBI_DURA segundos los golpes del combo llegan esto más lejos, dejan marcas en el enemigo, y el que cierra las
## descarga (ver combate/marcas_obi.gd). No se acaba en medio de un golpe.
## Al descargarlas ya cumplió: vuelve solo al moño, y hay que atarlo de nuevo. Lo dibuja trofeos/obi.gd.
const OBI_DURA := 10.0
const OBI_ALCANCE := 1.0
## Las marcas son los golpes seguidos que acertó, y el combo va siempre por ahí: errar, saltar o esquivar no lo reinicia. Se cortan
## si le pegan, o si pasa esto sin acertar otro.
const SEGUIDOS_ESPERAN := 8.0
const OBI_ESTELA := Color(0.42, 0.95, 0.80)
const OBI_ESTELA_LLENA := Color(1.0, 0.62, 0.32)
## Con el abanico de Kuroyama: el mismo rato de más. La katana se vuelve abanico, y al soltar sale una pared de viento que saca
## poco pero gasta mucha postura y corre al jefe (combate/vendaval.gd). Cada desvío junta viento, hasta VIENTO_TOPE, y el próximo
## Vendaval lo gasta todo: con el tope pega y empuja el doble. Un golpe de lleno le saca uno; sin desviar nada por
## VIENTO_ESPERA segundos se va yendo, uno cada VIENTO_SE_VA.
const VIENTO_TOPE := 3
const VIENTO_ESPERA := 10.0
const VIENTO_SE_VA := 2.5
## Un toque hecho un poco antes de tiempo igual cuenta.
const MEMORIA := 0.35
const ALCANCE_AYUDA := 4.6
## La estocada del aguijón busca sola: hasta qué distancia, cuánto hacia cada lado de donde se mira, cuánto
## pesa estar bien en el medio contra estar cerca (metros por radián), y cuánto se inclina para abajo y para arriba.
const ALCANCE_AYUDA_AGUIJON := 11.0
const ABERTURA_AGUIJON := deg_to_rad(55)
const PESO_CENTRO := 8.0
## Con el tambor, el cargado sale para donde mira la cámara. Si hay un enemigo a menos de esto del medio de la
## pantalla, derecho a él: a la distancia de las olas, un pequeño desvío ya las hace pasar de largo.
const ABERTURA_TAMBOR := deg_to_rad(15)
const INCLINA := Vector2(-0.40, 0.60)
const RAPIDEZ_INCLINA := 18.0
## Colgada, cuánto puede separar la hoja de la superficie para llegar al que está más afuera (o más abajo, en el techo).
const INCLINA_COLGADA := Vector2(-0.25, 1.25)

## El zumbido de la carga: tono y volumen (en decibeles) al empezar y con la carga llena.
const ZUMBIDO_TONO := Vector2(0.7, 1.45)
const ZUMBIDO_NIVEL := Vector2(-22.0, 0.0)

## Qué tan rápido vuelve la katana a su lugar cuando no corta, y cuando se levanta para defender.
const RAPIDEZ_VOLVER := 12.0
const RAPIDEZ_DEFENSA := 60.0

var golpe := -1            ## -1 = sin atacar
## El botón de atacar sigue apretado. Lo pone arana.gd.
var apretado := false
## Si está, atacar gasta estamina. La pone arana.gd.
var estamina: EstaminaArana
## Lleva el sombrero del escorpión: el cargado puede envenenar. Lo pone arana.gd.
var venenosa := false
## Lleva el tambor del sapo: el cargado puede terminar en coletazo. Lo pone arana.gd.
var con_tambor := false
## Lleva las garras de la mantis: el cargado puede terminar en ráfaga. Lo pone arana.gd.
var con_garras := false
## Lleva el farol del gekko: el cargado puede terminar en farolazo. Lo pone arana.gd.
var con_farol := false
## Lleva el obi de Kiyohime: seguir cargando se lo ata a la katana. Lo pone arana.gd.
var con_obi := false:
	set(si):
		con_obi = si
		_guardar_obi()
## Lleva el abanico de Kuroyama: el cargado puede terminar en Vendaval. Lo pone arana.gd.
var con_abanico := false:
	set(si):
		con_abanico = si
		viento = 0
## Cuánto viento lleva juntado, y cuánto falta para que se vaya uno.
var viento := 0
var _viento_queda := 0.0
var _soplo := false        # el viento de este abanicazo ya salió
## Cuántos segundos le quedan atado a la katana.
var obi_queda := 0.0
## Los golpes que lleva acertados al hilo con el obi atado, y cuánto falta para que se corten.
var seguidos := 0
var seguidos_queda := 0.0
var _descargo := false     # ya descargó: cuando la hoja termina de pasar, vuelve al cuerpo
var _acerto := false       # el corte en curso ya sumó, aunque toque a varios
## Dónde va el medio del farol mientras carga y barre, en el mundo.
var farol_lugar := Vector3.ZERO
var _farol_abre := FAROL_SUELTO   # hasta dónde abre la hoz, y a qué altura
var _farol_sube := 0.0
var _farolazo: Farolazo
var cargando := false      ## junta fuerza para el cargado, hasta que se suelte
var bloqueada := false     ## mientras defiende o está aturdida, no arranca ningún corte
var en_aire := false
## Está agarrada a una pared o al techo. Lo pone arana.gd.
var colgada := false
## Si el corte salió en el aire, la katana queda en alto mientras esto sea verdadero.
var esperar := false
## Hay alguien justo abajo: en vez de cortar adelante, clava.
var hacia_abajo := false
## Los cortes que salen en el aire pegan esto más fuerte. Lo pone arana.gd según de qué altura cae.
## Cayendo de alto (más de 1) no espera a tener a alguien abajo: clava en seguida y baja clavando
## hasta el piso, así el espadazo fuerte arranca al apretar y no recién al llegar.
var fuerza_caida := 1.0
## Cayendo de alto, la katana sube en esta parte del tiempo de siempre.
const PREP_CAYENDO := 0.55
var _cayendo := false
var _t := 0.0
var _cual := 0             # qué combo de COMBOS toca, y por qué corte va
var _paso := 0
var _empezado := false     # ya salió algún corte de ese combo
var _gracia := 0.0
var _carga := 0.0          # segundos cargando
## Cuánto apunta para arriba (o para abajo) la estocada del aguijón, en radianes.
var inclinacion := 0.0
var _inclina_meta := 0.0
var _veneno := 0.0         # segundos cargando después de llena, con alguna prenda puesta
var _pedido := 0.0
var _desde_mano := MANO
var _desde_giro := Quaternion.IDENTITY
var _desde_torso := 0.0
var _desde_t := 0.0
var _mano := MANO
var _giro := Quaternion.IDENTITY
var _torso := 0.0
var _cortando := false
var _meta_mano := MANO
var _meta_giro := Quaternion.IDENTITY
var _rapidez := RAPIDEZ_VOLVER
var _rebote := 0.0
var _medio := Vector3.ZERO
var _zumbido: AudioStreamPlayer
var _zumbido_nivel := 0.0
var _chispazo := 0.0       # cuánto falta para el próximo, con la carga llena
var aura := AuraCarga.new()

@onready var filo: Filo = $Filo
@onready var arana: Node3D = get_parent()


func _ready() -> void:
	_zumbido = Sonidos.repetido(self, "carga")
	_zumbido_nivel = _zumbido.volume_db
	aura.katana = self
	add_child(aura)
	filo.impacto.connect(_al_pegar)


func atacar() -> void:
	_pedido = MEMORIA


func cayendo() -> bool:
	return _cayendo and golpe >= 0


func atacando() -> bool:
	return golpe >= 0


## La hoja ya salió y todavía no terminó de cortar.
func en_corte() -> bool:
	return golpe >= 0 and golpe not in [RETUMBO, FAROLAZO, DESATA, VENDAVAL] and not cargando and _t >= GOLPES[golpe].prep and _t < GOLPES[golpe].prep + GOLPES[golpe].corte


## De 0 a 1: cuánto lleva cargado.
func carga() -> float:
	return clampf(_carga / CARGA_LLENA, 0.0, 1.0)


## De 0 a 1: cuánto lleva el cargado lleno para volverse aguijón, coletazo o ráfaga. Sin ninguna prenda, siempre 0.
func carga_de_veneno() -> float:
	return clampf(_veneno / CARGA_VENENO, 0.0, 1.0)


func _es_cargado() -> bool:
	return golpe in [CARGADO, AGUIJON, RETUMBO, FAROLAZO, DESATA, VENDAVAL] or golpe in RAFAGA


## Segundos desde que arrancó el corte en curso.
func momento() -> float:
	return _t


## Está en la ráfaga: armada, o en cualquiera de sus cuatro cortes.
func en_rafaga() -> bool:
	return golpe in RAFAGA


func _al_pegar(zona: ZonaGolpeable, g: Golpe) -> void:
	Impacto.mostrar(arana.get_parent(), g)
	if g.marca:
		MarcasObi.pegar(arana, zona, g)
	if zona.vida.veneno > 0.0 and g.veneno > 0.0:
		Sonidos.tocar(arana, "veneno_salpica")
		Envenenado.mostrar(zona)


## Corta el golpe por la mitad. La katana vuelve sola a su lugar.
func cancelar() -> void:
	golpe = -1
	_pedido = 0.0
	_otro_combo()
	_gracia = 0.0
	_soltar_carga()
	filo.terminar()


## Lleva la katana a una postura. Hay que llamarla en cada paso; si no, vuelve a descansar.
func sostener(mano: Vector3, hoja: Vector3, corte: Vector3, rapidez := RAPIDEZ_DEFENSA) -> void:
	_meta_mano = mano
	_meta_giro = _orientar([mano, hoja, corte])
	_rapidez = rapidez


## El golpe desviado empuja la katana un instante.
func rebotar() -> void:
	_mano += Vector3(0.0, 0.10, -0.16)
	_giro = Quaternion(Vector3.RIGHT, -0.45) * _giro
	_rebote = 0.16


func medio_de_la_hoja() -> Vector3:
	return _medio


## En la preparación todavía se puede girar; después el golpe ya salió.
func puede_girar() -> bool:
	return golpe < 0 or cargando or _t < GOLPES[golpe].prep or _sale_la_lanza()


## Mientras la lanza sale, todavía persigue al que busca.
func _sale_la_lanza() -> bool:
	return golpe == AGUIJON and not cargando and _t < GOLPES[AGUIJON].prep + GOLPES[AGUIJON].corte * 0.6


## Tiene el obi atado a la katana.
func obi_activo() -> bool:
	return obi_queda > 0.0


## Lo suelta de la katana, y vuelve a enrollarse en el cuerpo. Si solo se acabó el tiempo, las marcas esperan a que lo ate de
## nuevo (SEGUIDOS_ESPERAN); si no, se pierden.
func _guardar_obi(esperan := false) -> void:
	obi_queda = 0.0
	_descargo = false
	if filo:
		filo.tono = Filo.COMUN
		filo.lleno = Filo.DORADO
	if not esperan:
		cortar_seguidos()


## Un golpe con el obi entró. Dice cuántos van.
func acertar() -> int:
	if not _acerto:
		_acerto = true
		seguidos += 1
	seguidos_queda = SEGUIDOS_ESPERAN
	return seguidos


## El golpe que cierra entró: descarga las marcas y el obi vuelve al moño.
func descargar() -> void:
	_descargo = true
	cortar_seguidos()


## Le pegaron, tardó demasiado o ya las descargó: vuelve a empezar de cero.
func cortar_seguidos() -> void:
	seguidos = 0
	if is_inside_tree():
		get_tree().call_group("marcas_obi", "irse")


func actualizar(delta: float) -> void:
	if obi_activo():
		obi_queda = maxf(obi_queda - delta, 0.01 if golpe >= 0 else 0.0)
		if _descargo and not en_corte():
			_guardar_obi()
			Sonidos.tocar(arana, "tela_tira", -4.0, 0.8)
		elif obi_queda <= 0.0:
			_guardar_obi(true)
			Sonidos.tocar(arana, "tela_tira", -4.0, 0.8)
	if seguidos > 0:
		seguidos_queda -= delta
		if seguidos_queda <= 0.0:
			cortar_seguidos()
	if viento > 0 and not cargando and golpe != VENDAVAL:
		_viento_queda -= delta
		if _viento_queda <= 0.0:
			viento -= 1
			_viento_queda = VIENTO_SE_VA
	# un toque que sigue apretado espera a que termine el corte en curso, así se puede cargar en medio del combo
	if golpe < 0 or not apretado:
		_pedido -= delta
	_gracia -= delta
	if golpe != AGUIJON and not (colgada and golpe >= 0):
		_inclina_meta = 0.0
	elif _sale_la_lanza():
		apuntar()
	if golpe == RETUMBO and not cargando and _t < GOLPES[RETUMBO].prep:
		apuntar()  # soltó recién: hasta que baja la cola sigue la mira
	if golpe == FAROLAZO and (cargando or _t < GOLPES[FAROLAZO].prep):
		if not cargando:
			apuntar()
		farol_lugar = Farolazo.al_piso(arana, farol_en(0.0))
	if golpe == VENDAVAL and not cargando and _t < GOLPES[VENDAVAL].prep:
		apuntar()
	inclinacion = lerpf(inclinacion, _inclina_meta, 1.0 - exp(-RAPIDEZ_INCLINA * delta))
	if golpe >= 0:
		_avanzar(delta)
	elif _pedido > 0.0 and not bloqueada:
		if _gracia <= 0.0 or _paso >= _combo().size():
			_otro_combo()
			_paso = _paso_que_toca(0)
		if _pagar(_paso):
			_empezar(_combo()[_paso])
	if golpe >= 0:
		_animar()
	else:
		_descansar(delta)


func _avanzar(delta: float) -> void:
	var antes := _t
	_t += delta
	var g: Dictionary = GOLPES[golpe]
	if cargando:
		_cargar(delta)
		return
	if golpe in _combo() and not _cayendo and not en_aire and not colgada and apretado and _pedido <= 0.0 and antes < g.prep and _t >= g.prep:
		_empezar_a_cargar()
		return
	if _cayendo and esperar and fuerza_caida <= 1.0 and _t >= g.prep and not _cortando:
		_t = g.prep - 0.001
	elif _cayendo and not _cortando and golpe == EN_CAIDA and (hacia_abajo or fuerza_caida > 1.0) and _t >= g.prep * PREP_CAYENDO:
		golpe = CLAVADA
		g = GOLPES[golpe]
	elif golpe == CLAVADA and en_aire:  # sigue clavando hasta tocar el piso
		_t = minf(_t, g.prep + g.corte - 0.001)
	if golpe in RAFAGA and golpe != RAFAGA[-1] and not en_aire and _t >= g.prep + g.corte + SEGUIDO:
		_seguir_rafaga()
		return
	var cierre: bool = _cayendo or _es_cargado() or _paso >= _combo().size() - 1
	if _pedido > 0.0 and _t >= g.prep + g.corte + (ENLACE_CIERRE if cierre else ENLACE) and _pagar(_paso_que_toca(0 if cierre else _paso + 1)):
		_pasar(cierre)
		_empezar(_combo()[_paso])
	elif _t >= g.prep + g.corte + g.vuelta:
		_pasar(cierre)
		_gracia = GRACIA
		golpe = -1
		_soltar_carga()
		_mano = MANO
		_giro = Quaternion.IDENTITY
		_torso = 0.0


## Los golpes del combo que está haciendo.
func _combo() -> Array:
	return COMBO_COLGADA if colgada else COMBOS[_cual]


## Terminó un corte: queda listo el que sigue, o el primero de otro combo.
func _pasar(cierre: bool) -> void:
	if cierre:
		_otro_combo()
	else:
		_paso += 1
	_paso = _paso_que_toca(_paso)


## Con el obi atado, el combo va por los golpes que acertó.
func _paso_que_toca(paso: int) -> int:
	return mini(seguidos, PASOS.size() - 1) if obi_activo() and not colgada else paso


func _otro_combo() -> void:
	if _empezado:
		_cual = (_cual + 1) % COMBOS.size()
	_empezado = false
	_paso = 0


## Es el último golpe de un combo del piso.
func _cierra() -> bool:
	return not _cayendo and not colgada and not _es_cargado() and _paso == PASOS.size() - 1


## Gasta lo que cuesta el corte de ese paso, o el que sale en el aire. Falso si no alcanza.
func _pagar(paso: int) -> bool:
	return not estamina or estamina.gastar(GOLPES[EN_CAIDA].estamina if en_aire else PASOS[paso].estamina)


# ---- el cargado

func _empezar_a_cargar() -> void:
	cargando = true
	golpe = CARGADO
	_t = 0.0
	_carga = 0.0
	_veneno = 0.0
	_partir_de_aca()


func _cargar(delta: float) -> void:
	if en_aire:  # se quedó sin piso, o la enganchó la telaraña
		cancelar()
		return
	apuntar()  # sigue al que tiene cerca hasta que suelta
	var antes := _carga
	if _carga >= CARGA_LLENA:
		if estamina:
			estamina.esperar()  # aguantando cargada no se recupera
	elif not estamina or estamina.gastar(ESTAMINA_CARGA * delta):
		_carga += delta
	filo.carga = clampf((_carga - CARGA_MINIMA) / (CARGA_LLENA - CARGA_MINIMA), 0.0, 1.0)
	_zumbar(delta)
	if antes < CARGA_LLENA and _carga >= CARGA_LLENA:
		Sonidos.tocar(arana, "cargada")
		carga_llena.emit()
	elif apretado and antes >= CARGA_LLENA and golpe == CARGADO and (venenosa or con_tambor or con_garras or con_farol or con_abanico or con_obi and not obi_activo()):
		_veneno += delta
		if _veneno >= CARGA_VENENO:
			if con_tambor:
				_volverse_coletazo()
			elif con_garras:
				_volverse_rafaga()
			elif con_farol:
				_volverse_farolazo()
			elif con_abanico:
				_volverse_vendaval()
			elif con_obi:
				_desatar_obi()
				return
			else:
				_volverse_aguijon()
	if apretado:
		return
	cargando = false
	_zumbido.stop()
	if _carga >= CARGA_MINIMA:
		_t = minf(_t, GOLPES[golpe].prep)  # el aguijón recién armado termina de levantar la katana
		return
	# fue un clic largo: sale el corte que tocaba, desde donde quedó la katana
	_soltar_carga()
	golpe = _combo()[_paso]
	_encender()
	_t = GOLPES[golpe].prep * 0.6
	_partir_de_aca()


func _volverse_aguijon() -> void:
	golpe = AGUIJON
	_t = 0.0
	_partir_de_aca()
	Sonidos.tocar(arana, "cargada", 0.0, 0.75)
	Sonidos.tocar(arana, "veneno_escupe")
	carga_envenenada.emit()


func _volverse_coletazo() -> void:
	golpe = RETUMBO
	_t = 0.0
	_partir_de_aca()
	Sonidos.tocar(arana, "cargada", 0.0, 0.6)
	Sonidos.tocar(arana, "tambor", -8.0, 1.5)
	carga_retumba.emit()


func _volverse_rafaga() -> void:
	golpe = RAFAGA[0]
	_t = 0.0
	_partir_de_aca()
	Sonidos.tocar(arana, "cargada", 0.0, 1.3)
	carga_fantasma.emit()


func _volverse_farolazo() -> void:
	golpe = FAROLAZO
	_t = 0.0
	_partir_de_aca()
	Sonidos.tocar(arana, "cargada", 0.0, 0.85)
	carga_farol.emit()


## Planta las patas con un pisotón, y la katana ya es el abanico.
func _volverse_vendaval() -> void:
	golpe = VENDAVAL
	_t = 0.0
	_soplo = false
	_partir_de_aca()
	arana.patas.hundir(0.34)
	PisoRoto.golpear(arana.get_parent(), arana.global_position, 1.3, false)
	Sonidos.tocar(arana, "cargada", 0.0, 0.9)
	Sonidos.tocar(arana, "rafaga", 6.0, 1.3)
	Sonidos.tocar(arana, "sapo_seco", 0.0, 1.5)
	get_tree().call_group("camara_accion", "sacudir", 0.16)
	carga_viento.emit()


## Desvió un golpe.
func juntar_viento() -> void:
	if not con_abanico:
		return
	_viento_queda = VIENTO_ESPERA
	if viento < VIENTO_TOPE:
		viento += 1
		Sonidos.tocar(arana, "rafaga", 2.0 + 2.0 * viento, 1.7 - 0.2 * viento)


## Le pegaron de lleno.
func perder_viento() -> void:
	viento = maxi(viento - 1, 0)


## De 0 a 1: cuánto lleva barrido el abanico.
func abanicazo() -> float:
	return smoothstep(0.0, 1.0, (_t - GOLPES[VENDAVAL].prep) / GOLPES[VENDAVAL].corte) if golpe == VENDAVAL and not cargando else 0.0


## Sale el viento, con todo lo juntado.
func _soplar() -> void:
	_soplo = true
	var g: Dictionary = GOLPES[VENDAVAL]
	Vendaval.soltar(arana, g.dano, g.fuerza, float(viento) / VIENTO_TOPE)
	Sonidos.tocar(arana, "rafaga", 14.0 + 1.5 * viento, 0.85 - 0.08 * viento)
	get_tree().call_group("camara_accion", "sacudir", 0.20 + 0.06 * viento)
	viento = 0


## No espera a que suelte: ya mantuvo apretado lo que hacía falta, y no hay nada que apuntar.
func _desatar_obi() -> void:
	golpe = DESATA
	_t = 0.0
	_soltar_carga()
	_partir_de_aca()
	Sonidos.tocar(arana, "cargada", 0.0, 1.15)
	Sonidos.tocar(arana, "serpiente_escamas", 2.0, 1.3)
	carga_obi.emit()


## De 0 a 1: cuánto se estiró para arriba mientras se desata el obi.
func alzada() -> float:
	var g: Dictionary = GOLPES[DESATA]
	return smoothstep(0.0, 1.0, (_t - g.prep) / g.corte) * (1.0 - smoothstep(0.2, 1.0, (_t - g.prep - g.corte) / g.vuelta))


func _atar_obi() -> void:
	obi_queda = OBI_DURA
	filo.tono = OBI_ESTELA
	filo.lleno = OBI_ESTELA_LLENA
	Sonidos.tocar(arana, "tela_pega", 2.0, 0.8)
	Sonidos.tocar(arana, "serpiente_campana", -6.0, 1.5)
	get_tree().call_group("camara_accion", "sacudir", 0.22)
	obi_atado.emit()


## Por dónde va el farol: s de 0 a 1 es la vuelta entera, de atrás a atrás, pasando primero por la derecha. Al que está trepado lo
## busca arriba solo cuando pasa por adelante.
func farol_en(s: float) -> Vector3:
	var a := FAROL_DESDE + s * TAU
	var abre := smoothstep(0.0, 0.28, s) * (1.0 - smoothstep(0.80, 1.0, s))
	var hacia := arana.global_basis.orthonormalized() * Vector3(sin(a), 0.0, cos(a))
	var alto := lerpf(FAROL_RAS, maxf(_farol_sube, FAROL_RAS), pow(maxf(cos(a), 0.0), 3.0))
	return arana.global_position + hacia * lerpf(FAROL_PUNTAS, _farol_abre, abre) + Vector3.UP * alto


## Un paso de la vuelta: u de 0 a 1.
func _barrer_farol(u: float) -> void:
	if u <= 0.0 or not _farolazo:
		_farolazo = Farolazo.new(arana, GOLPES[FAROLAZO].dano * _multiplicador(), GOLPES[FAROLAZO].fuerza)
	var v := maxf(u - FAROL_TARDA, 0.0) / (1.0 - FAROL_TARDA)
	farol_lugar = _farolazo.pasar(farol_en(smoothstep(0.0, 1.0, v) * 0.7 + pow(v, 1.5) * 0.3))


## Cuánto tira la cola al costado en este momento (ver COLETAZO).
func coletazo() -> float:
	if golpe == DESATA:  # menea la cola para que la tela se afloje
		var s := _t / (GOLPES[DESATA].prep + GOLPES[DESATA].corte)
		return 0.34 * sin(s * TAU * 1.5) * (1.0 - s) if s < 1.0 else 0.0
	if golpe != FAROLAZO:
		return 0.0
	var g: Dictionary = GOLPES[FAROLAZO]
	if cargando or _t < g.prep:
		return COLETAZO.x * smoothstep(0.0, 0.25, _t)
	var u: float = (_t - g.prep) / g.corte
	if u < COLETAZO_DURA:
		return lerpf(COLETAZO.x, COLETAZO.y, ease(u / COLETAZO_DURA, 0.6))
	if u < 1.0:
		return lerpf(COLETAZO.y, COLETAZO.z, smoothstep(COLETAZO_DURA + 0.15, 1.0, u))
	return COLETAZO.z * (1.0 - smoothstep(0.0, 0.8, (_t - g.prep - g.corte) / g.vuelta))


## Terminó un corte de la ráfaga: arranca el que sigue, desde donde quedó la katana. Puede corregir hacia dónde va.
func _seguir_rafaga() -> void:
	golpe += 1
	_t = 0.0
	_cortando = false
	filo.terminar()
	_partir_de_aca()
	apuntar()


## Cuánto levanta la cola (radianes; negativo, contra el piso). Con el tambor, y apenas con el farol.
func cola() -> float:
	if golpe == CARGADO and cargando and con_tambor:
		return COLA_JUNTA * carga_de_veneno()
	if golpe == FAROLAZO:  # al tirarla la despega un poco
		return COLETAZO_ALZA * absf(coletazo())
	if golpe == DESATA:
		return 0.26 * sin(clampf(_t / (GOLPES[DESATA].prep + GOLPES[DESATA].corte), 0.0, 1.0) * PI)
	if golpe != RETUMBO:
		return 0.0
	var g: Dictionary = GOLPES[RETUMBO]
	if cargando or _t < g.prep:
		return lerpf(COLA_JUNTA, COLA_ARMADA, smoothstep(0.0, 1.0, _t / g.prep))
	var s: float = (_t - g.prep) / g.corte
	if s < 1.0:
		return lerpf(COLA_ARMADA, COLA_PEGA, s * s)
	# un rebote por cada ola que sale: pum, pum, pum
	var pasa: float = _t - g.prep - g.corte
	var golpes := OndaTambor.SEPARA * (OndaTambor.TICKS - 1)
	if pasa < golpes:
		return COLA_PEGA + COLA_REBOTA * absf(sin(PI * pasa / OndaTambor.SEPARA))
	return lerpf(COLA_PEGA, 0.0, smoothstep(0.1, 1.0, (pasa - golpes) / (g.vuelta - golpes)))


## La cola llegó al piso: suena el tambor y sale la onda.
func _retumbar() -> void:
	var g: Dictionary = GOLPES[RETUMBO]
	var extra := _multiplicador()
	arana.patas.hundir(0.30)
	OndaTambor.soltar(arana, g.dano * extra, g.fuerza)
	Sonidos.tocar(arana, "tambor_doble", 2.0)
	Sonidos.tocar(arana, "sapo_cae", -6.0, 1.25)
	get_tree().call_group("camara_accion", "sacudir", 0.34)


## Mientras carga, el zumbido sube. Llena, además chisporrotea.
func _zumbar(delta: float) -> void:
	if not _zumbido.playing:
		_zumbido.play()
	_zumbido.pitch_scale = lerpf(ZUMBIDO_TONO.x, ZUMBIDO_TONO.y, carga())
	_zumbido.volume_db = _zumbido_nivel + lerpf(ZUMBIDO_NIVEL.x, ZUMBIDO_NIVEL.y, sqrt(carga()))
	_chispazo -= delta
	if carga() >= 1.0 and _chispazo <= 0.0:
		_chispazo = randf_range(0.08, 0.3)
		Sonidos.tocar(arana, "chispazo", randf_range(-6.0, 0.0))


func _soltar_carga() -> void:
	cargando = false
	_zumbido.stop()
	_carga = 0.0
	_veneno = 0.0
	filo.carga = 0.0
	filo.veneno = false
	filo.fantasma = false


## Cuánto pega: en el aire según la altura, y el cargado según cuánto se aguantó.
func _multiplicador() -> float:
	if _cayendo:
		return fuerza_caida
	if _es_cargado():
		return lerpf(PARTE_MINIMA, 1.0, filo.carga)
	return 1.0


## Estira la malla de la katana alrededor de la mano (ver ESCALA). Las manos no se mueven.
static func agrandada(cuanto := 1.0) -> Transform3D:
	var escala := maxf(ESCALA * cuanto, 0.001)
	return Transform3D(Basis.from_scale(Vector3.ONE * escala), MANO * (1.0 - escala))


## Cómo se movió la katana respecto de su lugar de descanso.
func pose() -> Transform3D:
	var b := Basis(Vector3.RIGHT, -inclinacion) * Basis(_giro)
	return Transform3D(b, _mano - b * MANO)


func torso() -> float:
	return _torso


## Lo que se estira el corte: las hoces de la ráfaga, siempre; el aguijón sale con la estocada y llega entero a la mitad.
func _lanza() -> float:
	if golpe in RAFAGA and _cortando:
		return HOCES
	if obi_activo() and _cortando and golpe not in [AGUIJON, DESATA]:
		return OBI_ALCANCE
	if golpe != AGUIJON or not _cortando:
		return 0.0
	var g: Dictionary = GOLPES[AGUIJON]
	return LANZA * clampf((_t - g.prep) / g.corte * 2.0, 0.0, 1.0)


func despues_de_mover(katana: Transform3D) -> void:
	var hoja := HOJA.normalized()
	_medio = katana * (MANO + hoja * 1.0)
	filo.cuerpo = arana.global_position + arana.global_basis.y * 0.9 if golpe in ESTOCADAS else Vector3.INF
	filo.mover(katana * (MANO + hoja * (0.40 * ESCALA)), katana * (MANO + hoja * (1.82 * ESCALA + _lanza())))


func _empezar(n: int) -> void:
	_cayendo = en_aire
	golpe = EN_CAIDA if _cayendo else n
	_empezado = _empezado or not en_aire and not colgada
	_t = 0.0
	_pedido = 0.0
	_cortando = false
	_soltar_carga()
	filo.terminar()
	_encender()
	_partir_de_aca()
	apuntar()


## La estela sale cada vez más dorada a medida que avanza el combo.
func _encender() -> void:
	if not _cayendo and not colgada:
		filo.carga = BRILLO_CIERRE * pow(float(_paso) / (PASOS.size() - 1), 1.5)


## La preparación arranca desde donde esté la katana ahora.
func _partir_de_aca() -> void:
	_desde_mano = _mano
	_desde_giro = _giro
	_desde_torso = _torso
	_desde_t = _t


## Sin cortar: va hacia la postura pedida, o hacia su lugar de descanso.
func _descansar(delta: float) -> void:
	_rebote -= delta
	var s := 1.0 - exp(-(RAPIDEZ_VOLVER if _rebote > 0.0 else _rapidez) * delta)
	_mezclar(_mano, _giro, _meta_mano, _meta_giro, s)
	_torso = lerpf(_torso, 0.0, s)
	_meta_mano = MANO
	_meta_giro = Quaternion.IDENTITY
	_rapidez = RAPIDEZ_VOLVER


func _animar() -> void:
	var g: Dictionary = GOLPES[golpe]
	var p: Array = g.poses
	if cargando or _t < g.prep:
		var s := ease(clampf((_t - _desde_t) / (g.prep - _desde_t), 0.0, 1.0), 0.4)
		_mezclar(_desde_mano, _desde_giro, p[0][0], _orientar(p[0]), s)
		_torso = lerpf(_desde_torso, g.torso[0], s)
		if cargando:  # tiembla cada vez más
			_mano += Vector3(sin(_t * 71.0), sin(_t * 93.0), 0.0) * 0.012 * filo.carga
	elif _t < g.prep + g.corte:
		if not _cortando:
			_cortando = true
			var extra := _multiplicador()
			var pega: Dictionary = g if _cayendo or _es_cargado() else PASOS[_paso]
			var nuevo := Golpe.new(pega.dano * extra, pega.fuerza * sqrt(extra), arana)
			nuevo.corta = golpe == AGUIJON or golpe in RAFAGA
			if golpe == AGUIJON:
				nuevo.veneno = VENENO
				filo.veneno = true
			filo.fantasma = golpe in RAFAGA
			nuevo.marca = obi_activo() and not _es_cargado()
			nuevo.cierra = nuevo.marca and seguidos >= MarcasObi.TOPE  # también en el aire o colgada
			_acerto = false
			if golpe not in [RETUMBO, FAROLAZO, DESATA, VENDAVAL]:
				filo.empezar(nuevo)
			if golpe == DESATA:
				pass
			elif _es_cargado():
				get_tree().call_group("camara_accion", "sacudir", (0.12 if golpe in RAFAGA and golpe != RAFAGA[-1] else 0.22) * extra)
				carga_soltada.emit(filo.carga)
			elif _cierra():
				get_tree().call_group("camara_accion", "sacudir", 0.14)
			elif extra > 1.5:
				var cam := get_tree().get_first_node_in_group("camara_accion")
				if cam:
					cam.sacudir(0.12 * extra)
			_sonar_corte(extra)
			cortando.emit()
			_farolazo = null
		if golpe == FAROLAZO:
			_barrer_farol((_t - g.prep) / g.corte)
		var s: float = (_t - g.prep) / g.corte * 2.0
		if golpe == VENDAVAL and s >= 0.8 and not _soplo:
			_soplar()
		var i := mini(int(s), 1)
		_mezclar(p[i][0], _orientar(p[i]), p[i + 1][0], _orientar(p[i + 1]), s - i)
		_torso = lerpf(g.torso[0], g.torso[1], s / 2.0)
	else:
		if golpe == RETUMBO and _cortando:
			_cortando = false
			_retumbar()
		elif golpe == FAROLAZO and _cortando:
			_cortando = false
			_barrer_farol(1.0)
			_farolazo = null
		elif golpe == VENDAVAL and not _soplo:
			_soplar()
		elif golpe == DESATA and _cortando:
			_cortando = false
			_atar_obi()
		filo.terminar()
		var s: float = (_t - g.prep - g.corte) / g.vuelta
		s = smoothstep(0.55 if _es_cargado() else 0.25, 1.0, s)  # el cargado se queda un momento en la pose
		_mezclar(p[2][0], _orientar(p[2]), MANO, Quaternion.IDENTITY, s)
		_torso = lerpf(g.torso[1], 0.0, s)


## En el combo cada corte suena un poco más agudo que el anterior; el cierre, el de caída y el cargado son pesados.
func _sonar_corte(extra: float) -> void:
	if golpe == RETUMBO:
		Sonidos.tocar(arana, "dash", 0.0, 0.7)
		return
	if golpe == DESATA:
		Sonidos.tocar(arana, "tela_tira", 2.0, 0.7)
		Sonidos.tocar(arana, "dash", 0.0, 0.8)
		return
	if obi_activo():  # la tela chasquea atrás de la hoja
		Sonidos.tocar(arana, "tela_tira", -5.0, 1.2 + 0.08 * _paso)
	if golpe == FAROLAZO:
		Sonidos.tocar(arana, "dash", 2.0, 0.6)
	if golpe == AGUIJON:
		Sonidos.tocar(arana, "veneno_escupe")
	if golpe in RAFAGA and golpe != RAFAGA[-1]:  # cada uno más agudo que el anterior; el último suena entero
		Sonidos.tocar(arana, "corte_fuerte", 1.0, 1.15 + 0.12 * RAFAGA.find(golpe))
	elif golpe == VENDAVAL:
		Sonidos.tocar(arana, "corte_fuerte", 2.0, 0.65)
	elif _es_cargado() and filo.carga > 0.4:
		Sonidos.tocar(arana, "corte_cargado", lerpf(-6.0, 0.0, filo.carga), lerpf(1.15, 1.0, filo.carga))
	elif _cierra():
		Sonidos.tocar(arana, "corte_fuerte")
	elif _cayendo or golpe == CARGADO:
		Sonidos.tocar(arana, "corte_fuerte", 2.0 * maxf(extra - 1.0, 0.0), 1.0 / maxf(sqrt(extra), 1.0))
	else:
		Sonidos.tocar(arana, "corte", 0.0, 0.95 + 0.07 * _paso)


func _mezclar(m0: Vector3, g0: Quaternion, m1: Vector3, g1: Quaternion, s: float) -> void:
	_mano = m0.lerp(m1, s)
	_giro = g0.slerp(g1, s)


func _orientar(pose_: Array) -> Quaternion:
	return (_marco(pose_[1], pose_[2]) * _marco(HOJA, FILO).transposed()).get_rotation_quaternion()


func _marco(hoja: Vector3, corte: Vector3) -> Basis:
	var y := hoja.normalized()
	var x := (corte - y * corte.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


## Si hay alguien cerca y adelante, la araña gira hacia él. Con un enemigo fijado, siempre gira hacia ese.
func apuntar() -> void:
	if colgada:
		_apuntar_colgada()
		return
	if golpe == VENDAVAL:
		var hacia := _buscar_en_el_medio(Vendaval.ALCANCE.y)
		if hacia != Vector3.INF:
			arana.mirar_hacia(Vector2(hacia.x, hacia.z))
		return
	if golpe == AGUIJON:
		_apuntar_aguijon()
		return
	if golpe == FAROLAZO:
		_apuntar_farol()
		return
	if con_tambor and (golpe == CARGADO or golpe == RETUMBO) and arana.controlada and not is_instance_valid(arana.fijado):
		_apuntar_tambor()
		return
	var mejor := ALCANCE_AYUDA
	var fijado: Node3D = arana.fijado if is_instance_valid(arana.fijado) else null
	if fijado:
		var f: Vector3 = arana.donde_esta_el_fijado() - arana.global_position
		if Vector2(f.x, f.z).length() > 0.8:
			arana.mirar_hacia(Vector2(f.x, f.z))
	for zona: Node3D in get_tree().get_nodes_in_group("objetivos"):
		if arana.is_ancestor_of(zona) or (fijado and not fijado.is_ancestor_of(zona)):
			continue
		var d := zona.global_position - arana.global_position
		d.y = 0.0
		if d.length() < mejor and (fijado or arana.global_basis.z.angle_to(d) < deg_to_rad(70)):
			mejor = d.length()
			arana.mirar_hacia(Vector2(d.x, d.z))


## Colgada gira sobre la pared o el techo hacia el fijado, o el que tenga más cerca del lado que aprieta, y separa la hoja lo
## que haga falta. Sin nadie corta para donde aprieta; sin apretar nada, en el techo para donde mira la cámara, y en la
## pared para donde ya estaba mirando.
func _apuntar_colgada() -> void:
	var fijado: Node3D = arana.fijado if is_instance_valid(arana.fijado) else null
	var superficie: Transform3D = arana.lugar_colgada()
	var mejor: float = arana.ALCANCE_COLGADA
	if fijado:
		mejor = INF
	var aprieta := Vector3.ZERO
	if arana.direccion.length() > 0.3:
		aprieta = arana.sobre_la_pared(arana.direccion).normalized()
	var hacia := Vector3.ZERO
	for zona: Node3D in get_tree().get_nodes_in_group("objetivos"):
		if arana.is_ancestor_of(zona) or (fijado and not fijado.is_ancestor_of(zona)):
			continue
		if zona is ZonaGolpeable and zona.vida and zona.vida.actual <= 0.0:
			continue
		var d := _medio_de(zona) - superficie.origin
		if not fijado and aprieta != Vector3.ZERO and aprieta.dot(d) < 0.0:
			continue
		if d.length() < mejor:
			mejor = d.length()
			hacia = d
	_inclina_meta = 0.0
	if hacia != Vector3.ZERO:
		var afuera := superficie.basis.y.dot(hacia)
		var lejos := (hacia - superficie.basis.y * afuera).length()
		_inclina_meta = clampf(atan2(afuera - 0.95, maxf(lejos, 0.5)), INCLINA_COLGADA.x, INCLINA_COLGADA.y)
		arana.mirar_colgada(hacia)
		return
	var cam := get_viewport().get_camera_3d()
	if aprieta != Vector3.ZERO:
		arana.mirar_colgada(aprieta)
	elif arana.controlada and cam and superficie.basis.y.y < -0.5:
		arana.mirar_colgada(-cam.global_basis.z)
	else:
		arana.mirar_colgada(superficie.basis.z)


## Cargando con el tambor, la araña mira para donde mira la cámara aunque camine de costado: de ahí salen las olas.
func _apuntar_tambor() -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var frente: Vector2 = arana.frente_camara(cam)
	var hacia := frente
	var menor := ABERTURA_TAMBOR
	for zona: Node3D in get_tree().get_nodes_in_group("objetivos"):
		if arana.is_ancestor_of(zona) or (zona is ZonaGolpeable and zona.vida and zona.vida.actual <= 0.0):
			continue
		var d := _medio_de(zona) - arana.global_position
		var plano := Vector2(d.x, d.z)
		if plano.length() < 0.8 or plano.length() > OndaTambor.ALCANCE:
			continue
		var angulo := absf(frente.angle_to(plano))
		if angulo < menor:
			menor = angulo
			hacia = plano
	arana.mirar_hacia(hacia)


## Gira hacia el que busca e inclina la lanza a su altura.
func _apuntar_aguijon() -> void:
	var hacia := _buscar_en_el_medio(ALCANCE_AYUDA_AGUIJON)
	if hacia == Vector3.INF:
		_inclina_meta = 0.0
		return
	arana.mirar_hacia(Vector2(hacia.x, hacia.z))
	# desde la altura de la mano; muy cerca no se inclina de más
	_inclina_meta = clampf(atan2(hacia.y - 0.95, maxf(Vector2(hacia.x, hacia.z).length(), 2.0)), INCLINA.x, INCLINA.y)


## Gira hacia el que busca y abre la hoz hasta él.
func _apuntar_farol() -> void:
	var hacia := _buscar_en_el_medio(ALCANCE_AYUDA_AGUIJON)
	_farol_abre = FAROL_SUELTO
	_farol_sube = 0.0
	if hacia == Vector3.INF:
		return
	arana.mirar_hacia(Vector2(hacia.x, hacia.z))
	_farol_abre = clampf(Vector2(hacia.x, hacia.z).length(), FAROL_CERCA, FAROL_LEJOS)
	_farol_sube = minf(hacia.y, FAROL_ALTO) if hacia.y > FAROL_SUBE else 0.0


## Dónde está, desde la araña, el que queda más cerca del medio de la pantalla (o de donde mira ella, si no la maneja el
## jugador). Con un enemigo fijado, siempre ese. INF si no hay nadie.
func _buscar_en_el_medio(alcance: float) -> Vector3:
	var fijado: Node3D = arana.fijado if is_instance_valid(arana.fijado) else null
	var frente := arana.global_basis.z
	var cam := get_viewport().get_camera_3d()
	if arana.controlada and cam and not fijado:
		frente = -cam.global_basis.z
	frente.y = 0.0
	var mejor := INF
	var hacia := Vector3.INF
	for zona: Node3D in get_tree().get_nodes_in_group("objetivos"):
		if arana.is_ancestor_of(zona) or (fijado and not fijado.is_ancestor_of(zona)):
			continue
		if zona is ZonaGolpeable and zona.vida and zona.vida.actual <= 0.0:
			continue
		var d := _medio_de(zona) - arana.global_position
		var plano := Vector3(d.x, 0.0, d.z)
		var lejos := plano.length()
		if lejos < 0.3 or (lejos > alcance and not fijado):
			continue
		var angulo := frente.angle_to(plano) if not fijado else 0.0
		if angulo > ABERTURA_AGUIJON:
			continue
		var puntos := lejos + angulo * PESO_CENTRO
		if puntos < mejor:
			mejor = puntos
			hacia = d
	return hacia


## El medio de lo que recibe el golpe: el origen de la zona suele estar en el piso.
func _medio_de(zona: Node3D) -> Vector3:
	for n in zona.get_children():
		if n is CollisionShape3D:
			return n.global_position
	return zona.global_position
