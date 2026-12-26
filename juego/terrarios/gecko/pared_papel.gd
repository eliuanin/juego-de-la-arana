@tool
class_name ParedPapel
extends Habitacion
## Una pared del puesto de guardia: puertas corredizas de papel con su reja, y arriba una franja más chica.
## Corre a lo largo de X y mira hacia +Z; en z = 0 está el choque, y nada sale para el lado de la pelea.
## El papel recibe luz: donde está el farol se enciende.

@export var largo := 48.0
@export var alto := 15.0
@export var semilla := 1

const ZOCALO := 2.2
const DINTEL := 10.2
## Más o menos el ancho de cada puerta.
const PUERTA := 4.8


func _init() -> void:
	colores = {
		"madera": ["4b2f27", 1.8],
		"reja": ["5d3b2e", 0.0],
		"tabla": ["6a4333", 1.4],
		"papel": ["d8cfb6", 0.0, false, true],
		"papel_viejo": ["c2b593", 0.0, false, true],
	}


func _armar() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var medio := largo / 2.0
	caja(Vector3(-medio, 0, -0.9), Vector3(medio, 0.4, 0.0), "madera")
	caja(Vector3(-medio, DINTEL, -0.9), Vector3(medio, DINTEL + 0.6, 0.0), "madera")
	caja(Vector3(-medio, alto - 0.6, -0.9), Vector3(medio, alto, 0.0), "madera")
	for lado: float in [-1.0, 1.0]:
		caja(Vector3(lado * medio, 0, -0.95), Vector3(lado * (medio + 0.95), alto, 0.0), "madera")
	var cuantas := roundi(largo / PUERTA)
	var ancho := largo / cuantas
	for i in cuantas:
		var a := -medio + ancho * i
		var fondo := -0.5 if i % 2 else -0.7  # corren por dos rieles
		_puerta(a, a + ancho, fondo, "papel_viejo" if azar.randf() < 0.3 else "papel")
		if i % 2 == 0:
			caja(Vector3(a - 0.22, DINTEL + 0.6, -0.8), Vector3(a + 0.22, alto - 0.6, -0.1), "madera")
	# arriba, una sola tira de papel con reja abierta
	plano(Vector3(0, (DINTEL + alto) / 2.0, -0.6), Vector2(largo, alto - DINTEL - 1.2), Vector3.BACK, "papel_viejo")
	for k in range(1, 3):
		var y := lerpf(DINTEL + 0.6, alto - 0.6, k / 3.0)
		palo(Vector3(-medio, y, -0.52), Vector3(medio, y, -0.52), 0.13, "reja")
	for k in range(1, int(largo / 1.6)):
		var x := -medio + k * 1.6
		palo(Vector3(x, DINTEL + 0.6, -0.52), Vector3(x, alto - 0.6, -0.52), 0.1, "reja")


func _puerta(a: float, b: float, z: float, papel: String) -> void:
	plano(Vector3((a + b) / 2.0, (ZOCALO + DINTEL) / 2.0, z), Vector2(b - a, DINTEL - ZOCALO), Vector3.BACK, papel)
	caja(Vector3(a, 0.4, z - 0.1), Vector3(b, ZOCALO, z + 0.06), "tabla")
	for x: float in [a + 0.14, b - 0.14]:
		palo(Vector3(x, 0.4, z + 0.08), Vector3(x, DINTEL, z + 0.08), 0.28, "madera")
	for y: float in [ZOCALO, DINTEL - 0.12]:
		palo(Vector3(a, y, z + 0.08), Vector3(b, y, z + 0.08), 0.24, "madera")
	for k in range(1, 4):
		var x := lerpf(a, b, k / 4.0)
		palo(Vector3(x, ZOCALO, z + 0.05), Vector3(x, DINTEL, z + 0.05), 0.11, "reja")
	for k in range(1, 7):
		var y := lerpf(ZOCALO, DINTEL, k / 7.0)
		palo(Vector3(a, y, z + 0.05), Vector3(b, y, z + 0.05), 0.11, "reja")
