class_name CintaKiyohime
extends MeshInstance3D
## Una punta del obi desatado, en la fase 2. Suelta, cuelga del cuello y la sigue. En un golpe, combate la lleva con "curva":
## recibe de 0 (el cuello) a 1 (la punta) y devuelve el lugar. Trabaja en los ejes de Kiyohime.

const PUNTOS := 14
const TRAMO := 0.62
const ANCHO := 0.62
const PESO := 18.0
const FRENO := 1.8
const TELA := Color("1a9e8c")
const BORDE := Color("d97c41")
const REVES := Color("127365")

var curva := Callable()
## De 0 a 1: cuánto manda la curva.
var fuerza := 0.0
var puntos := PackedVector3Array()
var _antes := PackedVector3Array()


func _ready() -> void:
	mesh = ImmediateMesh.new()
	custom_aabb = AABB(Vector3(-90, -10, -90), Vector3(180, 60, 180))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	material_override = m


## La hace aparecer colgando de ahí.
func soltar(de: Vector3) -> void:
	puntos.clear()
	for i in PUNTOS:
		puntos.append(de + Vector3.DOWN * TRAMO * i)
	_antes = puntos.duplicate()


## Un paso: "de" es de dónde sale, y "hacia" para dónde la tira el nudo.
func pasar(delta: float, de: Vector3, hacia: Vector3) -> void:
	if puntos.is_empty():
		return
	fuerza = move_toward(fuerza, 1.0 if curva.is_valid() else 0.0, delta * (9.0 if curva.is_valid() else 4.0))
	puntos[0] = de
	for i in range(1, PUNTOS):
		var va := (puntos[i] - _antes[i]).limit_length(1.2) * exp(-FRENO * delta) + Vector3.DOWN * PESO * delta * delta
		_antes[i] = puntos[i]
		puntos[i] += va
		if i == 1:
			puntos[i] = puntos[i].lerp(de + hacia * TRAMO, 0.5)
	for vez in 3:
		for i in range(1, PUNTOS):
			puntos[i].y = maxf(puntos[i].y, 0.12)
			puntos[i] = puntos[i - 1] + (puntos[i] - puntos[i - 1]).normalized() * TRAMO
	if curva.is_valid():
		for i in range(1, PUNTOS):
			puntos[i] = puntos[i].lerp(curva.call(float(i) / (PUNTOS - 1)), fuerza)
	_dibujar()


func _dibujar() -> void:
	var m := mesh as ImmediateMesh
	m.clear_surfaces()
	for franja: Array in [[-1.0, -0.72, BORDE], [-0.72, 0.72, TELA], [0.72, 1.0, BORDE]]:
		m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in PUNTOS:
			var va := (puntos[mini(i + 1, PUNTOS - 1)] - puntos[maxi(i - 1, 0)]).normalized()
			var lado := va.cross(Vector3.UP)
			lado = (lado.normalized() if lado.length() > 0.1 else Vector3.RIGHT).rotated(va, 0.9 + 0.5 * sin(i * 0.8))
			var u := float(i) / (PUNTOS - 1)
			var ancho := ANCHO * lerpf(0.7, 1.15, u)
			m.surface_set_color((franja[2] as Color).lerp(REVES, 0.35 * (0.5 + 0.5 * sin(i * 1.7))))
			m.surface_add_vertex(puntos[i] + lado * ancho * franja[0])
			m.surface_set_color(franja[2])
			m.surface_add_vertex(puntos[i] + lado * ancho * franja[1])
		m.surface_end()
