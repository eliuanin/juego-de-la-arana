@tool
class_name ParedBambu
extends Habitacion
## Una pared de la pecera de la mantis: cañas de bambú atadas, con hojas arriba, y encima el vidrio.
## Con "puerta", en el medio va una puerta corrediza de papel.
## Corre a lo largo de X y mira hacia +Z; en z = 0 está el choque, así que nada sale para el lado de la pelea
## salvo las hojas de arriba. Cuelga del choque de su pared, así se esconde con ella.

const VIDRIO := preload("res://terrarios/vidrio.gdshader")

@export var largo := 48.0
@export var alto := 15.0
## Hasta dónde llegan las cañas, y cuánto cambia de una a otra.
@export var alto_bambu := 7.6
@export var cambia := 1.5
## Ancho de la puerta de papel. 0 = sin puerta.
@export var puerta := 0.0
@export var semilla := 1
## Si las dos hojas del medio van sueltas ("hojas"), para que puerta_dojo.gd las corra.
@export var se_abre := false

const RADIO := 0.44
const ALTO_PUERTA := 8.4

static var _hoja: ArrayMesh
var _azar := RandomNumberGenerator.new()
var hojas: Array[Hoja] = []


## Una hoja corrediza suelta, con el origen en el piso y en su medio.
class Hoja extends Habitacion:
	var pared: ParedBambu
	var ancho := 3.5

	func _material(nombre: String) -> Material:
		return pared._material(nombre)

	func _armar() -> void:
		caja(Vector3(-ancho / 2.0, 0.4, -0.72), Vector3(ancho / 2.0, ALTO_PUERTA, -0.66), "papel")
		ParedBambu.reja(self, -ancho / 2.0, ancho / 2.0)


func _init() -> void:
	colores = {
		"cana": ["7f9a4e", 1.3],
		"cana_clara": ["a3b566", 1.3],
		"cana_oscura": ["5b7a45", 1.3],
		"nudo": ["39512f", 0.0],
		"hoja": ["4f8047", 0.0],
		"hoja_clara": ["7ba257", 0.0],
		"soga": ["b79c62", 1.4],
		"madera": ["4a2e22", 1.8],
		"papel": ["7fa3a3", 0.0, true],
		"hueco": ["0b1614", 0.0, true],
	}


func _material(nombre: String) -> Material:
	if nombre != "vidrio":
		return super(nombre)
	var m := ShaderMaterial.new()
	m.shader = VIDRIO
	return m


func _armar() -> void:
	_azar.seed = semilla
	var medio := largo / 2.0
	if se_abre:  # atrás de la puerta no hay vidrio: se pasa
		for lado: float in [-1.0, 1.0]:
			var ancho := medio - puerta / 2.0
			plano(Vector3(lado * (medio - ancho / 2.0), ALTO_PUERTA / 2.0, -0.95), Vector2(ancho, ALTO_PUERTA), Vector3.BACK, "vidrio")
		plano(Vector3(0, (alto + ALTO_PUERTA) / 2.0, -0.95), Vector2(largo, alto - ALTO_PUERTA), Vector3.BACK, "vidrio")
	else:
		plano(Vector3(0, alto / 2.0, -0.95), Vector2(largo, alto), Vector3.BACK, "vidrio")
	# detrás de las cañas, negro: entre una y otra no se ve el vidrio
	for lado: float in [-1.0, 1.0]:
		var ancho := medio - puerta / 2.0
		plano(Vector3(lado * (medio - ancho / 2.0), alto_bambu / 2.0 - 0.6, -0.9), Vector2(ancho, alto_bambu - 1.2), Vector3.BACK, "hueco")
	caja(Vector3(-medio, 0, -0.9), Vector3(medio, 0.45, 0.0), "madera")
	caja(Vector3(-medio, alto - 0.8, -0.9), Vector3(medio, alto, -0.3), "madera")
	for lado: float in [-1.0, 1.0]:  # los postes de las esquinas
		caja(Vector3(lado * medio, 0, -0.95), Vector3(lado * (medio + 0.95), alto, 0.0), "madera")
	var cuantas := int(largo / (RADIO * 2.08))
	for i in cuantas:
		var x := -medio + largo * (i + 0.5) / cuantas
		if puerta <= 0.0 or absf(x) > puerta / 2.0 + RADIO * 0.6:
			_cana(x)
	for lado: float in [-1.0, 1.0]:
		var desde := puerta / 2.0 if puerta > 0.0 else 0.0
		for y: float in [2.2, 5.4]:  # las dos cañas acostadas que atan a las demás
			var tira := medio - desde
			cilindro(Vector3(lado * (desde + tira / 2.0), y, -0.1), 0.2, tira, "cana_oscura", 8, Basis(Vector3.FORWARD, PI / 2.0))
			for k in int(tira / 3.6):
				bloque(Vector3(lado * (desde + 1.8 + k * 3.6), y, -0.1), Vector3(0.34, 0.56, 0.5), "soga")
	if puerta > 0.0:
		_puerta()


func _cana(x: float) -> void:
	var arriba := alto_bambu + _azar.randf_range(-cambia, cambia)
	var radio := RADIO * _azar.randf_range(0.86, 1.0)
	var z := -RADIO - 0.02
	cilindro(Vector3(x, arriba / 2.0, z), radio, arriba, ["cana", "cana", "cana_clara", "cana_oscura"][_azar.randi() % 4], 9)
	var y := _azar.randf_range(0.8, 1.9)
	while y < arriba - 0.3:
		cilindro(Vector3(x, y, z), radio * 1.08, 0.13, "nudo", 9)
		y += _azar.randf_range(1.7, 2.1)
	if _azar.randf() < 0.55:
		var nace := Vector3(x, arriba - _azar.randf_range(0.0, 1.2), z + radio)
		for k in 5:
			var abre := _azar.randf_range(-1.3, 1.3)
			var hacia := Vector3(sin(abre), _azar.randf_range(-0.75, 0.6), cos(abre) * 0.45).normalized()
			_poner_hoja(nace, hacia, _azar.randf_range(1.0, 1.8), "hoja" if k % 2 else "hoja_clara")


## Una hoja larga y finita que sale de "nace".
func _poner_hoja(nace: Vector3, hacia: Vector3, medida: float, material: String) -> void:
	if not _hoja:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Vector3 in [Vector3.ZERO, Vector3(0.13, 0.35, 0), Vector3(-0.13, 0.35, 0), Vector3(-0.13, 0.35, 0), Vector3(0.13, 0.35, 0), Vector3(0, 1, 0)]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(p.x, p.y))
			st.add_vertex(p)
		_hoja = st.commit()
	var x := hacia.cross(Vector3.BACK).normalized()
	_sumar(_hoja, Transform3D(Basis(x, hacia, x.cross(hacia)).scaled_local(Vector3.ONE * medida), nace), material)


## Dos hojas corredizas de papel con su reja, entre dos postes.
func _puerta() -> void:
	var medio := puerta / 2.0
	for lado: float in [-1.0, 1.0]:
		caja(Vector3(lado * medio - 0.35, 0, -0.9), Vector3(lado * medio + 0.35, ALTO_PUERTA + 0.6, 0.0), "madera")
	caja(Vector3(-medio - 0.8, ALTO_PUERTA, -0.9), Vector3(medio + 0.8, ALTO_PUERTA + 0.7, 0.0), "madera")
	var cuantas := 4
	var ancho := puerta / cuantas
	hojas.clear()
	for i in cuantas:
		var a := -medio + ancho * i
		if se_abre and i in [1, 2]:
			var hoja := Hoja.new()
			hoja.pared = self
			hoja.ancho = ancho
			hoja.position.x = a + ancho / 2.0
			hoja.set_meta("habitacion", true)
			add_child(hoja)
			hojas.append(hoja)
			continue
		caja(Vector3(a, 0.4, -0.8), Vector3(a + ancho, ALTO_PUERTA, -0.7), "papel")
		reja(self, a, a + ancho)


## La reja de una hoja, de "a" a "b".
static func reja(en: Habitacion, a: float, b: float) -> void:
	for x: float in [a + 0.12, b - 0.12]:
		en.palo(Vector3(x, 0.4, -0.55), Vector3(x, ALTO_PUERTA, -0.55), 0.26, "madera")
	en.caja(Vector3(a, 0.4, -0.65), Vector3(b, 2.0, -0.5), "madera")
	for k in range(1, 3):
		var x := lerpf(a, b, k / 3.0)
		en.palo(Vector3(x, 2.0, -0.6), Vector3(x, ALTO_PUERTA, -0.6), 0.1, "madera")
	for k in range(1, 6):
		var y := lerpf(2.0, ALTO_PUERTA, k / 6.0)
		en.palo(Vector3(a, y, -0.6), Vector3(b, y, -0.6), 0.1, "madera")
