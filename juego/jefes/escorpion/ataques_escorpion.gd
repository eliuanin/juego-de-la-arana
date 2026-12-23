extends RefCounted
## Todos los números de los ataques del escorpión, para ajustar jugando.
## Los cuadros son los de cada animación (30 por segundo). Las distancias van de centro a centro.

const CUADROS := 30.0

## Segundos entre un ataque y el siguiente, al azar entre estos dos.
const PAUSA := Vector2(0.2, 0.55)
## Al terminar un ataque, probabilidad de enganchar otro casi enseguida, y esa pausa corta.
const ENCADENA := 0.35
const PAUSA_CADENA := 0.06
## Velocidad de la animación después de pegar. Más = se recupera antes.
const RITMO_VUELTA := 1.7
## Cuánto más queda descubierto si se lo desvían.
const DESCUBIERTO := 0.45
## Apunta a donde va a estar la araña dentro de estos segundos, contando hasta esta velocidad (caminando).
## Con un dash o corriendo se le escapa.
const ANTICIPA := 0.18
const ANTICIPA_HASTA := 3.4
## Cada cuánto, como mucho, un corte lo hace encogerse. Sin esto quedaría trabado a golpes.
const ENTRE_REACCIONES := 3.5
## Cuántas veces seguidas puede repetir el mismo.
const SEGUIDOS := 2
## Cuánto antes de pegar brilla el arma, en segundos.
const DESTELLO := 0.22
const COLOR_DESVIABLE := Color("fffbe0")
const COLOR_NO_DESVIABLE := Color("ff3b2f")

## ritmo_aviso: velocidad de la animación hasta el cuadro "fija". Menos = más tiempo para reaccionar.
## fija: desde ese cuadro ya no gira ni avanza. pega: entre qué cuadros lastima.
## distancia y angulo (grados desde su frente): cuándo lo puede elegir. peso: qué tan seguido.
## acercar: hasta qué distancia de la araña avanza durante el aviso (0 = no avanza).
## apunta: hacia dónde pone a la araña mientras avisa, en grados desde su frente (180 = la cola). giro: radianes por segundo.
## contorno: cuánto ocupa (adelante, atrás, a los costados), para no atravesar paredes.
## armas: hueso, principio y final de lo que lastima, en ejes del hueso.
const LISTA := {
	"pinzazo": {
		"dano": 14.0, "fuerza": 1.0, "desviable": true,
		"ritmo_aviso": 1.85, "fija": 18, "pega": Vector2(21, 27),
		"distancia": Vector2(0, 6.8), "angulo": Vector2(0, 65), "peso": 5.0,
		"acercar": 4.4, "avance": 5.2, "contorno": Vector3(4.6, 4.0, 2.45),
		"apunta": -11.0, "giro": 3.4,
		"armas": [["pinza_R", Vector3(-0.6, 0.1, 0), Vector3(-0.5, 1.85, 0)], ["pinza_R", Vector3(0.6, 0.1, 0), Vector3(0.5, 1.85, 0)], ["pinza_R", Vector3(0, 0, 0), Vector3(0, 1.9, 0)]]},
	"aguijonazo": {
		"dano": 26.0, "fuerza": 1.6, "desviable": true,
		"ritmo_aviso": 1.8, "fija": 24, "pega": Vector2(28, 33),
		"distancia": Vector2(0, 8.2), "angulo": Vector2(0, 55), "peso": 3.0,
		"acercar": 3.7, "avance": 6.5, "contorno": Vector3(6.8, 3.6, 2.5),
		"apunta": 0.0, "giro": 3.2,
		"armas": [["aguijon", Vector3(0, 0, 0), Vector3(0, 1.35, 0.32)], ["aguijon", Vector3(-0.5, 0, 0), Vector3(-0.4, 1.2, 0.28)], ["aguijon", Vector3(0.5, 0, 0), Vector3(0.4, 1.2, 0.28)]]},
	"tenaza": {
		"dano": 22.0, "fuerza": 1.3, "desviable": false,
		"ritmo_aviso": 0.95, "fija": 17, "pega": Vector2(19, 25),
		"distancia": Vector2(0, 6.4), "angulo": Vector2(0, 55), "peso": 2.5,
		"acercar": 4.7, "avance": 1.9, "contorno": Vector3(4.6, 3.7, 3.0),
		"apunta": 0.0, "giro": 2.8,
		"armas": [["pinza_L", Vector3(0, 0, 0), Vector3(0, 1.45, 0)], ["pinza_R", Vector3(0, 0, 0), Vector3(0, 1.75, 0)]]},
	"coletazo": {
		"dano": 16.0, "fuerza": 1.4, "desviable": true,
		"ritmo_aviso": 1.45, "fija": 18, "pega": Vector2(19, 30),
		"distancia": Vector2(0, 7.0), "angulo": Vector2(45, 180), "peso": 6.0,
		"acercar": 0.0, "avance": 0.0, "contorno": Vector3(9.5, 10.9, 10.2),  # la cola larga barre en redondo
		"apunta": 180.0, "giro": 3.4,
		"armas": [["cola2", Vector3.ZERO, Vector3(0, 0.8, 0)], ["cola3", Vector3.ZERO, Vector3(0, 0.85, 0)], ["cola4", Vector3.ZERO, Vector3(0, 0.9, 0)],
			["cola5", Vector3.ZERO, Vector3(0, 0.95, 0)], ["aguijon", Vector3.ZERO, Vector3(0, 1.4, 0.33)]]},
}
