class_name ZonasKiyohime
extends Node3D
## Dónde le entran los cortes a Kiyohime, y dónde rebotan: a la cabeza se le hace daño; en el cuerpo la hoja pica.
## Las zonas van pegadas a las vértebras, así están siempre donde se la ve.

## El cuello queda sin zona: al lado de la cabeza, le robaría el corte.
const DESDE := 6
const CADA := 3

var _cuerpo: CuerpoSerpiente
var _modelo: Node3D
var _cabeza: ZonaGolpeable
var _tramos: Array[ZonaGolpeable] = []


func armar(modelo: ModeloKiyohime, vida: Vida) -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_modelo = modelo
	_cuerpo = modelo.cuerpo
	_cabeza = _sumar("cabeza", vida, 1.25, 4.2)
	for i in range(DESDE, CuerpoSerpiente.CUANTAS - CADA, CADA):
		var zona := _sumar("tramo_%d" % i, vida, maxf(_cuerpo.radios[i], 0.3), CADA)
		zona.remove_from_group("objetivos")
		_tramos.append(zona)
	pasar()


func _sumar(nombre: String, vida: Vida, radio: float, largo: float) -> ZonaGolpeable:
	var zona := ZonaGolpeable.new()
	zona.name = nombre
	zona.vida = vida
	var capsula := CapsuleShape3D.new()
	capsula.radius = radio
	capsula.height = largo + radio * 2.0
	var forma := CollisionShape3D.new()
	forma.shape = capsula
	zona.add_child(forma)
	add_child(zona)
	return zona


func es_cabeza(zona: ZonaGolpeable) -> bool:
	return zona == _cabeza


func pasar() -> void:
	var c := _cuerpo.cabeza
	_poner(_cabeza, c.origin - c.basis.z * 1.4, c.origin + c.basis.z * 2.8)
	for k in _tramos.size():
		var i := DESDE + k * CADA
		_poner(_tramos[k], _cuerpo.vertebras[i].origin, _cuerpo.vertebras[i + CADA].origin)


func _poner(zona: Node3D, de: Vector3, hasta: Vector3) -> void:
	de = _modelo.to_global(de)
	hasta = _modelo.to_global(hasta)
	var y := (hasta - de).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
	zona.global_transform = Transform3D(Basis(x, y, x.cross(y)), (de + hasta) * 0.5)
