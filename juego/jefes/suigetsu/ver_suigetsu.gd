extends Node3D
## Para mirar a los dos peces de Suigetsu en su pecera, por su portal de la cueva o con F6.
## Uno flota y el otro, abajo, parece su reflejo. Cada tanto se hunde, y entonces en los vidrios se ve al contrario donde anda
## él; da vueltas alrededor de la hoja del medio, salta por encima de la araña y vuelve a salir: es una muestra de cómo va a moverse, todavía no pelea ni hace daño.
## 1: abre las agallas (el aviso rojo). 2: una vuelta con los velos. 3: el abanico de Sui.
## 4: pasa enseguida a lo que sigue: se hunde, salta o sale. 5: cambian de lado, como al pasar de fase.

const TECLAS := "1 agallas    2 vuelta    3 abanico    4 hundirse y saltar    5 cambiar de lado"
## Cuánto se hunden para cambiar de lado, y en cuánto tiempo.
const HONDO := 17.0
const SE_HUNDE := 1.3
const SUBE := 1.6
## Cuánto flota y cuánto nada antes de lo que sigue, y cuántos saltos da antes de salir.
const FLOTA := 8.0
const NADA := 5.0
const SALTOS := 2
## El reflejo de abajo se aplasta contra el agua cuando el de arriba la atraviesa.
const SE_ROMPE := 0.35

var arriba: ModeloSuigetsu
var abajo: ModeloSuigetsu
var _cambiando := false
var _espera := FLOTA
var _saltos := 0

@onready var getsu: ModeloSuigetsu = $Getsu
@onready var sui: ModeloSuigetsu = $Sui
@onready var arena: ArenaSuigetsu = $Terrario
@onready var nado: NadoSuigetsu = $Nado


func _ready() -> void:
	_poner(getsu, sui)
	nado.entro_al_agua.connect(func(_donde: Vector3) -> void: _romper_reflejo())
	nado.termino.connect(_al_terminar)
	_mostrar_teclas()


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
			if not nado.ocupado():
				_seguir()
		KEY_5:
			cambiar()


func _physics_process(delta: float) -> void:
	if _cambiando or nado.ocupado() or not nado.estado in [NadoSuigetsu.Estado.FLOTA, NadoSuigetsu.Estado.NADA]:
		return
	_espera -= delta
	if _espera <= 0.0:
		_seguir()


## Lo que sigue: del agua quieta al fondo, del fondo al salto, y después de unos saltos, otra vez arriba.
func _seguir() -> void:
	if _cambiando:
		return
	match nado.estado:
		NadoSuigetsu.Estado.FLOTA:
			_saltos = 0
			nado.hundirse()
		NadoSuigetsu.Estado.NADA:
			if _saltos < SALTOS:
				_saltos += 1
				nado.saltar($Arana.position)
			else:
				nado.subir()


func _al_terminar(que: NadoSuigetsu.Estado) -> void:
	_espera = NADA
	if que == NadoSuigetsu.Estado.SUBE:
		_espera = FLOTA
		arena.reflejo.soltar()
		_abajo_del_agua(0.02)
		create_tween().tween_property(abajo, "scale:y", -1.0, SE_ROMPE)


func _romper_reflejo() -> void:
	if arena.reflejo.contrario:
		return
	var t := create_tween()
	t.tween_property(abajo, "scale:y", -0.02, SE_ROMPE)
	t.tween_callback(func() -> void:  # del agua pasa a los vidrios
		abajo.scale = Vector3.ONE
		abajo.nadando = true
		arena.reflejo.seguir(arriba, abajo))


## El contrario, cabeza abajo justo donde flota el otro. alto: de 0 a 1, cuánto se ve.
func _abajo_del_agua(alto: float) -> void:
	abajo.nadando = false
	abajo.visible = true
	abajo.transform = Transform3D(Basis.from_scale(Vector3(1, -alto, 1)), NadoSuigetsu.en_la_vuelta(NadoSuigetsu.FONDO))


## El de arriba se hunde, y sube el otro. Solo mientras flota.
func cambiar() -> void:
	if _cambiando or nado.estado != NadoSuigetsu.Estado.FLOTA or not is_equal_approx(abajo.scale.y, -1.0):
		return
	_cambiando = true
	nado.pez = null
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(arriba, "position:y", -HONDO, SE_HUNDE).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(abajo, "scale:y", -0.02, SE_HUNDE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_poner(abajo, arriba)
		nado.pez = null
		arriba.position.y = -HONDO
		abajo.scale.y = -0.02)
	t.tween_property(arriba, "position:y", 0.0, SUBE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(abajo, "scale:y", -1.0, SUBE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		nado.empezar(arriba)
		_espera = FLOTA
		_cambiando = false)


func _los_dos(que: String) -> void:
	arriba.hacer(que)
	abajo.hacer(que)


func _poner(de_arriba: ModeloSuigetsu, de_abajo: ModeloSuigetsu) -> void:
	arriba = de_arriba
	abajo = de_abajo
	arriba.scale = Vector3.ONE
	_abajo_del_agua(1.0)
	nado.empezar(arriba)
	arena.pez = arriba


## Abajo, qué hace cada tecla. Es solo para mirar el modelo: en la pelea no va ningún texto.
func _mostrar_teclas() -> void:
	var letras := Label.new()
	letras.text = TECLAS
	letras.add_theme_font_override("font", Trazo.LETRA)
	letras.add_theme_font_size_override("font_size", 20)
	letras.add_theme_color_override("font_color", Trazo.PAPEL)
	letras.add_theme_color_override("font_outline_color", Trazo.TINTA)
	letras.add_theme_constant_override("outline_size", 6)
	letras.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	letras.grow_horizontal = Control.GROW_DIRECTION_BOTH
	letras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var capa := CanvasLayer.new()
	capa.name = "Teclas"
	capa.add_child(letras)
	add_child(capa)
