@tool
class_name CuartoCasa
extends Habitacion
## El cuarto donde está el terrario de la casa: arriba de una cómoda, al lado de la cama.
## Piso de tablas, una ventana con cortinas, la cama con su acolchado, una lámpara de pie, una biblioteca,
## una alfombra, un póster y una planta. Unidades del terrario: 1 unidad es más o menos un centímetro y medio
## (el terrario mide 53 de ancho). Las paredes y el techo se ven solo desde adentro: la cámara las atraviesa.

const PISO := -39.0
const TECHO := 128.0
## Las paredes: x de izquierda a derecha, z del fondo (atrás de la cómoda) al frente.
const IZQUIERDA := -118.0
const DERECHA := 168.0
const FONDO := -24.0
const FRENTE := 170.0
## La tabla de la cómoda, donde apoya el terrario.
const COMODA := -2.02


func _init() -> void:
	colores = {
		"pared": ["8e9aa8", 0.0, false, true],
		"techo":["b4aea2", 0.0, false, true],
		"tablas": ["7a5236", 0.0],
		"tablas_claras": ["88603e", 0.0],
		"zocalo": ["c9c2b2", 1.2],
		"madera": ["6b4429", 1.8],
		"madera_clara": ["a07a4c", 1.6],
		"metal": ["33353b", 1.6],
		"colchon": ["d2cdc1", 1.8],
		"acolchado": ["304b74", 2.0],
		"acolchado_borde": ["2e4670", 1.6],
		"almohada": ["dcd6ca", 1.8],
		"manta": ["a8452f", 1.8],
		"alfombra": ["5e5170", 1.2],
		"alfombra_borde": ["4f4462", 0.0],
		"cortina": ["7f9a6a", 1.8],
		"cielo": ["9ec7e6", 0.0, true],
		"luz": ["ffe7b0", 0.0, true],
		"poster": ["1f2433", 1.4],
		"naranja": ["e8873a", 0.0, true],
		"maceta": ["96513a", 1.8],
		"hoja": ["4f7a3a", 1.4],
		"libro_rojo": ["9c3b35", 1.2],
		"libro_azul": ["35558c", 1.2],
		"libro_verde": ["4f7a46", 1.2],
		"libro_crema": ["d8c9a2", 1.2],
		"pantufla": ["8c7f9a", 1.4],
	}


func _armar() -> void:
	_sala()
	_comoda()
	_cama(Vector3(40.0, PISO, FONDO))
	_ventana()
	_lampara(Vector3(-50.0, PISO, 2.0))
	_biblioteca(Vector3(IZQUIERDA, PISO, 95.0))
	_alfombra()
	_poster(Vector3(86.0, 62.0, FONDO + 0.6))
	_planta(Vector3(DERECHA - 18.0, PISO, FRENTE - 20.0))
	for k: float in [0.0, 1.0]:
		_pantufla(Vector3(54.0 + k * 9.0, PISO, 122.0), 0.15 - k * 0.3)


# ---- la sala

func _sala() -> void:
	var ancho := DERECHA - IZQUIERDA
	var fondo := FRENTE - FONDO
	var alto := TECHO - PISO
	var centro := Vector3((IZQUIERDA + DERECHA) / 2.0, (PISO + TECHO) / 2.0, (FONDO + FRENTE) / 2.0)
	plano(Vector3(centro.x, centro.y, FONDO), Vector2(ancho, alto), Vector3.BACK, "pared")
	plano(Vector3(centro.x, centro.y, FRENTE), Vector2(ancho, alto), Vector3.FORWARD, "pared")
	plano(Vector3(IZQUIERDA, centro.y, centro.z), Vector2(fondo, alto), Vector3.RIGHT, "pared")
	plano(Vector3(DERECHA, centro.y, centro.z), Vector2(fondo, alto), Vector3.LEFT, "pared")
	plano(Vector3(centro.x, TECHO, centro.z), Vector2(ancho, fondo), Vector3.DOWN, "techo")
	# tablas del piso, a lo largo
	var tabla := 18.0
	var k := 0
	var x := IZQUIERDA
	while x < DERECHA:
		caja(Vector3(x + 0.3, PISO - 3.0, FONDO), Vector3(minf(x + tabla, DERECHA) - 0.3, PISO, FRENTE), "tablas" if k % 2 == 0 else "tablas_claras")
		x += tabla
		k += 1
	caja(Vector3(IZQUIERDA, PISO - 6.0, FONDO), Vector3(DERECHA, PISO - 3.0, FRENTE), "madera")
	# zócalos
	caja(Vector3(IZQUIERDA, PISO, FONDO), Vector3(DERECHA, PISO + 6.0, FONDO + 1.0), "zocalo")
	caja(Vector3(IZQUIERDA, PISO, FRENTE - 1.0), Vector3(DERECHA, PISO + 6.0, FRENTE), "zocalo")
	caja(Vector3(IZQUIERDA, PISO, FONDO), Vector3(IZQUIERDA + 1.0, PISO + 6.0, FRENTE), "zocalo")
	caja(Vector3(DERECHA - 1.0, PISO, FONDO), Vector3(DERECHA, PISO + 6.0, FRENTE), "zocalo")


# ---- los muebles

## La cómoda: tabla, seis cajones con dos manijas cada uno y cuatro patas cortas.
func _comoda() -> void:
	var a := Vector2(33.0, 21.5)
	var abajo := PISO + 5.0
	caja(Vector3(-a.x, COMODA - 2.0, -a.y), Vector3(a.x, COMODA, a.y), "madera_clara")
	caja(Vector3(-a.x + 1.0, abajo, -a.y + 1.0), Vector3(a.x - 1.0, COMODA - 2.0, a.y - 1.0), "madera")
	var alto := (COMODA - 2.0 - abajo) / 3.0
	for k in 3:
		var y := abajo + alto * k
		for lado: float in [-1.0, 1.0]:
			var x := lado * (a.x - 1.0) / 2.0
			var medio := (a.x - 1.0) / 2.0 - 1.0
			caja(Vector3(x - medio, y + 1.0, a.y - 1.0), Vector3(x + medio, y + alto - 1.0, a.y - 0.4), "madera_clara")
			for m: float in [-1.0, 1.0]:
				esfera(Vector3(x + m * medio * 0.5, y + alto / 2.0, a.y), Vector3(2.4, 2.4, 2.0), "metal", Basis.IDENTITY, 8)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			caja(Vector3(sx * (a.x - 3.0) - 1.8, PISO, sz * (a.y - 3.0) - 1.8), Vector3(sx * (a.x - 3.0) + 1.8, abajo, sz * (a.y - 3.0) + 1.8), "madera")


## La cama de dos plazas, con la cabecera contra la pared del fondo.
func _cama(esquina: Vector3) -> void:
	var ancho := 93.0
	var largo := 127.0
	var x0 := esquina.x
	var x1 := esquina.x + ancho
	var z0 := esquina.z + 2.0
	var z1 := z0 + largo
	var base := PISO + 14.0
	var colchon := base + 15.0
	# patas y bastidor
	for x: float in [x0 + 3.0, x1 - 3.0]:
		for z: float in [z0 + 3.0, z1 - 3.0]:
			caja(Vector3(x - 2.0, PISO, z - 2.0), Vector3(x + 2.0, base, z + 2.0), "madera")
	caja(Vector3(x0, base, z0), Vector3(x1, base + 6.0, z1), "madera")
	# cabecera, con un listón arriba
	caja(Vector3(x0 - 2.0, PISO, esquina.z), Vector3(x1 + 2.0, colchon + 40.0, z0), "madera")
	caja(Vector3(x0 - 3.0, colchon + 40.0, esquina.z), Vector3(x1 + 3.0, colchon + 43.0, z0 + 1.5), "madera_clara")
	# colchón, acolchado que cae por los costados y almohadas
	caja(Vector3(x0 + 1.0, base + 6.0, z0 + 1.0), Vector3(x1 - 1.0, colchon, z1 - 1.0), "colchon")
	caja(Vector3(x0 - 1.0, colchon - 12.0, z0 + 36.0), Vector3(x1 + 1.0, colchon + 2.0, z1 + 1.0), "acolchado")
	caja(Vector3(x0 - 1.2, colchon + 1.6, z0 + 34.0), Vector3(x1 + 1.2, colchon + 4.0, z0 + 42.0), "acolchado_borde")
	esfera(Vector3((x0 + x1) / 2.0, colchon + 2.5, z0 + 78.0), Vector3(ancho - 6.0, 6.0, 70.0), "acolchado")
	for k in 2:
		var cx := x0 + ancho * (0.27 + 0.46 * k)
		esfera(Vector3(cx, colchon + 5.0, z0 + 16.0), Vector3(40.0, 11.0, 24.0), "almohada", Basis(Vector3.RIGHT, -0.35))
	# la manta doblada a los pies
	caja(Vector3(x0 + 4.0, colchon + 2.0, z1 - 24.0), Vector3(x1 - 4.0, colchon + 6.0, z1 - 8.0), "manta")


func _ventana() -> void:
	# en la pared izquierda, con marco, cruz, alféizar y dos cortinas
	var z := 60.0
	var y := 55.0
	var medio := Vector2(34.0, 36.0)
	var x := IZQUIERDA + 0.5
	plano(Vector3(x, y, z), Vector2(medio.x * 2.0, medio.y * 2.0), Vector3.RIGHT, "cielo")
	esfera(Vector3(x + 0.3, y + 14.0, z - 12.0), Vector3(0.2, 14.0, 14.0), "luz")  # el sol, de día
	for t: Vector2 in [Vector2(-medio.x, 0), Vector2(medio.x, 0), Vector2(0, 0)]:
		caja(Vector3(x, y - medio.y, z + t.x - 1.5), Vector3(x + 3.0, y + medio.y, z + t.x + 1.5), "zocalo")
	for t: float in [-medio.y, medio.y, 0.0]:
		caja(Vector3(x, y + t - 1.5, z - medio.x), Vector3(x + 3.0, y + t + 1.5, z + medio.x), "zocalo")
	caja(Vector3(x, y - medio.y - 3.0, z - medio.x - 6.0), Vector3(x + 7.0, y - medio.y, z + medio.x + 6.0), "zocalo")
	caja(Vector3(x + 4.0, y + medio.y + 10.0, z - medio.x - 22.0), Vector3(x + 6.0, y + medio.y + 12.0, z + medio.x + 22.0), "metal")
	for lado: float in [-1.0, 1.0]:
		for k in 4:  # pliegues
			var zz := z + lado * (medio.x + 6.0 + k * 4.0)
			cilindro(Vector3(x + 6.0, y - 4.0, zz), 2.6, medio.y * 2.0 + 30.0, "cortina", 8)


func _lampara(piso: Vector3) -> void:
	cilindro(piso + Vector3(0, 1.0, 0), 9.0, 2.0, "metal", 16)
	cilindro(piso + Vector3(0, 52.0, 0), 0.9, 100.0, "metal", 8)
	cilindro(piso + Vector3(0, 108.0, 0), 8.0, 16.0, "luz", 16, Basis.IDENTITY, 5.0)
	aro(piso + Vector3(0, 100.0, 0), 8.0, 0.4, "metal", Basis.IDENTITY, 16)


func _biblioteca(pared: Vector3) -> void:
	var x0 := pared.x
	var x1 := pared.x + 22.0
	var z0 := pared.z - 30.0
	var z1 := pared.z + 30.0
	caja(Vector3(x0, PISO, z0), Vector3(x1, PISO + 120.0, z0 + 2.0), "madera_clara")
	caja(Vector3(x0, PISO, z1 - 2.0), Vector3(x1, PISO + 120.0, z1), "madera_clara")
	caja(Vector3(x0, PISO, z0), Vector3(x0 + 1.0, PISO + 120.0, z1), "madera")
	var libros := ["libro_rojo", "libro_azul", "libro_verde", "libro_crema"]
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	for k in 5:
		var y := PISO + k * 29.0
		caja(Vector3(x0, y, z0), Vector3(x1, y + 2.0, z1), "madera_clara")
		if k == 4:
			continue
		var z := z0 + 3.0
		while z < z1 - 6.0:
			var grueso := azar.randf_range(2.2, 4.5)
			var alto := azar.randf_range(16.0, 24.0)
			caja(Vector3(x0 + 3.0, y + 2.0, z), Vector3(x1 - 2.0, y + 2.0 + alto, z + grueso), libros[azar.randi() % libros.size()])
			z += grueso + 0.4
	caja(Vector3(x0, PISO + 120.0, z0), Vector3(x1, PISO + 122.0, z1), "madera_clara")


func _alfombra() -> void:
	caja(Vector3(8.0, PISO, 40.0), Vector3(148.0, PISO + 0.6, 150.0), "alfombra_borde")
	caja(Vector3(12.0, PISO + 0.1, 44.0), Vector3(144.0, PISO + 0.8, 146.0), "alfombra")


func _poster(centro: Vector3) -> void:
	bloque(centro, Vector3(40, 54, 0.8), "madera")
	bloque(centro + Vector3(0, 0, 0.5), Vector3(36, 50, 0.4), "poster")
	esfera(centro + Vector3(0, 6, 0.8), Vector3(22, 22, 0.3), "naranja")
	# una araña recortada contra el sol
	esfera(centro + Vector3(0, 4, 1.0), Vector3(6, 7, 0.3), "poster")
	for k in 4:
		for lado: float in [-1.0, 1.0]:
			var desde := centro + Vector3(lado * 2.5, 6.0 - k * 1.6, 1.0)
			var codo := desde + Vector3(lado * 6.0, 3.0 - k * 1.0, 0)
			palo(desde, codo, 0.7, "poster")
			palo(codo, codo + Vector3(lado * 3.0, -6.0, 0), 0.6, "poster")
	bloque(centro + Vector3(0, -18, 0.8), Vector3(24, 2, 0.3), "naranja")


func _planta(piso: Vector3) -> void:
	cilindro(piso + Vector3(0, 9.0, 0), 9.0, 18.0, "maceta", 14, Basis.IDENTITY, 11.0)
	for k in 7:
		var a := TAU * k / 7.0
		var punta := piso + Vector3(cos(a) * 14.0, 40.0 + 8.0 * sin(a * 3.0), sin(a) * 14.0)
		palo(piso + Vector3(0, 17, 0), punta, 0.8, "hoja")
		esfera(punta, Vector3(9, 3, 6), "hoja", Basis(Vector3.UP, -a))


func _pantufla(piso: Vector3, giro: float) -> void:
	var b := Basis(Vector3.UP, giro)
	esfera(piso + Vector3(0, 2.0, 0), Vector3(7, 4, 17), "pantufla", b, 10)
