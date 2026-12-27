class_name PatasGecko
## Las patas de Yamori cuando no camina derecho por el piso: colgado del techo, en las paredes, girando o apuntando. Cada
## mano y cada pie queda pegado donde pisó, y cuando el cuerpo se le va lejos da un paso, en diagonal como un gecko. Así no
## se desliza, vaya para donde vaya. El lomo culebrea con los pasos.

const PATAS := [["brazo_L", "antebrazo_L", "mano_L"], ["muslo_R", "canilla_R", "pie_R"], ["brazo_R", "antebrazo_R", "mano_R"], ["muslo_L", "canilla_L", "pie_L"]]
## Cuánto se le tiene que ir el cuerpo para dar un paso, quieto y a las corridas, y a cuánto lo da aunque no le toque.
const PASO := Vector2(0.45, 1.0)
const CORRIENDO := 12.0
const ESTIRADA := 1.9
## Cuánto dura un paso, quieto y a las corridas, y cuánto levanta la pata.
const DURA := Vector2(0.16, 0.075)
const ALTO := 0.50
## Cuánto culebrean el pecho y la cadera por cada unidad que se adelanta una pata.
const CULEBREA := 0.13
const CULEBREA_TOPE := 0.34
const TOMA := 20.0
## Más rápido que esto no caminó: lo cambiaron de lugar.
const SALTO := 60.0

var _huesos: Skeleton3D
var _patas := []            # por cada una: sus huesos y dónde pisa parado
var _pisa: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _de: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _va: Array[float] = [1.0, 1.0, 1.0, 1.0]  # cuánto va del paso; 1, apoyada
var _peso := 0.0
var _antes := Vector3.INF
var _rapidez := Vector3.ZERO


func _init(huesos: Skeleton3D) -> void:
	_huesos = huesos
	for p: Array in PATAS:
		var h := p.map(func(n: String) -> int: return huesos.find_bone(n))
		_patas.append([h, huesos.get_bone_global_rest(h[2]).origin])


## Cuánto doblan el pecho y la cadera para acompañar los pasos.
func culebreo() -> Vector2:
	if _peso < 0.01:
		return Vector2.ZERO
	var adelante := []
	for i in 4:
		adelante.append((_huesos.to_local(_pisa[i]) - _patas[i][1]).z)
	return Vector2(adelante[2] - adelante[0], adelante[1] - adelante[3]).clampf(-CULEBREA_TOPE / CULEBREA, CULEBREA_TOPE / CULEBREA) * CULEBREA * _peso


## Un paso: después de posar el cuerpo. Si no manda, las patas van donde diga la animación.
func pasar(delta: float, manda: bool) -> void:
	var aca := _huesos.global_position
	var va := (aca - _antes) / delta if _antes.is_finite() else Vector3.ZERO
	_antes = aca
	if va.length() > SALTO:
		_peso = 0.0
		va = Vector3.ZERO
	_rapidez = _rapidez.lerp(va, 1.0 - exp(-25.0 * delta))
	_peso = lerpf(_peso, 1.0 if manda else 0.0, 1.0 - exp(-TOMA * delta))
	if _peso < 0.01:
		for i in 4:
			_pisa[i] = _huesos.global_transform * _huesos.get_bone_global_pose(_patas[i][0][2]).origin
			_va[i] = 1.0
		return
	_dar_pasos(delta)
	for i in 4:
		_estirar(_patas[i][0], _huesos.to_local(_pisa[i]))


func _dar_pasos(delta: float) -> void:
	var piso := _huesos.global_basis.y.normalized()
	var va := _rapidez.slide(piso)
	var corre := clampf(va.length() / CORRIENDO, 0.0, 1.0)
	var dura := lerpf(DURA.x, DURA.y, corre)
	var lejos: Array[float] = []
	for i in 4:
		lejos.append((_huesos.to_global(_patas[i][1]) - _pisa[i]).length())
	for i in 4:
		var otras := 1 - i / 2  # las dos de la otra diagonal
		var puede := _va[otras * 2] >= 0.6 and _va[otras * 2 + 1] >= 0.6
		var le_toca := lejos[i] >= maxf(lejos[otras * 2], lejos[otras * 2 + 1]) * 0.8
		if _va[i] >= 1.0 and (lejos[i] > lerpf(PASO.x, PASO.y, corre) and puede and le_toca or lejos[i] > ESTIRADA):
			_va[i] = 0.0
			_de[i] = _pisa[i]
		if _va[i] < 1.0:
			_va[i] = minf(_va[i] + delta / dura, 1.0)
			var s := smoothstep(0.0, 1.0, _va[i])
			# pisa adelantada, para que el cuerpo le pase por encima
			var hasta := _huesos.to_global(_patas[i][1]) + va * dura * (1.0 - _va[i]) + va.limit_length(CORRIENDO) / CORRIENDO * PASO.y * 0.8
			_pisa[i] = _de[i].lerp(hasta, s) + piso * ALTO * sin(_va[i] * PI)


## Dobla el codo o la rodilla para que la pata llegue justo ahí.
func _estirar(h: Array, hasta: Vector3) -> void:
	var arriba := _huesos.get_bone_global_pose(h[0])
	var medio := _huesos.get_bone_global_pose(h[1])
	var punta := _huesos.get_bone_global_pose(h[2])
	hasta = punta.origin.lerp(hasta, _peso)
	var a := medio.origin - arriba.origin
	var b := punta.origin - medio.origin
	var d := hasta - arriba.origin
	var largo := clampf(d.length(), absf(a.length() - b.length()) + 0.05, (a.length() + b.length()) * 0.998)
	d = d.normalized()
	var dobla := a.slide(d)
	if dobla.length() < 0.001:
		dobla = Vector3.UP.slide(d)
	var x := (a.length_squared() + largo * largo - b.length_squared()) / (2.0 * largo)
	var codo := d * x + dobla.normalized() * sqrt(maxf(a.length_squared() - x * x, 0.0))
	var gira := Quaternion(a.normalized(), codo.normalized())
	var gira_b := Quaternion(b.normalized(), (d * largo - codo).normalized())
	var padre := _huesos.get_bone_global_pose(_huesos.get_bone_parent(h[0])).basis.get_rotation_quaternion()
	var q := gira * arriba.basis.get_rotation_quaternion()
	var q_b := gira_b * medio.basis.get_rotation_quaternion()
	_huesos.set_bone_pose_rotation(h[0], padre.inverse() * q)
	_huesos.set_bone_pose_rotation(h[1], q.inverse() * q_b)
	_huesos.set_bone_pose_rotation(h[2], q_b.inverse() * punta.basis.get_rotation_quaternion())
