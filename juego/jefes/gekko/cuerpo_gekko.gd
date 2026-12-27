class_name CuerpoGekko
## El peso de Yamori. El cuerpo va colgado de resortes sobre las patas, que quedan clavadas: al arrancar se sienta para atrás,
## al frenar sigue de largo y baja el pecho, al doblar se tumba para adentro, corre más pegado al piso y cada pisada lo
## hunde un poco. Al girar va primero la cabeza, después el pecho, y la cadera llega tarde.
## Solo cuando se mueve por su cuenta; en los ataques manda la animación.

const DUREZA := 210.0
const FRENO := 17.0
## Cuánto lo mueve cada cosa, y los topes. Cabecea: para arriba al arrancar, para abajo al frenar.
const CABECEA := 0.0030
const CABECEA_TOPE := Vector2(0.13, 0.07)
const SIGUE := 0.0060
const SIGUE_TOPE := 0.38
const TUMBA := 0.0042
const TUMBA_TOPE := 0.17
const AGACHA := 0.17
const PISADA := 1.15
## La cadera, por cada radián por segundo que gira, y su tope.
const TARDA := 0.055
const TARDA_TOPE := 0.42
const RAPIDO := 11.0
const SUAVE := 22.0

## Cuánto se corre (al costado, para arriba y para adelante), y cuánto cabecea, se atrasa la cadera y se tumba.
var lugar := Vector3.ZERO
var giro := Vector3.ZERO
var _lugar_va := Vector3.ZERO
var _giro_va := Vector3.ZERO
var _iba := Vector3.ZERO


## va: la velocidad, y gira: cuánto gira por segundo, en sus ejes. libre: si no lo lleva un gesto.
func pasar(delta: float, va: Vector3, gira: float, pisadas: int, libre: bool) -> void:
	va = _iba.lerp(va, 1.0 - exp(-SUAVE * delta))
	var empuje := (va - _iba) / delta
	_iba = va
	var meta := Vector3.ZERO
	var meta_giro := Vector3.ZERO
	if libre:
		var corre := minf(va.length() / RAPIDO, 1.0)
		meta = Vector3(-empuje.x * SIGUE, 0, -empuje.z * SIGUE).limit_length(SIGUE_TOPE) + Vector3.DOWN * AGACHA * corre
		meta_giro = Vector3(clampf(-empuje.z * CABECEA, -CABECEA_TOPE.x, CABECEA_TOPE.y), clampf(-gira * TARDA, -TARDA_TOPE, TARDA_TOPE), clampf(-va.z * gira * TUMBA, -TUMBA_TOPE, TUMBA_TOPE))
		_lugar_va.y -= PISADA * pisadas * (0.35 + 0.65 * corre)
	_lugar_va += ((meta - lugar) * DUREZA - _lugar_va * FRENO) * delta
	_giro_va += ((meta_giro - giro) * DUREZA - _giro_va * FRENO) * delta
	lugar += _lugar_va * delta
	giro += _giro_va * delta
