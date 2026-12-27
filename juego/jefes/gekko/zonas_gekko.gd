class_name ZonasGekko
extends Node3D
## Dónde le entran los cortes a Yamori: una cápsula por cada parte del cuerpo, pegada a sus huesos, así van donde se lo ve en
## cualquier pose y en cualquier superficie. Todas comparten la misma vida. Si cambia el modelo lo controla probar_zonas_gekko.

## De qué hueso a cuál, y el radio de lo que se ve. Los largos salen del modelo parado.
const PARTES := {
	"cadera": ["cola0", "lomo", 0.98], "lomo": ["lomo", "pecho", 1.12], "pecho": ["pecho", "cuello2", 1.10],
	"brazo_L": ["brazo_L", "antebrazo_L", 0.45], "brazo_R": ["brazo_R", "antebrazo_R", 0.45],
	"antebrazo_L": ["antebrazo_L", "mano_L", 0.48], "antebrazo_R": ["antebrazo_R", "mano_R", 0.48],
	"mano_L": ["mano_L", "dedo3_mano_L", 0.72], "mano_R": ["mano_R", "dedo3_mano_R", 0.72],
	"muslo_L": ["muslo_L", "canilla_L", 0.48], "muslo_R": ["muslo_R", "canilla_R", 0.48],
	"canilla_L": ["canilla_L", "pie_L", 0.48], "canilla_R": ["canilla_R", "pie_R", 0.48],
	"pie_L": ["pie_L", "dedo3_pie_L", 0.72], "pie_R": ["pie_R", "dedo3_pie_R", 0.72],
	"cola_1": ["cola1", "cola3", 0.60], "cola_2": ["cola3", "cola5", 0.52], "cola_3": ["cola5", "cola7", 0.42], "cola_4": ["cola7", "soga", 0.50],
}
## Lo duro va derecho con su hueso: cuál, de dónde a dónde en el modelo parado, y el radio.
const DUROS := {
	"cabeza": ["cabeza", Vector3(0, 1.28, 2.45), Vector3(0, 1.28, 3.40), 0.95],
	"mandibula": ["mandibula", Vector3(0, 0.98, 2.60), Vector3(0, 0.98, 3.45), 0.80],
	"casco": ["yelmo", Vector3(-0.40, 1.80, 2.05), Vector3(0.40, 1.80, 2.05), 1.15],
	"hombrera_L": ["hombrera_L", Vector3(1.05, 1.40, 0.65), Vector3(1.05, 1.40, 1.25), 0.72],
	"hombrera_R": ["hombrera_R", Vector3(-1.05, 1.40, 0.65), Vector3(-1.05, 1.40, 1.25), 0.72],
}
## Hacia estas gira la araña al cortar. Las demás reciben el corte igual, pero no la distraen: si no, le apunta a una mano.
const APUNTA := ["cadera", "lomo", "pecho", "cabeza"]
const DE_LA_COLA := ["cola_1", "cola_2", "cola_3", "cola_4"]
const DE_ENCIMA := ["casco", "hombrera_L", "hombrera_R"]

var _huesos: Skeleton3D
var _zonas := {}


func armar(huesos: Skeleton3D, vida: Vida) -> void:
	_huesos = huesos
	top_level = true
	global_transform = Transform3D.IDENTITY
	for nombre: String in PARTES:
		var p: Array = PARTES[nombre]
		_sumar(nombre, vida, huesos.get_bone_global_rest(huesos.find_bone(p[0])).origin, huesos.get_bone_global_rest(huesos.find_bone(p[1])).origin, p[2])
	for nombre: String in DUROS:
		_sumar(nombre, vida, DUROS[nombre][1], DUROS[nombre][2], DUROS[nombre][3])
	pasar()


func _sumar(nombre: String, vida: Vida, de: Vector3, hasta: Vector3, radio: float) -> void:
	var zona := ZonaGolpeable.new()
	zona.name = nombre
	zona.vida = vida
	var capsula := CapsuleShape3D.new()
	capsula.radius = radio
	capsula.height = de.distance_to(hasta) + radio * 2.0
	var forma := CollisionShape3D.new()
	forma.shape = capsula
	zona.add_child(forma)
	add_child(zona)
	if nombre not in APUNTA:
		zona.remove_from_group("objetivos")
	_zonas[nombre] = zona


## Las lleva a donde están los huesos. Se llama después de posar el cuerpo.
func pasar() -> void:
	for nombre: String in _zonas:
		if PARTES.has(nombre):
			_poner(nombre, _hueso(PARTES[nombre][0]), _hueso(PARTES[nombre][1]))
		else:
			var h := _huesos.find_bone(DUROS[nombre][0])
			var va := _huesos.global_transform * _huesos.get_bone_global_pose(h) * _huesos.get_bone_global_rest(h).affine_inverse()
			_poner(nombre, va * (DUROS[nombre][1] as Vector3), va * (DUROS[nombre][2] as Vector3))


func _hueso(nombre: String) -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone(nombre)).origin


func _poner(nombre: String, de: Vector3, hasta: Vector3) -> void:
	var y := (hasta - de).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
	(_zonas[nombre] as Node3D).global_transform = Transform3D(Basis(x, y, x.cross(y)), (de + hasta) * 0.5)


## Perdió esa parte del cuerpo.
func quitar(nombres: Array) -> void:
	for n: String in nombres:
		if _zonas.has(n):
			(_zonas[n] as Node).queue_free()
			_zonas.erase(n)
