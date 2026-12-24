class_name SoporteTrofeo
extends StaticBody3D
## Un mueble del terrario donde queda algo que dejó un jefe. Cerca, con "usar" (T, o la cruceta para abajo) la
## araña se lo pone o lo deja. Sin la victoria, no está. Se lleva una cosa por vez: si se pone otra, esta
## vuelve sola a su lugar. Cada mueble (mesita.gd, pedestal.gd) dice qué jefe, qué cosa y dónde va.

## Hasta dónde se llega, desde el centro del mueble.
const ALCANCE := 4.2
const VUELO := 0.32

var _objeto: Node3D
var _cartel := Label3D.new()
var _volando := false


# ---- lo que dice cada mueble

func _jefe() -> String:
	return ""


func _nombre() -> String:
	return ""


func _modelo() -> Node3D:
	return null


func _suelto() -> Node3D:
	return null


## Dónde apoya la cosa, con los ejes del mueble.
func _apoyado() -> Transform3D:
	return Transform3D.IDENTITY


func _puesto(_arana: Arana) -> bool:
	return false


func _lugar_puesto(_arana: Arana) -> Transform3D:
	return Transform3D.IDENTITY


func _llevar(_arana: Arana, _si: bool) -> void:
	pass


func _guardar(_si: bool) -> void:
	pass


# ----

func _ready() -> void:
	if not Progreso.vencido(_jefe()):
		queue_free()
		set_process(false)  # se va recién al final del cuadro, y todavía no tiene nada armado
		return
	var modelo := _modelo()
	EstiloMundo.vestir(modelo)
	add_child(modelo)
	_objeto = _suelto()
	_objeto.transform = _apoyado()
	add_child(_objeto)
	var arana := _arana()
	_objeto.visible = not (arana and _puesto(arana))
	_cartel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cartel.font = Trazo.LETRA
	_cartel.font_size = 64
	_cartel.outline_size = 20
	_cartel.modulate = Trazo.PAPEL
	_cartel.outline_modulate = Trazo.TINTA
	_cartel.pixel_size = 0.005
	_cartel.position.y = 2.75
	_cartel.hide()
	add_child(_cartel)


func _process(_delta: float) -> void:
	var arana := _arana()
	if arana and not _volando:
		if _puesto(arana):
			_objeto.hide()
		elif not _objeto.visible:  # se puso otra cosa: esta vuelve
			_volar(arana, false)
	_cartel.visible = arana != null and _cerca(arana) and not _volando
	if _cartel.visible:
		var tecla := Ajustes.nombre_control(Ajustes.control("usar", arana.con_mando()))
		_cartel.text = "%s: %s %s" % [tecla, "dejar" if _puesto(arana) else "ponerte", _nombre()]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("usar"):
		usar()


## Se lo pone o lo deja, si está al lado. Devuelve si pudo.
func usar() -> bool:
	var arana := _arana()
	if not arana or not _cerca(arana) or _volando:
		return false
	var poner := not _puesto(arana)
	_guardar(poner)
	if not poner:
		_llevar(arana, false)
	_volar(arana, poner)
	return true


## Va en arco del mueble a la araña, o al revés, siguiéndola si se mueve.
func _volar(arana: Arana, poner: bool) -> void:
	_volando = true
	var suyo := _lugar_puesto(arana)
	var mio := global_transform * _apoyado()
	Sonidos.tocar(self, "dash", -4.0, 1.4)
	_objeto.show()
	var t := create_tween()
	t.tween_method(func(q: float) -> void:
		if is_instance_valid(arana):
			suyo = _lugar_puesto(arana)
		_objeto.global_transform = mio.interpolate_with(suyo, q if poner else 1.0 - q)
		_objeto.global_position.y += sin(q * PI) * 0.8, 0.0, 1.0, VUELO)
	t.tween_callback(func() -> void:
		_volando = false
		_objeto.visible = not poner
		_objeto.transform = _apoyado()
		Sonidos.tocar(self, "tela_pega", -3.0, 0.8)
		if poner and is_instance_valid(arana):
			_llevar(arana, true))


func _arana() -> Arana:
	return get_tree().get_first_node_in_group("aranas") as Arana


func _cerca(arana: Arana) -> bool:
	return arana.global_position.distance_to(global_position) < ALCANCE
