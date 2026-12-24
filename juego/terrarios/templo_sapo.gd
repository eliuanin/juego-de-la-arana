@tool
class_name TemploSapo
extends Habitacion
## La sala de templo donde está la pecera del sapo: tatamis, paredes de shoji, un tokonoma con un
## pergamino del sapo, la pecera arriba de un altar laqueado, ranas de piedra que lo cuidan, un taiko
## (el sapo toca el tambor), faroles de papel colgados y la soga sagrada con papeles en el altar.
## Todo en unidades del terrario: la pecera mide 96 x 64 y la sala unos 460 x 380.

## Medio ancho y medio fondo de la sala, y dónde están el piso y el techo.
const SALA := Vector2(230.0, 190.0)
const PISO := -60.0
const TECHO := 170.0
## La tabla del altar, donde apoya la pecera.
const ALTAR := -2.2


func _init() -> void:
	colores = {
		"tatami": ["aca674", 0.0],
		"heri": ["2c2b20", 0.0],
		"madera": ["a8794c", 1.4],
		"madera_oscura": ["4b2f21", 1.8],
		"papel": ["f4ead2", 0.0, true],
		"reja": ["5a3a26", 0.0],
		"laca_roja": ["8e2219", 2.0],
		"laca_negra": ["211819", 2.0],
		"oro": ["ae8a3a", 1.4],
		"piedra": ["8e9089", 2.4],
		"piedra_oscura": ["666a66", 2.2],
		"musgo": ["6f8a3c", 1.4],
		"farol": ["f2683e", 0.0, true],
		"tela": ["eadfc4", 1.8],
		"cuerda": ["d9bf7f", 1.8],
		"cojin": ["5f3a6a", 1.8],
		"bronce": ["5d4a30", 2.0],
		"tinta": ["16110f", 0.0, true],
		"sapo": ["7b9a3c", 0.0, true],
		"flor": ["e0566e", 1.2],
		"hoja": ["4f6e2c", 1.2],
	}


func _armar() -> void:
	_piso()
	_paredes()
	_techo()
	_altar()
	_tokonoma()
	for lado: float in [-1.0, 1.0]:
		_rana(Vector3(lado * 74.0, PISO, 52.0), -lado * 0.5)
	_taiko(Vector3(-160.0, PISO, 70.0))
	_incienso(Vector3(0.0, PISO, 78.0))
	_cojin(Vector3(0.0, PISO, 112.0))
	for f: Vector3 in [Vector3(-120, 118, -110), Vector3(120, 118, -110), Vector3(-130, 112, 120), Vector3(130, 112, 120)]:
		_farol(f)
	_bonsai(Vector3(165.0, PISO, 95.0))


# ---- la sala

func _piso() -> void:
	# tatamis de 2 x 1, con el borde de tela oscura en los lados largos
	var ancho := SALA.x * 2.0 / 4.0
	var fondo := SALA.y * 2.0 / 5.0
	for i in 4:
		for j in 5:
			var a := Vector3(-SALA.x + i * ancho, PISO - 3.0, -SALA.y + j * fondo)
			var b := a + Vector3(ancho, 3.0, fondo)
			caja(a + Vector3(0.6, 0, 0.6), b - Vector3(0.6, 0, 0.6), "tatami")
			caja(Vector3(a.x + 0.6, b.y - 0.3, a.z + 0.6), Vector3(a.x + 4.0, b.y + 0.1, b.z - 0.6), "heri")
			caja(Vector3(b.x - 4.0, b.y - 0.3, a.z + 0.6), Vector3(b.x - 0.6, b.y + 0.1, b.z - 0.6), "heri")
	caja(Vector3(-SALA.x - 10, PISO - 8, -SALA.y - 10), Vector3(SALA.x + 10, PISO - 3, SALA.y + 10), "madera_oscura")


func _paredes() -> void:
	var y0 := PISO
	var y1 := TECHO
	var nageshi := PISO + 175.0   # la viga que corre por arriba de los shoji
	# columnas cada tanto, el zócalo y la viga de arriba
	for lado: int in 4:
		var largo := SALA.x if lado < 2 else SALA.y
		var cuantos := 5 if lado < 2 else 4
		for k in cuantos + 1:
			var t := -largo + 2.0 * largo * k / cuantos
			var p := _en_pared(lado, t, 0.0)
			bloque(Vector3(p.x, (y0 + y1) / 2.0, p.z), Vector3(9, y1 - y0, 9), "madera_oscura")
		_tira(lado, y0, y0 + 6.0, 3.0, "madera_oscura")
		_tira(lado, nageshi, nageshi + 9.0, 4.0, "madera_oscura")
		_tira(lado, nageshi + 9.0, y1, 1.0, "madera")
		if lado == 0:
			continue  # al fondo está el tokonoma
		# shoji: papel y la reja de madera por delante
		for k in cuantos:
			var t0 := -largo + 2.0 * largo * k / cuantos + 4.5
			var t1 := -largo + 2.0 * largo * (k + 1) / cuantos - 4.5
			_shoji(lado, t0, t1, y0 + 6.0, nageshi)


## Un punto de una pared: lado 0 fondo, 1 frente, 2 izquierda, 3 derecha. "t" corre a lo largo, "adentro" la despega.
func _en_pared(lado: int, t: float, adentro: float) -> Vector3:
	match lado:
		0: return Vector3(t, 0, -SALA.y + adentro)
		1: return Vector3(t, 0, SALA.y - adentro)
		2: return Vector3(-SALA.x + adentro, 0, t)
		_: return Vector3(SALA.x - adentro, 0, t)


## Una tira a lo largo de toda la pared, de y0 a y1, que sale "sale" hacia adentro.
func _tira(lado: int, y0: float, y1: float, sale: float, material: String) -> void:
	var largo := SALA.x if lado < 2 else SALA.y
	var a := _en_pared(lado, -largo, 0.0)
	var b := _en_pared(lado, largo, sale)
	caja(Vector3(a.x, y0, a.z), Vector3(b.x, y1, b.z), material)


func _shoji(lado: int, t0: float, t1: float, y0: float, y1: float) -> void:
	var a := _en_pared(lado, t0, 0.5)
	var b := _en_pared(lado, t1, 1.5)
	caja(Vector3(a.x, y0, a.z), Vector3(b.x, y1, b.z), "papel")
	# reja: tres verticales y cinco horizontales, y el marco
	var largo := t1 - t0
	for k in 4:
		var t := t0 + largo * k / 3.0
		var p := _en_pared(lado, t, 2.0)
		var q := _en_pared(lado, t, 2.0)
		palo(Vector3(p.x, y0, p.z), Vector3(q.x, y1, q.z), 1.8 if k in [0, 3] else 1.0, "reja")
	for k in 7:
		var y := y0 + (y1 - y0) * k / 6.0
		var p := _en_pared(lado, t0, 2.0)
		var q := _en_pared(lado, t1, 2.0)
		palo(Vector3(p.x, y, p.z), Vector3(q.x, y, q.z), 1.8 if k in [0, 6] else 1.0, "reja")


func _techo() -> void:
	caja(Vector3(-SALA.x, TECHO, -SALA.y), Vector3(SALA.x, TECHO + 4.0, SALA.y), "madera")
	# tablas cruzadas por vigas
	for k in range(-4, 5):
		var x := SALA.x * k / 4.5
		caja(Vector3(x - 2.5, TECHO - 6.0, -SALA.y), Vector3(x + 2.5, TECHO, SALA.y), "madera_oscura")
	for k in range(-3, 4):
		var z := SALA.y * k / 3.5
		caja(Vector3(-SALA.x, TECHO - 3.0, z - 1.0), Vector3(SALA.x, TECHO, z + 1.0), "madera_oscura")


# ---- el altar con la pecera

func _altar() -> void:
	# tabla negra donde apoya la pecera, cuerpo rojo, zócalo negro y bordes dorados
	caja(Vector3(-60, ALTAR - 4.0, -42), Vector3(60, ALTAR, 42), "laca_negra")
	caja(Vector3(-61, ALTAR - 4.6, -43), Vector3(61, ALTAR - 3.6, 43), "oro")
	caja(Vector3(-54, PISO + 7.0, -37), Vector3(54, ALTAR - 4.0, 37), "laca_roja")
	caja(Vector3(-62, PISO, -45), Vector3(62, PISO + 7.0, 45), "laca_negra")
	caja(Vector3(-62.5, PISO + 6.5, -45.5), Vector3(62.5, PISO + 7.5, 45.5), "oro")
	# paneles con marco dorado al frente y a los costados
	for x: float in [-27.0, 27.0]:
		_panel(Vector3(x, (PISO + 7.0 + ALTAR - 4.0) / 2.0, 37.2), Vector2(44, 36), 0.0)
	for sx: float in [-1.0, 1.0]:
		_panel(Vector3(sx * 54.2, (PISO + 7.0 + ALTAR - 4.0) / 2.0, 0.0), Vector2(60, 36), PI / 2.0)
	# la soga sagrada al frente, con cuatro papeles en zigzag
	var y := ALTAR - 9.0
	for k in 12:
		var x0 := -52.0 + 104.0 * k / 12.0
		var x1 := -52.0 + 104.0 * (k + 1) / 12.0
		var caida := 3.0 * sin(PI * (k + 0.5) / 12.0)
		palo(Vector3(x0, y - 3.0 * sin(PI * k / 12.0), 40.5), Vector3(x1, y - 3.0 * sin(PI * (k + 1) / 12.0), 40.5), 3.4, "cuerda")
		if k % 3 == 1:
			_shide(Vector3((x0 + x1) / 2.0, y - caida - 1.5, 41.0))
	for sx: float in [-1.0, 1.0]:
		aro(Vector3(sx * 53.0, y, 40.5), 2.6, 1.3, "cuerda", Basis(Vector3.FORWARD, PI / 2.0))


func _panel(centro: Vector3, medida: Vector2, giro: float) -> void:
	var base := Basis(Vector3.UP, giro)
	bloque(centro, Vector3(medida.x, medida.y, 0.6), "oro", base)
	bloque(centro + base * Vector3(0, 0, 0.35), Vector3(medida.x - 3.0, medida.y - 3.0, 0.6), "laca_roja", base)


## El papel en zigzag que cuelga de la soga.
func _shide(arriba: Vector3) -> void:
	for k in 4:
		var x := 1.6 if k % 2 == 0 else -1.6
		bloque(arriba + Vector3(x * 0.5, -k * 3.0 - 1.5, 0), Vector3(3.2, 3.0, 0.3), "tela")


func _tokonoma() -> void:
	# el hueco del fondo, con su tarima, el pergamino del sapo y un florero
	var z := -SALA.y
	caja(Vector3(-70, PISO, z), Vector3(70, PISO + 9.0, z + 40.0), "madera")
	caja(Vector3(-70, PISO + 9.0, z + 38.0), Vector3(70, PISO + 11.0, z + 40.0), "laca_negra")
	caja(Vector3(-SALA.x, PISO, z), Vector3(SALA.x, TECHO, z + 1.0), "tela")
	for x: float in [-72.0, 72.0]:
		bloque(Vector3(x, (PISO + TECHO) / 2.0, z + 38.0), Vector3(7, TECHO - PISO, 7), "madera_oscura")
	caja(Vector3(-72, PISO + 160.0, z), Vector3(72, PISO + 172.0, z + 40.0), "madera_oscura")
	# a los costados del tokonoma, más shoji
	for t: Vector2 in [Vector2(-SALA.x + 4.5, -76.0), Vector2(76.0, SALA.x - 4.5)]:
		_shoji(0, t.x, t.y, PISO + 6.0, PISO + 175.0)
	# pergamino: papel, varillas y el sapo pintado (panza, cabeza, ojos y el tambor)
	var p := Vector3(0, PISO + 95.0, z + 2.0)
	bloque(p, Vector3(44, 110, 0.6), "tela")
	bloque(p + Vector3(0, 0, 0.4), Vector3(36, 96, 0.4), "papel")
	cilindro(p + Vector3(0, 57, 0.5), 1.4, 52, "laca_negra", 8, Basis(Vector3.FORWARD, PI / 2.0))
	cilindro(p + Vector3(0, -57, 0.5), 1.6, 50, "laca_negra", 8, Basis(Vector3.FORWARD, PI / 2.0))
	palo(p + Vector3(-10, 57, 0.4), p + Vector3(0, 70, 0.4), 0.4, "cuerda")
	palo(p + Vector3(10, 57, 0.4), p + Vector3(0, 70, 0.4), 0.4, "cuerda")
	var d := p + Vector3(0, -10, 1.0)
	esfera(d, Vector3(26, 20, 0.4), "sapo")
	esfera(d + Vector3(0, 12, 0), Vector3(20, 12, 0.4), "sapo")
	for sx: float in [-1.0, 1.0]:
		esfera(d + Vector3(sx * 6.5, 17, 0.2), Vector3(5, 5, 0.4), "tinta")
		esfera(d + Vector3(sx * 13, -8, 0.1), Vector3(9, 6, 0.4), "sapo")
	esfera(d + Vector3(0, -2, 0.3), Vector3(12, 9, 0.4), "tela")
	bloque(d + Vector3(0, 9, 0.3), Vector3(9, 0.8, 0.2), "tinta")
	# trazos de tinta al costado, como un poema
	for k in 5:
		bloque(p + Vector3(13, 38 - k * 7.0, 0.7), Vector3(1.2, 4.5, 0.2), "tinta")
	esfera(p + Vector3(-12, -40, 0.7), Vector3(5, 5, 0.2), "laca_roja")  # el sello
	# florero con ramas y flores
	var f := Vector3(48, PISO + 11.0, z + 20.0)
	cilindro(f + Vector3(0, 9, 0), 6.0, 18.0, "bronce", 12, Basis.IDENTITY, 4.0)
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		var punta := f + Vector3(cos(a) * 10.0, 30.0 + 6.0 * sin(a * 2.0), sin(a) * 5.0)
		palo(f + Vector3(0, 18, 0), punta, 0.6, "madera_oscura")
		esfera(punta, Vector3(4, 3, 4), "flor" if k % 2 == 0 else "hoja")


# ---- lo de la sala

## Una rana de piedra sentada, mirando al frente y un poco hacia el altar.
func _rana(piso: Vector3, giro: float) -> void:
	var b := Basis(Vector3.UP, giro)
	var c := func(v: Vector3) -> Vector3: return piso + b * v
	cilindro(c.call(Vector3(0, 3, 0)), 17.0, 6.0, "piedra_oscura", 10)  # pedestal
	esfera(c.call(Vector3(0, 16, -2)), Vector3(26, 22, 28), "piedra", b)  # cuerpo
	esfera(c.call(Vector3(0, 28, 4)), Vector3(20, 14, 18), "piedra", b)   # cabeza
	for sx: float in [-1.0, 1.0]:
		esfera(c.call(Vector3(sx * 6.0, 34, 6)), Vector3(7, 7, 7), "piedra", b)  # ojos
		esfera(c.call(Vector3(sx * 6.0, 35, 9)), Vector3(3, 3, 2), "tinta", b)
		esfera(c.call(Vector3(sx * 10.0, 9, 10)), Vector3(7, 12, 8), "piedra", b)  # patas de adelante
		esfera(c.call(Vector3(sx * 14.0, 8, -6)), Vector3(10, 10, 16), "piedra", b)  # patas de atrás
	bloque(c.call(Vector3(0, 25, 12.5)), Vector3(10, 0.8, 0.8), "tinta", b)  # la boca
	esfera(c.call(Vector3(-4, 23, -12)), Vector3(9, 4, 8), "musgo", b)
	# el babero rojo, como las estatuas de los templos
	esfera(c.call(Vector3(0, 17, 11.5)), Vector3(20, 13, 2.5), "laca_roja", b)
	palo(c.call(Vector3(-9, 23, 10.5)), c.call(Vector3(9, 23, 10.5)), 1.0, "cuerda")


## Un taiko grande acostado en su soporte de madera.
func _taiko(piso: Vector3) -> void:
	var acostado := Basis(Vector3.FORWARD, PI / 2.0)
	var centro := piso + Vector3(0, 46, 0)
	cilindro(centro, 30.0, 34.0, "laca_roja", 20, acostado)
	esfera(centro, Vector3(32, 64, 64), "laca_roja", acostado, 18)  # la panza del barril
	for sx: float in [-1.0, 1.0]:
		cilindro(centro + Vector3(sx * 18.5, 0, 0), 29.0, 1.6, "tela", 24, acostado)
		aro(centro + Vector3(sx * 17.0, 0, 0), 29.6, 0.9, "laca_negra", acostado, 32)
		for k in 16:  # tachas
			var a := TAU * k / 16.0
			esfera(centro + Vector3(sx * 16.6, cos(a) * 29.0, sin(a) * 29.0), Vector3(1.6, 1.6, 1.6), "oro", Basis.IDENTITY, 6)
	esfera(centro + Vector3(18.8, 0, 0), Vector3(0.4, 14, 14), "tinta")  # el tomoe del parche, simple
	# soporte: dos patas cruzadas a cada lado y travesaños
	for sz: float in [-1.0, 1.0]:
		palo(piso + Vector3(-22, 0, sz * 24), piso + Vector3(8, 40, sz * 22), 4.5, "madera_oscura")
		palo(piso + Vector3(22, 0, sz * 24), piso + Vector3(-8, 40, sz * 22), 4.5, "madera_oscura")
	palo(piso + Vector3(-20, 8, -24), piso + Vector3(-20, 8, 24), 3.0, "madera_oscura")
	palo(piso + Vector3(20, 8, -24), piso + Vector3(20, 8, 24), 3.0, "madera_oscura")
	# los palillos, apoyados
	palo(piso + Vector3(30, 1, 18), piso + Vector3(44, 3, 30), 2.0, "madera")
	palo(piso + Vector3(32, 1, 14), piso + Vector3(48, 3, 24), 2.0, "madera")


func _incienso(piso: Vector3) -> void:
	cilindro(piso + Vector3(0, 12, 0), 9.0, 10.0, "bronce", 14, Basis.IDENTITY, 11.0)
	aro(piso + Vector3(0, 17, 0), 11.0, 1.0, "bronce", Basis.IDENTITY, 16)
	for k in 3:
		var a := TAU * k / 3.0
		palo(piso + Vector3(cos(a) * 7.0, 0, sin(a) * 7.0), piso + Vector3(cos(a) * 7.0, 8, sin(a) * 7.0), 2.0, "bronce")
	for k in 3:
		palo(piso + Vector3(-2.0 + k * 2.0, 16, 0), piso + Vector3(-3.0 + k * 3.0, 34, 0), 0.35, "laca_roja")


func _cojin(piso: Vector3) -> void:
	bloque(piso + Vector3(0, 3.5, 0), Vector3(48, 7, 44), "cojin")
	esfera(piso + Vector3(0, 6.5, 0), Vector3(46, 3, 42), "cojin")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			esfera(piso + Vector3(sx * 23, 5, sz * 21), Vector3(4, 4, 4), "oro", Basis.IDENTITY, 6)


## Un farol de papel colgado del techo.
func _farol(centro: Vector3) -> void:
	palo(centro + Vector3(0, 16, 0), Vector3(centro.x, TECHO - 6.0, centro.z), 0.6, "tinta")
	esfera(centro, Vector3(22, 30, 22), "farol", Basis.IDENTITY, 12)
	cilindro(centro + Vector3(0, 14, 0), 6.5, 3.0, "laca_negra", 12)
	cilindro(centro + Vector3(0, -14, 0), 6.5, 3.0, "laca_negra", 12)
	for y: float in [-6.0, 0.0, 6.0]:
		aro(centro + Vector3(0, y, 0), 11.0 - absf(y) * 0.25, 0.3, "laca_negra", Basis.IDENTITY, 16)
	cilindro(centro + Vector3(0, -19, 0), 1.2, 6.0, "laca_roja", 6)


func _bonsai(piso: Vector3) -> void:
	bloque(piso + Vector3(0, 4, 0), Vector3(30, 8, 22), "laca_negra")  # mesita
	bloque(piso + Vector3(0, 11, 0), Vector3(24, 6, 16), "bronce")      # maceta
	var tronco := [Vector3(0, 14, 0), Vector3(4, 24, 2), Vector3(-2, 32, 0), Vector3(3, 40, -1)]
	for k in tronco.size() - 1:
		palo(piso + tronco[k], piso + tronco[k + 1], 2.6 - k * 0.6, "madera_oscura")
	for h: Vector3 in [Vector3(-8, 32, 0), Vector3(9, 30, 2), Vector3(3, 42, -1), Vector3(-3, 38, 4)]:
		esfera(piso + h, Vector3(13, 7, 11), "hoja")
