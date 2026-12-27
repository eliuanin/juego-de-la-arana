class_name LenguaGekko
extends MeshInstance3D
## La lengua de Yamori: una cinta ancha y chata que sale de la boca. Descansando se lame un ojo, porque no tiene párpados que
## se muevan. En la fase 2 también pega con ella, y ahí es más gorda.
## Se dibuja solo cuando está afuera.

const COLOR := Color("b8566b")
const TRAMOS := 14
const ANCHO := 0.17
const GRUESO := 0.05
## Cuánto le cuelga antes de tirarla.
const CUELGA := 2.4
## En los ejes de la cabeza parada: de dónde sale, por dónde dobla y el ojo.
const BOCA := Vector3(0.12, 1.0, 3.75)
const DOBLA := Vector3(0.95, 1.25, 3.95)
const OJO := Vector3(0.80, 1.95, 2.75)

var modelo: ModeloGekko


func _ready() -> void:
	top_level = true
	mesh = ImmediateMesh.new()
	material_override = EstiloComic.pintura(null, COLOR, 0.5, 0.9)
	custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	hide()


func lamer(parte: float) -> void:
	var sale := smoothstep(0.16, 0.30, parte) * (1.0 - smoothstep(0.66, 0.78, parte))
	visible = sale > 0.02
	if not visible:
		return
	global_transform = Transform3D.IDENTITY
	var barre := sin(parte * 22.0) * 0.16
	var hasta := OJO + Vector3(0.0, barre, barre * 1.4)
	var puntos: Array[Vector3] = []
	for i in TRAMOS + 1:
		var s := float(i) / TRAMOS * sale
		puntos.append(modelo.punto_cabeza(BOCA.lerp(DOBLA, s).lerp(DOBLA.lerp(hasta, s), s)))
	dibujar(puntos, modelo.global_basis.x)


## Tiesa, de la boca hasta ese punto.
func tirar(de: Vector3, hasta: Vector3) -> void:
	show()
	global_transform = Transform3D.IDENTITY
	var costado := (hasta - de).cross(Vector3.UP)
	costado = costado.normalized() if costado.length() > 0.1 else modelo.global_basis.x
	var puntos: Array[Vector3] = []
	for i in TRAMOS + 1:
		var s := float(i) / TRAMOS
		puntos.append(de.lerp(hasta, s) + costado * sin(s * PI * 3.0) * 0.18)
	dibujar(puntos, costado, 2.2)


## Afuera de la boca, floja: cae para adelante y late de lado a lado, enrollando la punta.
func colgar(de: Vector3, hacia: Vector3, costado: Vector3, cuanto: float, t: float) -> void:
	show()
	global_transform = Transform3D.IDENTITY
	var puntos: Array[Vector3] = []
	for i in TRAMOS + 1:
		var s := float(i) / TRAMOS
		var p := hacia * CUELGA * sin(s * 1.9) * 0.75 + Vector3.DOWN * CUELGA * s * s * 0.7
		puntos.append(de + (p + costado * sin(t * 19.0 - s * 4.5) * 0.6 * s) * cuanto)
	dibujar(puntos, costado, 2.0)


## Una cinta por esos puntos, con canto, más ancha cerca de la punta.
func dibujar(puntos: Array[Vector3], costado: Vector3, gorda := 1.0) -> void:
	var im := mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var anillos := []
	for i in puntos.size():
		var va := (puntos[mini(i + 1, puntos.size() - 1)] - puntos[maxi(i - 1, 0)]).normalized()
		var x := (costado - va * costado.dot(va)).normalized()
		var y := x.cross(va)
		var s := float(i) / (puntos.size() - 1)
		var a := ANCHO * gorda * (0.8 + 0.5 * smoothstep(0.5, 0.85, s)) * (1.0 - 0.75 * smoothstep(0.88, 1.0, s))
		anillos.append([puntos[i] + x * a, puntos[i] + y * GRUESO * gorda, puntos[i] - x * a, puntos[i] - y * GRUESO * gorda])
	for i in anillos.size() - 1:
		for k in 4:
			var p: Array = [anillos[i][k], anillos[i][(k + 1) % 4], anillos[i + 1][(k + 1) % 4], anillos[i + 1][k]]
			var n: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
			if n.dot((p[0] + p[1]) * 0.5 - puntos[i]) < 0.0:
				n = -n
			for j: int in [0, 1, 2, 0, 2, 3]:
				im.surface_set_normal(n)
				im.surface_add_vertex(p[j])
	im.surface_end()
