class_name Arena
extends Terrario
## Escenario de pelea hecho con formas básicas. Las paredes, rocas y salientes son las de la escena:
## se mueven y se agrandan desde el editor. Si cambia el tamaño, cambiar también "interior".
##
## Para subir: telaraña a la pared, por encima de un saliente, y la araña cae parada arriba.
## Las cajas son los choques. Si una tiene un modelo colgado, la caja no se dibuja (layers = 0) y se ve el modelo.
## Los salientes, la rama y la cueva están solo en la capa 1: frenan a la araña y no al escorpión.

## Desde cuánto por debajo de un saliente la araña cuenta como parada arriba.
const TOLERANCIA := 0.6
## Cuánto antes de tapar a la araña se esconden la rama y la lámpara.
const MARGEN_VISTA := 1.2

## Lo que cuelga en lo alto y puede tapar la vista: se esconde y deja la sombra.
@export var altas: Array[StringName] = [&"Rama", &"BarraLampara", &"Lampara"]

## Lo macizo que llega al piso y se trepa: se esconde solo si tapa a la araña, nunca porque tape al jefe
## fijado. Si no, desaparecería justo cuando la araña se cubre detrás.
@export var macizas: Array[StringName] = []

var _sombras := {}


func _ready() -> void:
	add_to_group("terrario")
	for parte: String in ["Modelo", "Decorado", "Afuera"]:
		if has_node(parte):
			EstiloMundo.vestir(get_node(parte))
	if has_node("Afuera"):
		for malla: MeshInstance3D in $Afuera.find_children("*", "MeshInstance3D", true, false):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for nombre in altas + macizas:
		_sombras[nombre] = (modelo.get_node(NodePath(nombre)) as CSGShape3D).cast_shadow
	if OS.has_feature("web"):
		_aliviar()


## En el navegador cada luz vuelve a dibujar todo lo que alumbra: la de la lámpara es decorado y se
## apaga, y la sombra del sol se calcula una sola vez y cubre solo la zona de la pelea.
func _aliviar() -> void:
	var lampara := get_node_or_null("LuzLampara") as Light3D
	if lampara:
		lampara.visible = false
	var sol := get_node_or_null("Sol") as DirectionalLight3D
	if sol:  # una sola pasada de sombra (las divisiones dibujan todo otra vez) y solo cerca de la pelea
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sol.directional_shadow_max_distance = 35.0


## Esconde lo que queda entre la cámara y la pelea. El choque sigue estando.
## También en la vista de lejos (C): acá las paredes son macizas.
func despejar_vista(camara: Vector3, _activo := true) -> void:
	var p := camara - global_position
	_despejar("Fondo", p.z < INTERIOR.position.z, camara)
	_despejar("Frente", p.z > INTERIOR.end.z, camara)
	_despejar("Izquierda", p.x < INTERIOR.position.x, camara)
	_despejar("Derecha", p.x > INTERIOR.end.x, camara)
	_despejar_lo_alto(camara)
	var tapa := modelo.get_node_or_null("Tapa") as Node3D
	if tapa:  # mirando desde arriba del terrario, el tejido no molesta
		tapa.visible = p.y < INTERIOR.end.y


## Los salientes se esconden solo si la araña está más abajo: nunca queda parada en el aire.
func _despejar(lado: String, tapa: bool, camara: Vector3) -> void:
	modelo.get_node("Pared" + lado).visible = not tapa
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	for s: CSGBox3D in modelo.get_node("Salientes" + lado).get_children():
		var arriba := s.global_position.y + s.size.y / 2.0
		var sobre: bool = arana and arana.global_position.y > arriba - TOLERANCIA
		s.visible = sobre or not (tapa or (is_instance_valid(fijado) and arana and _en_el_medio(s, camara, arana)))


## Con la cámara fijada no se puede girar para destapar: lo que se mete en el medio se esconde.
func _en_el_medio(s: CSGBox3D, camara: Vector3, arana: Node3D) -> bool:
	var caja := s.get_aabb()
	var desde := s.to_local(camara)
	return caja.grow(MARGEN_VISTA).intersects_segment(desde, s.to_local(arana.global_position + Vector3.UP)) != null \
		or caja.intersects_segment(desde, s.to_local(fijado.global_position + Vector3.UP)) != null


## Las piezas altas dejan de verse si se meten entre la cámara y la araña, o el jefe fijado.
## La sombra queda.
func _despejar_lo_alto(camara: Vector3) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	for nombre in altas + macizas:
		var pieza: CSGShape3D = modelo.get_node(NodePath(nombre))
		var tapa := false
		if arana:
			var caja := pieza.get_aabb()
			var pies := pieza.to_local(arana.global_position)
			# parada arriba de la rama no la esconde
			if pies.y < caja.end.y - TOLERANCIA:
				var cuerpo := pieza.to_local(arana.global_position + Vector3.UP)
				# trepada a la pieza está adentro del margen: ahí cuenta solo si de verdad la tapa
				var margen := 0.0 if caja.grow(MARGEN_VISTA + Arana.RADIO).has_point(cuerpo) else MARGEN_VISTA
				tapa = caja.grow(margen).intersects_segment(pieza.to_local(camara), cuerpo) != null
				if not tapa and is_instance_valid(fijado) and not nombre in macizas:
					tapa = caja.intersects_segment(pieza.to_local(camara), pieza.to_local(fijado.global_position + Vector3.UP)) != null
		pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if tapa else _sombras[pieza.name]
		for vista: GeometryInstance3D in pieza.find_children("*", "MeshInstance3D", true, false):
			vista.cast_shadow = pieza.cast_shadow
