extends StaticBody3D
## La mesita del terrario donde queda el sombrero del escorpión después de vencerlo. Cerca de ella, con
## "usar" (T, o la cruceta para abajo) la araña se lo pone o lo deja. Sin la victoria, no está.

## Hasta dónde se llega, desde el centro de la mesita.
const ALCANCE := 4.2
const MODELO := preload("res://trofeos/mesita.glb")
## Dónde calza el sombrero en el soporte.
const SOPORTE := Vector3(0, 1.44, 0)
const TAMANO := 0.80
const VUELO := 0.32

var _sombrero: Node3D
var _cartel := Label3D.new()
var _volando := false


func _ready() -> void:
	if not Progreso.vencido("escorpion"):
		queue_free()
		return
	var modelo: Node3D = MODELO.instantiate()
	EstiloMundo.vestir(modelo)
	add_child(modelo)
	_sombrero = SombreroArana.suelto()
	_sombrero.transform = _apoyado()
	_sombrero.visible = not Progreso.sombrero_puesto()
	add_child(_sombrero)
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
	var arana := _cerca()
	_cartel.visible = arana != null and not _volando
	if _cartel.visible:
		var tecla := Ajustes.nombre_control(Ajustes.control("usar", arana.con_mando()))
		_cartel.text = "%s: %s" % [tecla, "dejar el sombrero" if arana.sombrero else "ponerte el sombrero"]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("usar"):
		usar()


## Se lo pone o lo deja, si está al lado. Devuelve si pudo.
func usar() -> bool:
	var arana := _cerca()
	if not arana or _volando:
		return false
	_volando = true
	var poner := arana.sombrero == null
	var suyo: Transform3D = arana.lugar_sombrero()
	var mio := global_transform * _apoyado()
	Sonidos.tocar(self, "dash", -4.0, 1.4)
	if not poner:
		arana.llevar_sombrero(false)
	_sombrero.show()
	# va en arco de la mesita a la cabeza, o al revés, siguiendo a la araña si se mueve
	var t := create_tween()
	t.tween_method(func(q: float) -> void:
		if is_instance_valid(arana):
			suyo = arana.lugar_sombrero()
		_sombrero.global_transform = mio.interpolate_with(suyo, q if poner else 1.0 - q)
		_sombrero.global_position.y += sin(q * PI) * 0.8, 0.0, 1.0, VUELO)
	t.tween_callback(func() -> void:
		_volando = false
		_sombrero.visible = not poner
		_sombrero.transform = _apoyado()
		Sonidos.tocar(self, "tela_pega", -3.0, 0.8)
		if poner and is_instance_valid(arana):
			arana.llevar_sombrero(true))
	Progreso.poner_sombrero(poner)
	return true


func _apoyado() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.10) * Basis.from_scale(Vector3.ONE * TAMANO), SOPORTE)


func _cerca() -> Arana:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if arana and arana.global_position.distance_to(global_position) < ALCANCE:
		return arana
	return null
