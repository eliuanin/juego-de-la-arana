extends RefCounted
## La pinza que le brota después de que la araña le corta la suya. Tiene que notarse que es nueva, igual
## que las dos colas látigo: carne lisa y clara, sin púas ni dientes, y el caparazón a medio armar (unas
## placas sueltas que todavía no se tocan). Acá solo se arma la malla: el tamaño lo lleva el hueso.
## Medidas en ejes del hueso: Y a lo largo, X hacia el dedo que se mueve, Z hacia arriba.

const CARNE := Color("3f7f8f")       # el azul de las colas nuevas
const LATIDO := Color("d8f06a")      # la carne, cuando late (modelo_escorpion.gd)
const PLACA := Color("173c52")       # el azul del caparazón viejo
const VIEJO := Color("b98a35")       # el borde que quedó del corte
const PUNTA := Color("b8c23a")       # como el aguijón de las colas nuevas
const LADOS := 20

## La palma: cada fila es altura, medio ancho y medio alto.
const PALMA := [Vector3(-0.08, 0.14, 0.13), Vector3(0.05, 0.21, 0.19), Vector3(0.22, 0.33, 0.27), Vector3(0.45, 0.43, 0.34),
		Vector3(0.68, 0.44, 0.34), Vector3(0.90, 0.36, 0.28), Vector3(1.05, 0.23, 0.19), Vector3(1.13, 0.05, 0.05)]
const PALMA_X := -0.06
## Lo que ya se le endureció: altura y ángulo del centro, y cuánto abarca a lo largo y alrededor.
const PLACAS := [[0.42, 1.95, 0.21, 0.50], [0.38, 0.95, 0.17, 0.42], [0.78, 1.45, 0.15, 0.62],
		[0.50, 3.10, 0.24, 0.50], [0.48, 4.45, 0.24, 0.60], [0.84, 3.75, 0.11, 0.42]]


## Lo que va en el hueso de la pinza: palma, dedo fijo, placas y el borde roto de la vieja.
static func palma() -> MeshInstance3D:
	var malla := ArrayMesh.new()
	var carne := _nueva()
	var filas := []
	for i in 25:
		var m := _palma_en(lerpf(PALMA[0].x, PALMA[-1].x, i / 24.0))
		filas.append([Vector3(PALMA_X, m.x, 0), Vector2(m.y, m.z), Vector3.UP])
	_tubo(carne, filas)
	var fijo := [Vector3(-0.30, 0.80, 0), Vector3(-0.40, 1.08, 0), Vector3(-0.36, 1.38, 0), Vector3(-0.16, 1.63, 0)]
	_tubo(carne, _dedo(fijo, 0.21, 0.0, 0.80))
	_cerrar(carne, malla, CARNE, 0.18)
	var punta := _nueva()
	_tubo(punta, _dedo(fijo, 0.21, 0.80, 1.0))
	_cerrar(punta, malla, PUNTA, 0.0)
	var placas := _nueva()
	placas.set_smooth_group(-1)  # talladas, no blandas
	for i in PLACAS.size():
		_placa(placas, PLACAS[i], i)
	_cerrar(placas, malla, PLACA, 0.08)
	var borde := _nueva()
	borde.set_smooth_group(-1)
	_borde_roto(borde)
	_cerrar(borde, malla, VIEJO, 0.0)
	return _vestida(malla, "PinzaNueva")


## Lo que va en el hueso del dedo que se mueve.
static func dedo() -> MeshInstance3D:
	var malla := ArrayMesh.new()
	var movil := [Vector3(0.0, -0.18, 0), Vector3(0.10, 0.20, 0), Vector3(0.05, 0.55, 0), Vector3(-0.17, 0.85, 0)]
	var carne := _nueva()
	_tubo(carne, _dedo(movil, 0.21, 0.0, 0.76))
	_cerrar(carne, malla, CARNE, 0.18)
	var punta := _nueva()
	_tubo(punta, _dedo(movil, 0.21, 0.76, 1.0))
	_cerrar(punta, malla, PUNTA, 0.0)
	return _vestida(malla, "DedoNuevo")


static func _vestida(malla: ArrayMesh, nombre: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nombre
	m.mesh = malla
	for i in malla.get_surface_count():
		EstiloComic.agregar_tinta(m, i, 2.6, 5.6)
	return m


static func _nueva() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _cerrar(st: SurfaceTool, malla: ArrayMesh, color: Color, brillo: float) -> void:
	st.index()
	st.generate_normals()
	st.commit(malla)
	malla.surface_set_material(malla.get_surface_count() - 1, EstiloComic.pintura(null, color, brillo, 0.93))


static func _palma_en(y: float) -> Vector3:
	for i in range(1, PALMA.size()):
		if y <= PALMA[i].x or i == PALMA.size() - 1:
			var s := clampf(inverse_lerp(PALMA[i - 1].x, PALMA[i].x, y), 0.0, 1.0)
			return PALMA[i - 1].cubic_interpolate(PALMA[i], PALMA[maxi(i - 2, 0)], PALMA[mini(i + 1, PALMA.size() - 1)], s)
	return PALMA[0]


## Un dedo blando: se afina de a poco hasta la punta. "desde" y "hasta" sacan solo un pedazo del largo.
static func _dedo(p: Array, radio: float, desde: float, hasta: float) -> Array:
	var filas := []
	for i in 13:
		var s := lerpf(desde, hasta, i / 12.0)
		var c: Vector3 = p[0].bezier_interpolate(p[1], p[2], p[3], s)
		var d: Vector3 = p[0].bezier_derivative(p[1], p[2], p[3], s).normalized()
		var r := radio * pow(1.0 - pow(s, 2.0), 0.7) + 0.004
		filas.append([c, Vector2(r, r * 0.95), d])
	return filas


## Piel entre anillos. Cada fila es centro, medio ancho y medio alto, y hacia dónde va.
static func _tubo(st: SurfaceTool, filas: Array) -> void:
	var anillos := []
	for f: Array in filas:
		var lado := (f[2] as Vector3).cross(Vector3.BACK).normalized()
		var anillo := PackedVector3Array()
		for k in LADOS:
			var a := TAU * k / LADOS
			anillo.append(f[0] + lado * cos(a) * f[1].x + Vector3.BACK * sin(a) * f[1].y)
		anillos.append(anillo)
	for i in anillos.size() - 1:
		for k in LADOS:
			var q := (k + 1) % LADOS
			_cara(st, anillos[i][k], anillos[i + 1][k], anillos[i + 1][q], anillos[i][q])
	for punta: int in [0, anillos.size() - 1]:
		for k in LADOS:
			var a: Vector3 = anillos[punta][k]
			var b: Vector3 = anillos[punta][(k + 1) % LADOS]
			for v: Vector3 in ([filas[punta][0], b, a] if punta == 0 else [filas[punta][0], a, b]):
				st.add_vertex(v)


static func _cara(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v: Vector3 in [a, c, b, a, d, c]:
		st.add_vertex(v)


## Un punto de la piel de la palma, levantado "alto" por encima.
static func _en_palma(y: float, a: float, alto: float) -> Vector3:
	var m := _palma_en(y)
	return Vector3(PALMA_X + cos(a) * (m.y + alto), m.x, sin(a) * (m.z + alto))


## Una placa suelta, de borde quebrado, apoyada sobre la carne.
static func _placa(st: SurfaceTool, placa: Array, cual: int) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 71 + cual
	var picos := 11
	var quiebre := []
	for k in picos:
		quiebre.append(azar.randf_range(0.72, 1.12))
	var aros := []
	for aro: Vector2 in [Vector2(0.45, 0.05), Vector2(0.88, 0.04), Vector2(1.0, -0.03)]:
		var puntos := PackedVector3Array()
		for k in picos:
			var a := TAU * k / picos
			var r: float = aro.x * quiebre[k]
			puntos.append(_en_palma(placa[0] + sin(a) * r * placa[2], placa[1] + cos(a) * r * placa[3], aro.y))
		aros.append(puntos)
	var centro := _en_palma(placa[0], placa[1], 0.055)
	for k in picos:
		var q := (k + 1) % picos
		for v: Vector3 in [centro, aros[0][k], aros[0][q]]:
			st.add_vertex(v)
		for i in 2:
			_cara(st, aros[i][k], aros[i][q], aros[i + 1][q], aros[i + 1][k])


## Lo que quedó del caparazón viejo en la muñeca: un anillo astillado del que asoma la carne nueva.
static func _borde_roto(st: SurfaceTool) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var altos := []
	for k in LADOS:
		altos.append((0.20 if k % 2 else 0.07) + azar.randf_range(-0.03, 0.06))
	var aros := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for k in LADOS:
		var a := TAU * k / LADOS
		aros[0].append(Vector3(PALMA_X + cos(a) * 0.23, -0.12, sin(a) * 0.21))
		aros[1].append(_en_palma(altos[k], a, 0.055))
		aros[2].append(_en_palma(altos[k] - 0.02, a, -0.02))
	for i in 2:
		for k in LADOS:
			var q := (k + 1) % LADOS
			_cara(st, aros[i][k], aros[i + 1][k], aros[i + 1][q], aros[i][q])
