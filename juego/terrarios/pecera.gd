@tool
class_name Pecera
extends Habitacion
## El marco de una pecera rectangular, por afuera de los vidrios: listones abajo y arriba, esquinas de
## metal, la tapa de vidrio con su marco y la barra de la lámpara cruzada arriba.
## Los postes de las esquinas no van acá: son nodos aparte (Poste1..4) para que se escondan solos si tapan.
## No choca con nada; los choques son las paredes y la tapa de la arena.

## Medio ancho y medio fondo de afuera de los vidrios, y el alto del vidrio.
@export var medio := Vector2(49.0, 33.0)
@export var alto := 16.0
## Grueso de los listones.
@export var grueso := 1.3


func _init() -> void:
	colores = {
		"laca_negra": ["231a1c", 2.2],
		"oro": ["ae8a3a", 1.6],
		"lampara": ["2b2a2e", 2.2],
		"luz": ["fff1c4", 0.0, true],
	}


func _armar() -> void:
	var x := medio.x
	var z := medio.y
	var g := grueso
	# listón de abajo (tapa el borde del piso) y de arriba (donde apoya la tapa)
	for y: Vector2 in [Vector2(-0.5, 1.2), Vector2(alto - 0.2, alto + 1.4)]:
		caja(Vector3(-x - g / 2.0, y.x, -z - g / 2.0), Vector3(x + g / 2.0, y.y, -z + g / 2.0), "laca_negra")
		caja(Vector3(-x - g / 2.0, y.x, z - g / 2.0), Vector3(x + g / 2.0, y.y, z + g / 2.0), "laca_negra")
		caja(Vector3(-x - g / 2.0, y.x, -z), Vector3(-x + g / 2.0, y.y, z), "laca_negra")
		caja(Vector3(x - g / 2.0, y.x, -z), Vector3(x + g / 2.0, y.y, z), "laca_negra")
	# herrajes dorados en las ocho esquinas, como en los muebles laqueados
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for y: float in [0.35, alto + 0.6]:
				bloque(Vector3(sx * x, y, sz * z), Vector3(g + 0.5, 2.0, g + 0.5), "oro")
			bloque(Vector3(sx * x, alto / 2.0, sz * z), Vector3(g + 0.3, 0.5, g + 0.3), "oro")
	# la tapa: marco alrededor y una cruz que la divide en cuatro vidrios
	var arriba := alto + 1.4
	caja(Vector3(-x + g / 2.0, arriba, -0.6), Vector3(x - g / 2.0, arriba + 0.6, 0.6), "laca_negra")
	caja(Vector3(-0.6, arriba, -z + g / 2.0), Vector3(0.6, arriba + 0.6, z - g / 2.0), "laca_negra")
	# manija al frente
	for sx: float in [-3.0, 3.0]:
		palo(Vector3(sx, arriba, z - 4.0), Vector3(sx, arriba + 1.6, z - 4.0), 0.5, "oro")
	palo(Vector3(-3.2, arriba + 1.6, z - 4.0), Vector3(3.2, arriba + 1.6, z - 4.0), 0.55, "oro")
	# la barra con la lámpara, de lado a lado, sobre dos patas
	var barra := arriba + 4.0
	for sx: float in [-1.0, 1.0]:
		palo(Vector3(sx * (x - 2.0), arriba, -7.0), Vector3(sx * (x - 2.0), barra, -7.0), 0.9, "laca_negra")
		palo(Vector3(sx * (x - 2.0), arriba, 7.0), Vector3(sx * (x - 2.0), barra, 7.0), 0.9, "laca_negra")
	caja(Vector3(-x + 1.0, barra, -8.0), Vector3(x - 1.0, barra + 2.2, 8.0), "lampara")
	caja(Vector3(-x + 3.0, barra - 0.15, -6.5), Vector3(x - 3.0, barra + 0.05, 6.5), "luz")
	caja(Vector3(-x + 1.0, barra + 2.2, -8.0), Vector3(x - 1.0, barra + 2.6, -7.2), "oro")
	caja(Vector3(-x + 1.0, barra + 2.2, 7.2), Vector3(x - 1.0, barra + 2.6, 8.0), "oro")
