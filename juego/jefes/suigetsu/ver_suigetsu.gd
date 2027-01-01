extends Node3D
## Para mirar a los dos peces de Suigetsu, con F6. Uno flota sobre el agua y el otro, abajo, parece su reflejo.
## 1: abre las agallas (el aviso rojo). 2: una vuelta con los velos. 3: el abanico de Sui. 4: nada o flota.
## 5: cambian de lado, como al pasar de fase.
## No pelea: es solo el modelo.

const AGUA := Color(0.030, 0.085, 0.200, 0.42)
const NOCHE := Color("101a33")
const LUZ_NOCHE := Color(0.84, 0.88, 0.98)
const FUERZA_NOCHE := 0.50
const FUERZA_LUNA := 0.42
## Cuánto se hunden para cambiar de lado, y en cuánto tiempo.
const HONDO := 22.0
const SE_HUNDE := 1.3
const SUBE := 1.6

var arriba: ModeloSuigetsu
var abajo: ModeloSuigetsu
var _cambiando := false

@onready var getsu: ModeloSuigetsu = $Getsu
@onready var sui: ModeloSuigetsu = $Sui


func _ready() -> void:
	_poner(getsu, sui)
	_de_noche()


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if not tecla.pressed or tecla.echo:
		return
	match tecla.physical_keycode:
		KEY_1:
			_los_dos("agallas")
		KEY_2:
			_los_dos("giro")
		KEY_3:
			sui.hacer("abanico")
		KEY_4:
			for pez: ModeloSuigetsu in [getsu, sui]:
				pez.nadando = not pez.nadando
		KEY_5:
			cambiar()


## El de arriba se hunde, y sube el otro.
func cambiar() -> void:
	if _cambiando:
		return
	_cambiando = true
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	for pez: ModeloSuigetsu in [arriba, abajo]:
		t.parallel().tween_property(pez, "position:y", -HONDO, SE_HUNDE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: _poner(abajo, arriba))
	t.tween_property(arriba, "position:y", 0.0, SUBE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(abajo, "position:y", 0.0, SUBE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: _cambiando = false)


func _los_dos(que: String) -> void:
	arriba.hacer(que)
	abajo.hacer(que)


func _poner(de_arriba: ModeloSuigetsu, de_abajo: ModeloSuigetsu) -> void:
	arriba = de_arriba
	abajo = de_abajo
	arriba.scale = Vector3.ONE
	abajo.scale = Vector3(1, -1, 1)


## La pecera vacía, pero de noche y con el piso de agua quieta: se ve lo que hay abajo.
func _de_noche() -> void:
	$Terrario/Afuera.visible = false
	var agua := StandardMaterial3D.new()
	agua.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.albedo_color = AGUA
	($Terrario/Modelo/Piso as CSGBox3D).material = agua
	var ambiente: WorldEnvironment = $Terrario/Ambiente
	ambiente.environment = ambiente.environment.duplicate()
	ambiente.environment.background_color = NOCHE
	ambiente.environment.ambient_light_color = LUZ_NOCHE
	ambiente.environment.ambient_light_energy = FUERZA_NOCHE
	$Terrario/Sol.light_energy = FUERZA_LUNA
	$Terrario/Sol.global_rotate(Vector3.UP, PI)  # la luna los alumbra de frente
