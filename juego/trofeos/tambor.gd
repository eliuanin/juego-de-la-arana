class_name TamborArana
extends BoneAttachment3D
## El tambor del sapo, atado a la cola de la araña. Va con el hueso del abdomen.
## El modelo sale de terrario/fuentes/trofeos/tambor.py.

const MODELO := preload("res://trofeos/tambor.glb")
## Dónde va, con los ejes de la araña: el parche mira para atrás y arriba. Las sogas están hechas para este
## lugar: si cambia, cambiar también LUGAR, ESCALA y ATRAS en tambor.py.
const ESCALA := 0.92
const LUGAR := Vector3(0.0, 1.09, -1.30)
const ATRAS := 0.80


## Lo que hace mientras se junta el coletazo: el símbolo del parche se enciende, los papeles flotan y en el piso
## tiembla un charco. Al pegar, el parche se hincha y el charco se abre y se borra.
const CHARCO_TAMANO := 2.0
const CHARCO_ABRE := 3.6
const CHARCO_BORRA := 0.45
const LATIDO := 0.13
const APAGADO := Color("06050a")
const ENCENDIDO := Color(0.20, 0.86, 0.86)

## Quién lo lleva. Sin nadie, es solo el modelo.
var arana: Arana
var _malla: MeshInstance3D
var _simbolo := StandardMaterial3D.new()
var _charco := AguaTambor.pieza("charco")
var _junta := 0.0            # de 0 a 1, cuánto lleva juntado
var _desde_golpe := 99.0
var _fuerte := 1.0
var _t := 0.0


static func lugar() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -ATRAS) * Basis.from_scale(Vector3.ONE * ESCALA), LUGAR)


## Uno suelto, con sus colores. Las sogas que rodean la cola se ven solo cuando está puesto.
static func suelto(con_correas := false) -> Node3D:
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	if not con_correas:
		modelo.get_node("correas").free()
	return modelo


## Se lo ata a la araña de este esqueleto.
static func poner(esqueleto: Skeleton3D) -> TamborArana:
	var t := TamborArana.new()
	t.name = "Tambor"
	t.bone_name = "abdomen"
	esqueleto.add_child(t)
	var modelo := suelto(true)
	modelo.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone("abdomen")).affine_inverse() * lugar()
	t.add_child(modelo)
	t._malla = modelo.get_node("tambor")
	t._encender()
	return t


func _ready() -> void:
	_charco.top_level = true
	_charco.hide()
	add_child(_charco, false, Node.INTERNAL_MODE_BACK)


## El símbolo tiene su propio color, para que no se enciendan todos los negros del terrario.
func _encender() -> void:
	_simbolo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_simbolo.cull_mode = BaseMaterial3D.CULL_DISABLED
	_simbolo.albedo_color = APAGADO
	for i in _malla.mesh.get_surface_count():
		if _malla.mesh.surface_get_material(i).resource_name == "negro":
			_malla.set_surface_override_material(i, _simbolo)


## Un golpe contra el piso (0, 1 y 2: los tres del coletazo).
func golpear(cual: int) -> void:
	_desde_golpe = 0.0
	_fuerte = [1.0, 0.75, 0.9][cual]


func _process(delta: float) -> void:
	if not is_instance_valid(arana) or not arana.katana:
		return
	_t += delta
	_desde_golpe += delta
	var k := arana.katana
	var armado := k.golpe == KatanaArana.RETUMBO and (k.cargando or _desde_golpe > 1.0)
	var meta := 1.0 if armado else (k.carga_de_veneno() * 0.7 if k.cargando else 0.0)
	_junta = move_toward(_junta, meta, delta * (4.0 if meta > _junta else 5.0))
	var golpe := exp(-_desde_golpe * 13.0) * _fuerte
	var late := pow(maxf(sin(_t * TAU * 2.2), 0.0), 3.0) * _junta if armado else 0.0
	var flotan := clampf(_junta * (0.85 + 0.15 * sin(_t * 7.0)) + golpe * 0.9, 0.0, 1.0)
	_malla.set_blend_shape_value(_malla.find_blend_shape_by_name("vuelan"), flotan)
	# al pegar, el parche se hunde y rebota; armado, late despacio
	_malla.set_blend_shape_value(_malla.find_blend_shape_by_name("late"), late * 0.6 + golpe * 1.4 * cos(_desde_golpe * 55.0))
	_malla.scale = Vector3(1.0 + golpe * LATIDO + late * 0.03, 1.0 - golpe * LATIDO * 1.3 + late * 0.03, 1.0 + golpe * LATIDO + late * 0.03)
	_simbolo.albedo_color = APAGADO.lerp(ENCENDIDO, clampf(_junta * (0.8 + 0.2 * late) + golpe, 0.0, 1.0)).lerp(Color.WHITE, clampf(golpe * 0.7 + late * 0.25, 0.0, 1.0))
	_dibujar_charco()


func _dibujar_charco() -> void:
	var abre := clampf(_desde_golpe / CHARCO_BORRA, 0.0, 1.0)
	var tamano := CHARCO_TAMANO * lerpf(0.35, 1.0, smoothstep(0.0, 1.0, _junta))
	var alfa := 0.85 * smoothstep(0.0, 0.4, _junta)
	if abre < 1.0:
		tamano = lerpf(CHARCO_TAMANO, CHARCO_ABRE, 1.0 - pow(1.0 - abre, 3.0))
		alfa = 0.85 * (1.0 - abre * abre)
	_charco.visible = alfa > 0.01 and not arana.en_aire
	if not _charco.visible:
		return
	_charco.global_transform = Transform3D(Basis(Vector3.UP, _t * 1.8).scaled(Vector3(tamano, 1.0, tamano)), arana.global_position + Vector3.UP * 0.10)
	AguaTambor.aclarar(_charco, alfa)
