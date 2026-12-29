class_name Golpe
extends RefCounted
## Los datos de un golpe. Lo mismo para la araña, el muñeco y los jefes.

## Cómo terminó: de lleno, frenado a medias, desviado, o sin efecto (recién la habían golpeado).
enum Resultado { RECIBIDO, GUARDIA, DESVIADO, IGNORADO }

var dano := 0.0
var fuerza := 1.0          ## cuánto sacude (1 = normal)
var direccion := Vector3.ZERO
var punto := Vector3.ZERO
var autor: Node
## En qué parte del cuerpo entró, si lo dio un filo (combate/filo.gd). Lo que se tira no la sabe.
var zona: ZonaGolpeable
var desviable := true      ## falso = ni desvío ni guardia sirven (la tenaza del escorpión)
## El arranque del dash no salva de este: se desvía o se come (la ola celeste del sapo).
var pasa_el_dash := false
var de_lejos := false     ## algo que tiró (el veneno): desviarlo no le gasta la postura
## Entra aunque la araña esté en el respiro de otro golpe: los que rematan un combo rápido. Igual se desvía y se esquiva.
var remata := false
## Pegó en algo duro (el costado de piedra del sapo): entra poco, y se ve y se oye distinto.
var duro := false
## Pegó en un punto débil: el número brilla y el estallido es más grande.
var debil := false
## Cuánto le tocó de la variación de daño (combate/vida.gd). En 0, todavía no se sorteó.
var azar := 0.0
## El remate en el lomo (arana/remate.gd): no hay defensa que valga, y nunca mata.
var clava := false
## Daño que sigue entrando de a poco después del golpe, en total (el aguijón cargado del escorpión).
var veneno := 0.0
## Un cargado especial de la araña (aguijón, coletazo, ráfaga, farolazo): si le entra a un jefe en medio de un ataque, se lo
## corta, y queda sin hacer nada este rato. No alcanza para el remate en el lomo. Cada jefe lo hace en su _cortar_ataque().
var corta := false
const CORTA_DURA := 1.1
## El Vendaval (combate/vendaval.gd): cuánta postura le gasta a un jefe, en desvíos. Lo deja al borde, nunca se la rompe.
var postura := 0.0
## Y cuánto lo corre para atrás: 1 es un paso.
var empuja := 0.0
## Un golpe del combo con el obi de Kiyohime en la katana (combate/marcas_obi.gd): deja una marca y pega más por las que ya hay.
var marca := false
## Además es el que cierra el combo: en vez de dejar una, las descarga todas.
var cierra := false
## La descarga: la tela aprieta. Su número sale grande.
var aprieta := false
## Lo que pegaba antes de sumarle las marcas; negativo, todavía no se le sumaron. Un mismo corte puede entrarle a varios.
var sin_marcas := -1.0
var resultado := Resultado.RECIBIDO
## Qué sonido hace si entra, y si lo desvían (ver sonido/sonidos.gd). El primero lo pone la vida que lo recibe.
var suena := "golpe_carne"
var suena_desviado := "desvio"


func _init(dano_ := 0.0, fuerza_ := 1.0, autor_: Node = null) -> void:
	dano = dano_
	fuerza = fuerza_
	autor = autor_
