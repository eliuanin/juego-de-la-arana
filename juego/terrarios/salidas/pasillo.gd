@tool
class_name Pasillo
extends Habitacion
## El pasillo de atrás de una puerta, por adentro: piso, paredes y techo, con vigas cada tanto. Va de z = 0 a -largo.
## Los materiales son los de EstiloMundo.

@export var medio := 3.5
@export var alto := 8.4
@export var largo := 5.5
@export var piso := 0.42
@export var de_piso := "casa_piso"
@export var de_pared := "tabla_guardia"
@export var de_viga := "viga_guardia"
## Cuántos marcos de viga.
@export var vigas := 3


func _material(nombre: String) -> Material:
	return EstiloMundo.material(nombre)


func _armar() -> void:
	caja(Vector3(-medio, piso - 0.3, -largo), Vector3(medio, piso, -0.9), de_piso)
	caja(Vector3(-medio, alto, -largo), Vector3(medio, alto + 0.3, -0.9), de_pared)
	for lado: float in [-1.0, 1.0]:
		caja(Vector3(lado * medio, piso, -largo), Vector3(lado * (medio + 0.3), alto, -0.9), de_pared)
	for i in vigas:
		var z := -largo + 0.35 + (largo - 1.6) * i / maxf(vigas - 1, 1.0)
		for lado: float in [-1.0, 1.0]:
			caja(Vector3(lado * (medio - 0.3), piso, z - 0.25), Vector3(lado * medio, alto, z + 0.25), de_viga)
		caja(Vector3(-medio, alto - 0.45, z - 0.25), Vector3(medio, alto, z + 0.25), de_viga)
