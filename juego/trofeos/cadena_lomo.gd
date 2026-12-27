class_name CadenaLomo
extends CadenaGekko
## La cadena del gekko, más chica, dando vueltas alrededor del abdomen de la araña. De ahí sale la que arrastra el farol: al
## pegar se desenrosca, y al volver se enrosca, como en la cola de él.

const TAMANO := 0.55
## Cuánta cadena hay en total, contando la que está afuera.
const LARGA := 11.5
const VUELTAS_LOMO := 3.0
## El abdomen, con los ejes de la araña: a qué altura está el medio, y a lo largo (z) cuánto mide de costado y de alto.
const MEDIO := 0.76
const ABDOMEN := [[-1.62, 0.50, 0.44], [-1.50, 0.54, 0.50], [-1.30, 0.60, 0.56], [-1.10, 0.58, 0.55], [-0.95, 0.53, 0.52]]
const PASOS := 72

## Dónde está el abdomen ahora (lleva de los ejes de la araña al mundo), y por dónde sale la cadena.
var lomo := Transform3D.IDENTITY
var sale := Vector3.ZERO
var _vueltas := PackedVector3Array()


func _init() -> void:
	escala = TAMANO
	for i in PASOS + 1:
		var s := float(i) / PASOS
		var medidas := _abdomen(lerpf(ABDOMEN[0][0], ABDOMEN[-1][0], s))
		var a := s * VUELTAS_LOMO * TAU
		_vueltas.append(Vector3(sin(a) * medidas.y, MEDIO + cos(a) * medidas.z, medidas.x))


func _abdomen(z: float) -> Vector3:
	for i in ABDOMEN.size() - 1:
		if z <= ABDOMEN[i + 1][0]:
			var s := inverse_lerp(ABDOMEN[i][0], ABDOMEN[i + 1][0], z)
			return Vector3(z, lerpf(ABDOMEN[i][1], ABDOMEN[i + 1][1], s), lerpf(ABDOMEN[i][2], ABDOMEN[i + 1][2], s))
	return Vector3(z, ABDOMEN[-1][1], ABDOMEN[-1][2])


func _enroscar(n: int) -> int:
	var paso := PASO * escala
	var falta := paso - fposmod(_suelta, paso)
	var queda := LARGA - _suelta
	var p := sale
	var antes := Vector3.INF
	var i := 0
	while i < _vueltas.size() and n < MAXIMO and queda > 0.0:
		var tramo := p.distance_to(_vueltas[i])
		if tramo < falta:
			falta -= tramo
			p = _vueltas[i]
			i += 1
			continue
		p = p.move_toward(_vueltas[i], falta)
		falta = paso
		queda -= paso
		if antes.is_finite():
			var y := (p - antes).normalized()
			var afuera := ((p + antes) * 0.5 - Vector3(0, MEDIO, p.z)).slide(y).normalized()
			var z := afuera.rotated(y, PI * 0.14 * (1.0 if n % 2 == 0 else -1.0))
			_eslabones.set_instance_transform(n, Transform3D(lomo.basis.orthonormalized() * Basis(y.cross(z), y, z) * Basis.from_scale(Vector3.ONE * escala), lomo * ((p + antes) * 0.5)))
			n += 1
		antes = p
	return n
