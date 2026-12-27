class_name Despedida
extends Node
## La escena de cuando cae un jefe: la cámara lo muestra morir a su manera, después sale y se ve el terrario desde
## la pieza, con el cartel, y al final vuelve con la araña. La arranca pelea.gd, solo jugando.
##
## Cómo muere cada uno está en su carpeta (muerte_sapo.gd, muerte_mantis.gd, muerte_escorpion.gd). El jefe la deja en
## "adios", y tiene que tener:
##   lista            ya se vio lo importante: la cámara puede salir
##   mira()           el punto del mundo que hay que mirar
##   frente()         desde qué lado conviene mirarlo (un vector acostado, del jefe hacia la cámara)
##   LEJOS y ALTO     a qué distancia y a qué altura va la cámara
##   desde_afuera()   opcional: la cámara está saliendo
##   toma()           opcional: dónde va la cámara ahora, o null para la de siempre. Con "corta" en true, pasa de una
##   salida() y sale_mirando()   opcional: en vez de salir de a poco, corta a ese lugar de afuera y de ahí se aleja
##   volvio()         opcional: la cámara ya no lo mira más, porque terminó o porque la saltearon
## Se puede saltear: la muerte sigue sola, y la cámara y el control vuelven enseguida.

signal afuera      # es el momento del cartel
signal termino     # la araña vuelve a ser del jugador

## Los tiempos, en segundos: lo que tarda en salir, lo que se queda afuera, lo que tarda en volver, y en cuánto vuelve si la saltean.
const SALE := 3.4
const QUEDA := 3.6
const VUELVE := 1.6
const SALTEA := 0.5
## Si algo sale mal, igual sale después de esto.
const ESPERA_MAX := 26.0
## Desde cuándo se puede saltear: la que venía apretando botones no la pierde.
const SALTEA_DESDE := 0.8
## Si para mostrar al jefe hay que dar más vuelta que esto alrededor de él (en grados), corta en vez de ir de a poco.
const CORTA := 70.0
const CIERRA_JEFE := 0.55
const CIERRA_AFUERA := 0.70
## Se va acercando muy despacio al jefe: qué parte de la distancia, y en cuántos segundos.
const ACERCA := 0.16
const ACERCA_DURA := 9.0
## Los lados que prueba, en grados desde el frente: se queda con el primero que no tenga nada adelante.
const LADOS: Array[float] = [28.0, -28.0, 60.0, -60.0, 95.0, -95.0, 140.0, -140.0]

enum Paso { MUERE, SALE, AFUERA, VUELVE }

var jefe: Node3D
var arana: Arana
## Dónde queda la cámara afuera, y qué mira.
var desde := Vector3.ZERO
var mirando := Vector3.ZERO
var paso := Paso.MUERE
var _t := 0.0
var _en_paso := 0.0
var _camara: CamaraArana
var _lado := Vector3.ZERO
var _mira := Vector3.ZERO
var _sale_de := Vector3.ZERO     # desde dónde y mirando a qué empieza a salir
var _sale_mirando := Vector3.ZERO
var _escondidas: Array[Node] = []
var _aviso: Label


func _ready() -> void:
	_camara = get_viewport().get_camera_3d() as CamaraArana
	_sujetar()
	_avisar()
	for capa: Node in [get_parent().get_node_or_null("Textos"), arana.get_node_or_null("Pantalla")]:
		if capa and capa.visible:
			capa.hide()
			_escondidas.append(capa)


func _avisar() -> void:
	_aviso = aviso(self)


## Abajo en el rincón, chico: con qué se saltea. También lo usa la entrada de un jefe.
static func aviso(en: Node) -> Label:
	var capa := CanvasLayer.new()
	var cartelito := Label.new()
	cartelito.text = "Enter%s: saltear" % ("" if Input.get_connected_joypads().is_empty() else " o Vista")
	cartelito.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	cartelito.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cartelito.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cartelito.add_theme_font_override("font", Trazo.LETRA)
	cartelito.add_theme_font_size_override("font_size", 18)
	cartelito.add_theme_color_override("font_color", Trazo.PAPEL)
	cartelito.add_theme_color_override("font_outline_color", Trazo.TINTA)
	cartelito.add_theme_constant_override("outline_size", 6)
	cartelito.modulate.a = 0.0
	capa.add_child(cartelito)
	en.add_child(capa)
	cartelito.create_tween().tween_property(cartelito, "modulate:a", 0.75, 0.6).set_delay(SALTEA_DESDE)
	return cartelito


static func saltea(evento: InputEvent) -> bool:
	return evento is InputEventKey and evento.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] \
			or evento is InputEventJoypadButton and evento.button_index == JOY_BUTTON_BACK


## La araña queda quieta y a salvo: no se maneja, y nada de lo que quedó en el aire la mata.
func _sujetar() -> void:
	arana.controlada = false
	arana.direccion = Vector2.ZERO
	arana.corriendo = false
	arana.vida.veneno = 0.0
	arana.vida.inmortal = true
	arana.katana.apretado = false
	if arana.katana.cargando:
		arana.katana.cancelar()
	arana.desvio.bajar()
	if arana.pegada:
		arana.soltarse()


func _soltar() -> void:
	arana.controlada = true
	arana.actualizar_inmortal()


func _unhandled_input(evento: InputEvent) -> void:
	if paso == Paso.VUELVE or _t < SALTEA_DESDE or not evento.is_pressed() or evento.is_echo():
		return
	if saltea(evento):
		get_viewport().set_input_as_handled()
		_volver(SALTEA)


func _physics_process(delta: float) -> void:
	_t += delta
	_en_paso += delta
	if paso != Paso.VUELVE:
		var d := jefe.global_position - arana.global_position
		if Vector2(d.x, d.z).length() > 1.0:
			arana.mirar_hacia(Vector2(d.x, d.z))
	var adios: Node = jefe.adios
	match paso:
		Paso.MUERE:
			if adios and adios.lista or _t > ESPERA_MAX:
				_cambiar(Paso.SALE)
				_sale_de = _del_jefe().origin
				_sale_mirando = _mira if _lado != Vector3.ZERO else jefe.global_position
				if adios and adios.has_method("desde_afuera"):
					adios.desde_afuera()
				if adios and adios.has_method("salida") and _camara:
					_sale_de = adios.salida().origin
					_sale_mirando = adios.sale_mirando()
					_camara.filmar(_saliendo(0.0), CIERRA_JEFE)
					_camara.cortar_a_la_toma()
		Paso.SALE:
			if _en_paso >= SALE:
				_cambiar(Paso.AFUERA)
				_mostrar_textos()
				afuera.emit()
		Paso.AFUERA:
			if _en_paso >= QUEDA:
				_volver(VUELVE)
		Paso.VUELVE:
			if _en_paso >= SALTEA:
				termino.emit()
				queue_free()


func _cambiar(cual: Paso) -> void:
	paso = cual
	_en_paso = 0.0


func _volver(tarda: float) -> void:
	if paso != Paso.AFUERA:
		_mostrar_textos()
		afuera.emit()
	_cambiar(Paso.VUELVE)
	if jefe.adios and jefe.adios.has_method("volvio"):
		jefe.adios.volvio()
	if _camara:
		_camara.dejar_de_filmar(tarda)
	_soltar()


func _mostrar_textos() -> void:
	_aviso.hide()
	for capa in _escondidas:
		capa.show()
	_escondidas.clear()


func _process(delta: float) -> void:
	if not _camara or paso == Paso.VUELVE:
		return
	var adios: Node = jefe.adios
	if paso == Paso.MUERE:
		var toma: Variant = adios.toma() if adios and adios.has_method("toma") else null
		if toma != null:
			_camara.filmar(toma, CIERRA_JEFE)
			if adios.corta:
				adios.corta = false
				_camara.cortar_a_la_toma()
		elif adios:  # si cayó en el aire, recién cuando toca el piso
			var recien := _lado == Vector3.ZERO
			_seguir(delta, adios)
			var estaba := (_camara.global_position - _mira) * Vector3(1, 0, 1)
			_camara.filmar(_del_jefe(), CIERRA_JEFE)
			if recien and rad_to_deg(estaba.angle_to(_lado)) > CORTA:
				_camara.cortar_a_la_toma()
		return
	var s := smoothstep(0.0, 1.0, _en_paso / SALE) if paso == Paso.SALE else 1.0
	var va := _saliendo(s)
	if paso == Paso.AFUERA:  # no se queda clavada: se sigue alejando apenas
		va.origin += (desde - mirando).normalized() * _en_paso * 0.6
	_camara.filmar(va, lerpf(CIERRA_JEFE, CIERRA_AFUERA, s))


## Sale dando la vuelta alrededor de lo que mira, sin perderlo de vista: primero gira y sube, y se aleja cada vez más rápido.
func _saliendo(s: float) -> Transform3D:
	var a := _sale_de - _sale_mirando
	var b := desde - mirando
	var giro := lerp_angle(atan2(a.x, a.z), atan2(b.x, b.z), smoothstep(0.0, 0.9, s))
	var radio_a := maxf(Vector2(a.x, a.z).length(), 1.0)
	var radio := radio_a * pow(Vector2(b.x, b.z).length() / radio_a, s)
	var mira_a := _sale_mirando.lerp(mirando, s)
	var p := mira_a + Vector3(sin(giro) * radio, lerpf(a.y, b.y, sqrt(s)), cos(giro) * radio)
	return Transform3D(Basis.IDENTITY, p).looking_at(mira_a)


func _seguir(delta: float, adios: Node) -> void:
	var punto: Vector3 = adios.mira()
	if _lado == Vector3.ZERO:
		_mira = punto
		_lado = _elegir_lado(punto, adios)
	_mira = _mira.lerp(punto, 1.0 - exp(-3.0 * delta))


func _del_jefe() -> Transform3D:
	var adios: Node = jefe.adios
	if not adios or _lado == Vector3.ZERO:
		return _camara.global_transform if _camara else Transform3D.IDENTITY
	var lejos: float = adios.LEJOS * (1.0 - ACERCA * smoothstep(0.0, ACERCA_DURA, _t))
	return Transform3D(Basis.IDENTITY, _lugar(_mira, _lado, lejos, adios.ALTO)).looking_at(_mira)


## Adentro de las paredes, así no se ve ninguna de atrás.
func _lugar(punto: Vector3, lado: Vector3, lejos: float, alto: float) -> Vector3:
	var p := punto + lado * lejos + Vector3.UP * alto
	var zona := Terrario.INTERIOR.grow(-0.6)
	var centro := get_tree().get_first_node_in_group("terrario") as Node3D
	var o := centro.global_position if centro else Vector3.ZERO
	return (p - o).clamp(zona.position, zona.end) + o


func _elegir_lado(punto: Vector3, adios: Node) -> Vector3:
	var frente: Vector3 = adios.frente()
	var mejor := frente
	var mas := -1.0
	for g in LADOS:
		var lado := frente.rotated(Vector3.UP, deg_to_rad(g))
		var p := _lugar(punto, lado, adios.LEJOS, adios.ALTO)
		var q := PhysicsRayQueryParameters3D.create(p, punto, 1 | 8 | 16)
		q.exclude = [arana.get_rid()] + ([jefe.get_rid()] if jefe is CollisionObject3D else [])
		var tapa := jefe.get_world_3d().direct_space_state.intersect_ray(q)
		var libre: float = Vector2(p.x - punto.x, p.z - punto.z).length() / adios.LEJOS - (1.0 if tapa else 0.0)
		if libre > 0.92:
			return lado
		if libre > mas:
			mas = libre
			mejor = lado
	return mejor
