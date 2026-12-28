class_name EnvolturaObi
extends RefCounted
## Por dónde envuelve el obi a cada enemigo cuando descarga las marcas (marcas_obi.gd): un tubo hecho a la medida de su cuerpo,
## que lo sigue aunque se mueva. Un jefe nuevo es una entrada más en MEDIDAS; el que no está usa la de UNO_CUALQUIERA.

## Cada anillo: el hueso que sigue, su centro desde ahí, y cuánto mide de costado y de alto (o de fondo, si está parado).
## Van en el orden en que se enrosca. "parado": lo rodea de abajo para arriba; si no, a lo largo del lomo.
const MEDIDAS := {
	"escorpion": {"vueltas": 7.0, "ancho": 0.27, "anillos": [  # de la cara a la punta de la cola
		["cuerpo", Vector3(0, 0.02, 1.7), 1.23, 0.76], ["cuerpo", Vector3(0, 0.03, 0.2), 1.43, 0.81], ["abdomen2", Vector3(0, 0.10, 0.6), 1.66, 0.94],
		["abdomen2", Vector3(0, 0.12, -0.6), 1.46, 0.90], ["cola1", Vector3(0, 0.10, -0.1), 1.10, 0.85], ["cola2", Vector3.ZERO, 0.90, 0.85],
		["cola3", Vector3.ZERO, 0.88, 0.83], ["cola4", Vector3.ZERO, 0.85, 0.83]]},
	"cria_escorpion": {"vueltas": 3.0, "ancho": 0.13, "parado": true, "suelto": [[-0.1, 0.75, 0.75], [0.9, 0.55, 0.55]]},
	"sapo": {"vueltas": 3.6, "ancho": 0.50, "parado": true, "anillos": [
		["cadera", Vector3(0, -0.6, 0.4), 4.14, 3.86], ["cadera", Vector3(0, 0.8, 0.4), 4.59, 4.65], ["pecho", Vector3(0, 0.5, 0.6), 5.32, 4.82],
		["pecho", Vector3(0, 1.9, 0.6), 4.65, 4.65], ["cabeza", Vector3(0, 0.7, -0.2), 3.71, 4.02], ["cabeza", Vector3(0, 1.7, 0.4), 3.71, 3.14]]},
	"mantis": {"vueltas": 3.6, "ancho": 0.14, "parado": true, "anillos": [
		["cadera", Vector3(0, -0.40, 0.25), 0.72, 0.75], ["cadera", Vector3(0, 0.25, 0.10), 0.82, 0.88], ["pecho", Vector3(0, 0.45, 0.15), 0.76, 0.66],
		["cuello", Vector3(0, 0.05, 0.0), 0.62, 0.50]]},
	"gekko": {"vueltas": 5.0, "ancho": 0.27, "anillos": [  # de la cola al cuello
		["cola1", Vector3.ZERO, 0.68, 0.64], ["cola0", Vector3(0, 0.08, 0), 0.95, 0.81], ["cadera", Vector3(0, 0.06, 0), 1.10, 0.95],
		["lomo", Vector3(0, 0.12, 0), 1.28, 0.99], ["pecho", Vector3(0, 0.13, 0), 1.32, 0.99], ["pecho2", Vector3(0, 0.10, 0), 1.25, 0.99],
		["cuello", Vector3(0, 0.07, 0.1), 1.08, 0.90]]},
	"kiyohime": {"vueltas": 6.0, "ancho": 0.34},
	"muneco": {"vueltas": 3.6, "ancho": 0.15, "parado": true, "suelto": [[0.30, 0.42, 0.42], [1.25, 0.56, 0.52], [2.05, 0.42, 0.42]]},
}
const UNO_CUALQUIERA := {"vueltas": 3.5, "ancho": 0.19, "parado": true, "suelto": [[0.1, 0.8, 0.8], [2.0, 0.8, 0.8]]}
## Kiyohime: qué vértebras del cuello. Con la capucha abierta le pasa por encima y se la ata.
const CUELLO := Vector2i(1, 10)
## Entre anillo y anillo, cuántos más se calculan.
const FINO := 5

var vueltas := 3.5
var ancho := 0.19
var parado := true
## Cuánto más grande que el muñeco es: va a la fuerza del estallido.
var grande := 1.0
## Los anillos ya puestos: el medio, y hasta dónde llega de costado y para arriba.
var medios := PackedVector3Array()
var costados := PackedVector3Array()
var altos := PackedVector3Array()
var _duenio: Node3D
var _medida: Dictionary
var _esqueleto: Skeleton3D


func _init(duenio: Node3D) -> void:
	_duenio = duenio
	var guion: Script = duenio.get_script()
	_medida = MEDIDAS.get(guion.resource_path.get_file().get_basename() if guion else "", UNO_CUALQUIERA)
	vueltas = _medida.vueltas
	ancho = _medida.ancho
	parado = _medida.get("parado", false)
	if _medida.has("anillos"):
		_esqueleto = duenio.find_children("*", "Skeleton3D", true, false)[0]
	poner()
	var caja := AABB(medios[0], Vector3.ZERO)
	for i in medios.size():
		for lado: float in [-1.0, 1.0]:
			caja = caja.expand(medios[i] + costados[i] * lado).expand(medios[i] + altos[i] * lado)
	grande = clampf(caja.size.length() / 3.0, 0.8, 2.6)


func sirve() -> bool:
	return is_instance_valid(_duenio) and _duenio.is_inside_tree()


## Pone los anillos donde está el cuerpo ahora.
func poner() -> void:
	var m := PackedVector3Array()
	var c := PackedVector3Array()
	var a := PackedVector3Array()
	if _medida.has("anillos"):
		var ejes := _esqueleto.global_basis.orthonormalized()
		for anillo: Array in _medida.anillos:
			var h := _esqueleto.find_bone(anillo[0])
			var pose := _esqueleto.get_bone_global_pose(h)
			var gira := ejes * (pose.basis.orthonormalized() * _esqueleto.get_bone_global_rest(h).basis.orthonormalized().inverse())
			m.append(_esqueleto.global_transform * pose.origin + gira * anillo[1])
			c.append(gira.x * anillo[2])
			a.append((gira.z if parado else gira.y) * anillo[3])
	elif _medida.has("suelto"):
		var t := _duenio.global_transform.orthonormalized()
		for anillo: Array in _medida.suelto:
			m.append(t * Vector3(0, anillo[0], 0))
			c.append(t.basis.x * anillo[1])
			a.append(t.basis.z * anillo[2])
	else:
		var modelo: ModeloKiyohime = _duenio.modelo
		var abierta := modelo.capucha * modelo._abierta
		for i in range(CUELLO.y, CUELLO.x - 1, -1):  # sube hacia la cabeza
			var v := modelo.global_transform * modelo.cuerpo.vertebras[i]
			m.append(v.origin)
			var radio := modelo.cuerpo.radios[i] * 1.32
			var ala := inverse_lerp(ModeloKiyohime.TAPA.x, ModeloKiyohime.TAPA.y, CuerpoSerpiente.VERTEBRA + i) * (ModeloKiyohime.COSTILLAS - 1)
			if abierta > 0.0 and ala > 0.0 and ala < ModeloKiyohime.COSTILLAS - 1:
				radio = maxf(radio, (lerpf(ModeloKiyohime.SALE[int(ala)], ModeloKiyohime.SALE[int(ala) + 1], ala - int(ala)) + 0.7) * abierta)
			c.append(v.basis.x.normalized() * radio)
			a.append(v.basis.y.normalized() * modelo.cuerpo.radios[i] * 1.32)
	medios = _afinar(m)
	costados = _afinar(c)
	altos = _afinar(a)


func _afinar(p: PackedVector3Array) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in p.size() - 1:
		for k in FINO:
			r.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], float(k) / FINO))
	r.append(p[-1])
	return r


## Un punto de la superficie: q de 0 a 1 a lo largo, y el giro alrededor. Con "suelta" en 1 queda justo contra el cuerpo.
func punto(q: float, giro: float, suelta := 1.0) -> Vector3:
	var x := clampf(q, 0.0, 1.0) * (medios.size() - 1)
	var i := mini(int(x), medios.size() - 2)
	var f := x - i
	return medios[i].lerp(medios[i + 1], f) + (costados[i].lerp(costados[i + 1], f) * sin(giro) + altos[i].lerp(altos[i + 1], f) * cos(giro)) * suelta


## Lo más bajo del cuerpo envuelto.
func piso() -> float:
	var y := INF
	for i in medios.size():
		y = minf(y, medios[i].y - (0.0 if parado else absf(altos[i].y)))
	return y - (0.2 if parado else 0.0)


func medio() -> Vector3:
	return medios[medios.size() / 2]
