extends RefCounted
## Todos los números de los ataques del escorpión, para ajustar jugando.
## Los cuadros son los de cada animación (30 por segundo). Las distancias van de centro a centro.

const CUADROS := 30.0

## Qué tan grande es, contra el modelo original: los jefes son bastante más grandes que la araña.
## De acá salen sus alcances, choques, pasos y colas. Lo único que hay que cambiar además es la escala
## del Modelo, los choques y el nodo "Pecho" en escorpion.tscn.
const TAMANO := 1.5
## Lo que mide la araña del centro al borde: en una distancia de centro a centro, esa parte no crece.
const ARANA := 1.5

## Los patrones de cada fase: qué golpes hace, siempre en ese orden. Son lo que se aprende de él.
## Desviar un golpe no lo frena: le gasta la postura, pero no se la termina de romper. Eso lo hace solo el golpe LLAVE.
## Lo elige por la distancia y el ángulo del primer golpe. peso: qué tan seguido.
## Cada comienzo tiene más de un final, así hay que mirar hasta el último golpe.
const PATRONES := [
	{
		"uno_dos_aguijon": {"pasos": ["pinzazo", "pinzazo", "aguijonazo"], "peso": 3.0},
		"zurda_derecha_zurda": {"pasos": ["zurdazo", "pinzazo", "zurdazo"], "peso": 3.0},
		"uno_barrida": {"pasos": ["pinzazo", "barrida"], "peso": 2.5},
		"zurda_aguijon": {"pasos": ["zurdazo", "aguijonazo"], "peso": 2.0},
		"tenaza": {"pasos": ["tenaza"], "peso": 2.0},
		"embestida_zurda": {"pasos": ["embestida", "zurdazo"], "peso": 3.0},
		"cola": {"pasos": ["coletazo", "vuelta"], "peso": 6.0},
		"giro": {"pasos": ["vuelta", "aguijonazo"], "peso": 0.0}, "codo_L": {"pasos": ["codazo_L", "aguijonazo"], "peso": 0.0}, "codo_R": {"pasos": ["codazo_R", "aguijonazo"], "peso": 0.0}},
	{  # los mismos comienzos, con un golpe más: el blanco se desvía, del rojo hay que salir
		"uno_dos_aguijon": {"pasos": ["pinzazo", "pinzazo", "aguijonazo"], "peso": 2.0},
		"uno_dos_tenaza": {"pasos": ["pinzazo", "pinzazo", "tenaza"], "peso": 3.0},
		"zurda_derecha_barrida": {"pasos": ["zurdazo", "pinzazo", "barrida"], "peso": 3.0},
		"cuatro_aguijon": {"pasos": ["zurdazo", "pinzazo", "zurdazo", "aguijonazo"], "peso": 3.0},
		"zurda_aguijon": {"pasos": ["zurdazo", "aguijonazo"], "peso": 2.0},  # sin la pinza derecha todavía puede
		"zurdas_barrida": {"pasos": ["zurdazo", "zurdazo", "barrida"], "peso": 2.0},
		"embestida_tenaza": {"pasos": ["embestida", "tenaza"], "peso": 3.0},
		"cola": {"pasos": ["coletazo", "vuelta"], "peso": 6.0},
		"giro": {"pasos": ["vuelta", "tenaza"], "peso": 0.0}, "codo_L": {"pasos": ["codazo_L", "tenaza"], "peso": 0.0}, "codo_R": {"pasos": ["codazo_R", "tenaza"], "peso": 0.0},
		"dolido": {"pasos": ["barrida"], "peso": 0.0}},  # le tocaron la pinza tierna
	{  # ya no tiene aguijón: donde estaba, cierra con los látigos. Son siempre LATIGOS, y al final de cada combo se cansa
		"uno_dos_latigos": {"pasos": ["pinzazo", "pinzazo", "latigos"], "peso": 3.0, "descansa": 1.2},
		"uno_dos_tenaza": {"pasos": ["pinzazo", "pinzazo", "tenaza"], "peso": 2.5, "descansa": 1.2},
		"cuatro_latigos": {"pasos": ["zurdazo", "pinzazo", "zurdazo", "latigos"], "peso": 3.0, "descansa": 1.2},
		"zurda_tenaza": {"pasos": ["zurdazo", "zurdazo", "tenaza"], "peso": 2.5, "descansa": 1.2},
		"latigos_tenaza": {"pasos": ["latigos", "tenaza"], "peso": 2.5, "descansa": 1.2},
		"embestida_latigos": {"pasos": ["embestida", "latigos"], "peso": 3.0, "descansa": 1.2},
		"latigos": {"pasos": ["latigos"], "peso": 1.0},
		"codo_L": {"pasos": ["codazo_L", "latigos"], "peso": 0.0}, "codo_R": {"pasos": ["codazo_R", "latigos"], "peso": 0.0},
		"furia": {"pasos": ["zurdazo", "pinzazo", "zurdazo", "pinzazo", "latigos", "tenaza"], "peso": 0.0}},  # le mataron las crías
]
## El golpe llave de cada fase: contestado como pide, lo deja abierto, y si ya tiene la postura gastada se la rompe. Los demás
## la gastan hasta dejarlo al borde y ahí se quedan. 1: el aguijonazo, con un dash al costado (la cola queda clavada). 2: la
## tenaza, con un dash por entre las pinzas. 3: el tercer látigo, que viene al ras y se salta.
const LLAVE := ["aguijonazo", "tenaza", "latigos"]
## Al borde, el patrón que tiene la llave pesa tantas veces más.
const LLAVE_PESA := 3.0
## En la primera fase, si le desvían tantos golpes seguidos sin contestar nada de otra manera, el combo termina en la tenaza.
const REPITE_F := 6
## Teniendo de dónde elegir, no vuelve a hacer ninguno de los últimos que hizo.
const RECUERDA := 2
## Los golpes chicos de los combos gastan menos postura al desviarlos; los demás, uno.
const POSTURA_CHICO := 0.5
## Cuántos latigazos da cada vez.
const LATIGOS := 3
## El último golpe de un patrón largo viene más lento, si se puede desviar: rompe el ritmo de los otros.
const LENTO := 0.7
## Cuántos grados más se le perdonan a la araña de costado para seguir con el patrón en vez de cortarlo.
const SIGUE_ANGULO := 35.0
## Segundos que descansa al terminar un patrón, por fase. Siempre lo mismo, para poder contarlo. El patrón que tiene
## "descansa" usa ese, si llegó hasta el final.
const DESCANSO := [0.75, 0.55, 0.45]
## Después de perder la postura ya estuvo descubierto: descansa solo esto.
const DESCANSO_DESVIADO := 0.35
## Velocidad de la animación después de pegar. Más = se recupera antes.
const RITMO_VUELTA := 1.7
## Si la araña se le pone atrás no espera a terminar el descanso: a este rato ya le contesta con la cola.
const COLA_ANTES := 0.05
const COLA_ATRAS := 110.0  # grados desde su frente
## El coletazo que entra la tira lejos: con qué velocidad sale, para afuera y para arriba.
const COLA_TIRA := Vector2(12.0, 5.0)
## A la que tiene pegada al costado las pinzas no lo dejan girar para encararla: gira pegando con la cola ("giro").
const COSTADO := 45.0  # grados desde su frente; más de COLA_ATRAS ya es atrás
## Si la araña se le va al costado en medio de un combo, el golpe que sigue es para ese lado: el giro con la cola o el codazo,
## uno y uno, y si con eso la tiene adelante sigue con la llave: quedarse ahí no la esconde. El codazo abre el brazo para afuera esto, en radianes.
const CODO_ABRE := 0.95
## El segundo coletazo, desde la segunda fase, a veces amaga: se frena en este cuadro, siempre el mismo rato, y recién gira.
## Las dos primeras veces sale limpio.
const AMAGA_CUADRO := 12.0
const AMAGA_DURA := 0.5
const AMAGA_CADA := 0.5  # probabilidad
## La pinza tierna. Para que tiente: le duele más, cada corte ahí también le gasta la postura, y si recibe bastante se le
## quiebra y queda abierto. A cambio la cuida (se para de costado, con la sana adelante) y contesta siempre con una barrida.
const TIERNA_DUELE := 1.5
const TIERNA_POSTURA := 0.5
const TIERNA_AGUANTA := 110.0  # con el daño ya aumentado
const TIERNA_PERFIL := 26.0    # grados
const TIERNA_CONTESTA := 0.3   # segundos desde el corte
const TIERNA_CADA := 4.0
## Con crías vivas pega más espaciado y más lento: a los descansos les suma esto, y va a esta velocidad.
const CRIAS_DESCANSO := 1.2
const CRIAS_RITMO := 0.85
## Cuando le matan la última: chilla, tira su combo más largo, y queda agotado. Si la araña le contestó al menos FURIA_AGUANTA
## golpes queda abierto como nunca, y se lo puede rematar; si se escapó, un rato nada más.
const FURIA_AVISO := 1.1
const FURIA_RITMO := 1.12
const FURIA_AGUANTA := 4
const FURIA_ABRE := 4.6
const FURIA_CANSA := 1.8
## Tomar aire: se queda quieto, agachado, sin girar ni atacar. Es el momento de comer una mosca (1,7 s) o de
## pegarle. Son dos en toda la pelea: uno en cada cambio de fase, después del rugido.
const AIRE_DURA := 3.2    # segundos
## Aguanta un combo; con este corte se le termina la pausa. O se cura una o se pega.
const AIRE_CORTES := 6
## Cuánto queda descubierto cuando pierde la postura (combate/postura.gd).
const POSTURA_ROTA := 3.2
## Apunta a donde va a estar la araña dentro de estos segundos, contando hasta esta velocidad (caminando).
## Con un dash o corriendo se le escapa.
const ANTICIPA := 0.18
const ANTICIPA_HASTA := 3.4
## Cada cuánto, como mucho, un corte lo hace encogerse. Sin esto quedaría trabado a golpes.
const ENTRE_REACCIONES := 3.5
## Si le entran tantos cortes en este rato (un combo entero y uno más) (sin contar los que recibe sin postura), en cuanto termina lo que
## estaba haciendo se cubre: cruza las pinzas, de frente los cortes le rebotan, y contesta con la cola.
const HARTO_CORTES := 7
const HARTO_RATO := 4.0
const CUBRE_CADA := 7.0   # como mucho una vez cada tantos segundos
const CUBRE_DURA := 0.9
const CUBRE_CUADRO := 23.0  # en este cuadro de la tenaza las pinzas quedan cruzadas
const CUBRE_REBOTE := 0.18  # si le rebota un corte, contesta a este rato
const CUBRE_FRENTE := 80.0  # grados desde su frente, para cada lado
const CUBRE_LEJOS := ARANA + 5.5 * TAMANO  # si la araña ya se fue más lejos, no hace falta
## La tenaza que entra la agarra: la levanta, la sacude y la tira lejos. El daño es el del golpe, no suma más.
const AGARRE_SUBE := 0.35
const AGARRE_DURA := 0.95
const AGARRE_GIRO := 3.0
const AGARRE_TIRA := Vector2(13.0, 8.0)  # con qué velocidad sale: para adelante y para arriba
const AGARRE_LUGAR := 11.0  # si adelante hay menos que esto hasta el vidrio, gira hacia el centro
## Si la araña se le mete debajo de las pinzas (a menos de esto, de frente) la saca de un empujón, que se desvía. Si entra,
## la tira para atrás y él sigue enseguida con un patrón.
const EMPUJA_PEGADA := 5.2
const EMPUJA_CERCA := ARANA + 3.6 * TAMANO  # hasta acá la alcanza cuando ya salió
const EMPUJA_FRENTE := 75.0  # grados desde su frente, para cada lado
const EMPUJA_AVISO := 0.5
const EMPUJA_DURA := 0.95    # entero, con lo que tarda en reponerse
const EMPUJA_CADA := 5.0     # como mucho una vez cada tantos segundos
const EMPUJA_DANO := 8.0
const EMPUJA_TIRA := Vector2(13.0, 4.5)  # con qué velocidad sale: para atrás y para arriba
const EMPUJA_SIGUE := 0.2    # si entró, a este rato ya ataca
## La embestida: si la araña se va lejos, cruza las pinzas (como en el empujón) y se le tira corriendo derecho. Desde que
## sale ya no dobla: con un dash al costado pasa de largo. Se desvía, y sigue con el combo.
const EMBISTE_DESDE := 12.0
const EMBISTE_HASTA := 26.0
const EMBISTE_AVISO := 0.7
const EMBISTE_RAPIDO := 20.0   # por segundo
const EMBISTE_LLEGA := 5.6     # a esta distancia de ella pega
const EMBISTE_PASA := 3.0      # si no la encuentra, sigue esto de largo
const EMBISTE_FRENA := 0.45    # y tarda esto en frenar
const EMBISTE_CADA := 8.0      # como mucho una vez cada tantos segundos
const EMBISTE_DANO := 16.0
const EMBISTE_ANCHO := 1.8     # corrida más que esto al costado, le pasa por al lado
## Pegada a su cola no lo deja darse vuelta. Si pasa este rato sin poder, se sacude: gira de golpe hacia ella, con el
## mismo empujón para todos lados.
const TRABADO := 0.5
const TRABADO_CERCA := ARANA + 4.0 * TAMANO
const SACUDE_GIRO := 9.0     # radianes por segundo
## Desde qué altura de su cuerpo cortan también las armas, para que no le pasen por encima a la que tiene pegada.
const CUERPO := 0.8
## Antes de girar con la cola toma envión para el otro lado, hasta tenerla a estos grados: si no, la cola arrancaría ya pasada.
const ENVION := 120.0
const ENVION_GIRO := 3.4  # radianes por segundo
## Por dónde pasa la punta de la cola en "vuelta" (cuadro, x, z en sus ejes, sin contar el giro), para no cruzar el vidrio.
const VUELTA_COLA: Array[Vector3] = [Vector3(6, 8.1, 3.4), Vector3(15, 4.6, 6.7), Vector3(18, 10.6, -1.0), Vector3(21, 9.2, -6.8), Vector3(24, -0.8, -11.9),
	Vector3(27, -9.8, -5.5), Vector3(30, -10.5, 0.4), Vector3(33, -8.7, 3.0)]
const VUELTA_CORRE := 0.9  # cuánto se puede correr mientras avisa, para que entre
## Lo que tiene que haber libre alrededor para dar la vuelta con la barrida.
const VUELTA_LUGAR := 6.5
## Cuántas veces seguidas puede repetir el mismo patrón, si tiene otro para elegir.
const SEGUIDOS := 2
## Cuánto antes de pegar brilla el arma, en segundos.
const DESTELLO := 0.22
const COLOR_DESVIABLE := Color("fffbe0")
const COLOR_NO_DESVIABLE := Color("ff3b2f")

## ritmo_aviso: velocidad de la animación hasta el cuadro "fija". Menos = más tiempo para reaccionar.
## fija: desde ese cuadro ya no gira ni avanza. pega: entre qué cuadros lastima.
## distancia y angulo (grados desde su frente): cuándo lo puede elegir.
## acercar: hasta qué distancia de la araña avanza durante el aviso (0 = no avanza).
## aparte: si la tiene más cerca que esto, durante el aviso recula (el arma le pasaría por encima).
## apunta: hacia dónde pone a la araña mientras avisa, en grados desde su frente (180 = la cola). giro: radianes por segundo.
## contorno: cuánto ocupa (adelante, atrás, a los costados), para no atravesar paredes.
## se_da_vuelta: el lugar que ocupa se mira con él ya girado, que es como pega.
## puntos: en vez del contorno, por dónde pasan las puntas (x, z).
## encara: gira de una hasta quedar de frente a la araña, y la cola la barre en el camino. Para la izquierda va en espejo.
## anima: qué animación usa, si no es la de su nombre. chico: al desviarlo gasta POSTURA_CHICO.
## armas: hueso, principio y final de lo que lastima, en ejes del hueso.
const LISTA := {
	"pinzazo": {
		"dano": 14.0, "fuerza": 1.0, "desviable": true, "chico": true,
		"ritmo_aviso": 1.75, "fija": 16, "pega": Vector2(21, 27),
		"distancia": Vector2(0, ARANA + 5.3 * TAMANO), "angulo": Vector2(0, 65),
		"acercar": ARANA + 2.9 * TAMANO, "avance": 5.2 * TAMANO, "contorno": Vector3(4.6, 4.0, 2.45) * TAMANO,
		"apunta": -11.0, "giro": 3.4,
		"armas": [["pinza_R", Vector3(-0.45, 0.1, 0), Vector3(-0.4, 1.85, 0)], ["pinza_R", Vector3(0.45, 0.1, 0), Vector3(0.4, 1.85, 0)], ["pinza_R", Vector3(0, 0, 0), Vector3(0, 1.9, 0)]]},
	"zurdazo": {  # el pinzazo en espejo (modelo_escorpion.gd), con la pinza chica: llega menos y sale un poco antes
		"dano": 12.0, "fuerza": 0.9, "desviable": true, "chico": true,
		"ritmo_aviso": 1.9, "fija": 16, "pega": Vector2(21, 27),
		"distancia": Vector2(0, ARANA + 5.0 * TAMANO), "angulo": Vector2(0, 65),
		"acercar": ARANA + 2.6 * TAMANO, "avance": 5.4 * TAMANO, "contorno": Vector3(4.6, 4.0, 2.45) * TAMANO,
		"apunta": 11.0, "giro": 3.4,
		"armas": [["pinza_L", Vector3(-0.4, 0.1, 0), Vector3(-0.35, 1.5, 0)], ["pinza_L", Vector3(0.4, 0.1, 0), Vector3(0.35, 1.5, 0)], ["pinza_L", Vector3(0, 0, 0), Vector3(0, 1.6, 0)]]},
	"codazo_L": {  # la pinza de ese lado, para afuera
		"anima": "zurdazo",
		"dano": 12.0, "fuerza": 1.0, "desviable": true, "chico": true,
		"ritmo_aviso": 1.35, "fija": 17, "pega": Vector2(21, 27),
		"distancia": Vector2(0, ARANA + 4.6 * TAMANO), "angulo": Vector2(COSTADO - 10.0, 112),
		"acercar": 0.0, "avance": 0.0, "contorno": Vector3(3.4, 4.0, 4.4) * TAMANO,
		"apunta": 62.0, "giro": 3.4, "codo": 1.0, "puntos": [Vector2(5.6, 4.7), Vector2(5.0, 3.5), Vector2(2.4, -3.3), Vector2(-5.0, 4.6), Vector2(-1.4, 7.7), Vector2(-0.9, -6.6), Vector2(0.9, -6.6)],
		"armas": [["pinza_L", Vector3(-0.4, 0.1, 0), Vector3(-0.35, 1.5, 0)], ["pinza_L", Vector3(0.4, 0.1, 0), Vector3(0.35, 1.5, 0)], ["pinza_L", Vector3(0, 0, 0), Vector3(0, 1.6, 0)]]},
	"codazo_R": {
		"anima": "pinzazo",
		"dano": 14.0, "fuerza": 1.0, "desviable": true, "chico": true,
		"ritmo_aviso": 1.25, "fija": 17, "pega": Vector2(21, 27),
		"distancia": Vector2(0, ARANA + 4.8 * TAMANO), "angulo": Vector2(COSTADO - 10.0, 112),
		"acercar": 0.0, "avance": 0.0, "contorno": Vector3(3.4, 4.0, 4.6) * TAMANO,
		"apunta": -62.0, "giro": 3.4, "codo": -1.0, "puntos": [Vector2(-6.4, 5.3), Vector2(-5.7, 3.3), Vector2(-2.7, -4.1), Vector2(4.7, 4.5), Vector2(1.7, 6.8), Vector2(-0.9, -6.6), Vector2(0.9, -6.6)],
		"armas": [["pinza_R", Vector3(-0.45, 0.1, 0), Vector3(-0.4, 1.85, 0)], ["pinza_R", Vector3(0.45, 0.1, 0), Vector3(0.4, 1.85, 0)], ["pinza_R", Vector3(0, 0, 0), Vector3(0, 1.9, 0)]]},
	"aguijonazo": {
		"dano": 26.0, "fuerza": 1.6, "desviable": true, "veneno": 18.0,  # el veneno entra de a poco (vida.gd)
		"ritmo_aviso": 1.7, "fija": 21, "pega": Vector2(28, 33),
		"distancia": Vector2(0, ARANA + 6.7 * TAMANO), "angulo": Vector2(0, 55),
		"acercar": 6.0, "aparte": 5.8, "avance": 6.5 * TAMANO, "contorno": Vector3(6.8, 3.8, 4.1) * TAMANO,  # al cargar, la cola le pasa por el costado
		"apunta": 0.0, "giro": 3.2,
		"armas": [["aguijon", Vector3(0, 0, 0), Vector3(0, 1.35, 0.32)], ["aguijon", Vector3(-0.5, 0, 0), Vector3(-0.4, 1.2, 0.28)], ["aguijon", Vector3(0.5, 0, 0), Vector3(0.4, 1.2, 0.28)]]},
	"tenaza": {
		"dano": 22.0, "fuerza": 1.3, "desviable": false,
		"ritmo_aviso": 0.85, "fija": 16, "pega": Vector2(19, 25),
		"distancia": Vector2(0, ARANA + 4.9 * TAMANO), "angulo": Vector2(0, 55),
		"acercar": 6.7, "aparte": 6.1, "avance": 1.7, "contorno": Vector3(4.6, 3.7, 3.0) * TAMANO,
		"apunta": 0.0, "giro": 2.8,
		"armas": [["pinza_L", Vector3(0, 0, 0), Vector3(0, 1.45, 0)], ["pinza_R", Vector3(0, 0, 0), Vector3(0, 1.75, 0)]]},
	"coletazo": {
		"dano": 16.0, "fuerza": 1.4, "desviable": true,
		"ritmo_aviso": 1.45, "fija": 18, "pega": Vector2(19, 30),
		"distancia": Vector2(0, ARANA + 5.5 * TAMANO), "angulo": Vector2(45, 180),
		"acercar": 0.0, "avance": 0.0, "contorno": Vector3(9.5, 10.9, 10.2) * TAMANO,  # la cola larga barre en redondo
		"apunta": 180.0, "giro": 3.4,
		"armas": [["cola2", Vector3.ZERO, Vector3(0, 0.8, 0)], ["cola3", Vector3.ZERO, Vector3(0, 0.85, 0)], ["cola4", Vector3.ZERO, Vector3(0, 0.9, 0)],
			["cola5", Vector3.ZERO, Vector3(0, 0.95, 0)], ["aguijon", Vector3.ZERO, Vector3(0, 1.4, 0.33)]]},
	"barrida": {  # el coletazo como final de un combo: se da vuelta de golpe y barre con la cola
		"anima": "coletazo",
		"dano": 18.0, "fuerza": 1.5, "desviable": true,
		"ritmo_aviso": 1.3, "fija": 18, "pega": Vector2(19, 30),
		"distancia": Vector2(0, ARANA + 5.5 * TAMANO), "angulo": Vector2(0, 180),
		"acercar": 0.0, "avance": 0.0, "contorno": Vector3(3.8, 8.1, 7.4) * TAMANO, "se_da_vuelta": true,  # con la cola encogida (cola_corta)
		"apunta": 180.0, "giro": 9.0,
		"armas": [["cola2", Vector3.ZERO, Vector3(0, 0.8, 0)], ["cola3", Vector3.ZERO, Vector3(0, 0.85, 0)], ["cola4", Vector3.ZERO, Vector3(0, 0.9, 0)],
			["cola5", Vector3.ZERO, Vector3(0, 0.95, 0)], ["aguijon", Vector3.ZERO, Vector3(0, 1.4, 0.33)]]},
	"vuelta": {  # el segundo coletazo: con el envión se da vuelta y la encara, le pegue o no
		"anima": "coletazo",
		"dano": 18.0, "fuerza": 1.5, "desviable": true,
		"ritmo_aviso": 1.3, "fija": 18, "pega": Vector2(19, 30),
		"distancia": Vector2(0, ARANA + 5.5 * TAMANO), "angulo": Vector2(COSTADO, 180),
		"acercar": 0.0, "avance": 0.0, "contorno": Vector3(3.8, 8.1, 7.4) * TAMANO, "encara": true,
		"apunta": 0.0, "giro": 0.0,
		"armas": [["cola2", Vector3.ZERO, Vector3(0, 0.8, 0)], ["cola3", Vector3.ZERO, Vector3(0, 0.85, 0)], ["cola4", Vector3.ZERO, Vector3(0, 0.9, 0)],
			["cola5", Vector3.ZERO, Vector3(0, 0.95, 0)], ["aguijon", Vector3.ZERO, Vector3(0, 1.4, 0.33)]]},
}


## Con qué animación se ve ese golpe.
static func anima(nombre: String) -> String:
	return LISTA.get(nombre, {}).get("anima", nombre)
