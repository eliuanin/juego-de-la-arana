extends Node3D
## Una pelea contra un jefe: muestra la vida del jefe (la de la araña la pone ella) y cómo terminó. Ctrl + Shift + R empieza de nuevo; la pausa (Esc o Menú) también tiene Reiniciar.
## Cuando la pelea terminó alcanza con un botón: Enter o, en el mando, la A si la vencieron y Vista si ganó (ahí la A es saltar).

## El jefe: cualquier nodo con una "vida".
@export var jefe: Node3D
@export var nombre := "Escorpión"
## Si el nombre es de alguien ("Antares, el Ronin de la Arena") y no de un bicho ("Sapo"): los carteles
## no le agregan "EL" adelante, y usan solo lo que va antes de una coma si la tiene.
@export var nombre_propio := false
## Con qué nombre se guarda la victoria en Progreso, y qué se gana. Sin trofeo no se guarda; sin premio, el cartel no lo nombra.
@export var trofeo := ""
@export var premio := ""
## La forma de su barra de vida.
@export var barra := BarraJefe.Forma.COLA

## Cuando cae el jefe la cámara sale a mirar el terrario desde afuera: desde dónde, y qué mira.
@export var afuera_desde := Vector3(60, 36, 85)
@export var afuera_mira := Vector3(0, 4, -10)

@onready var arana: Arana = $Arana
@onready var texto: Label = $Textos/Vida

## Con el cartel recién puesto todavía no empieza de nuevo: la que venía apretando botones no lo ve. En segundos.
const ESPERA_OTRA := 1.0
## Si la vencieron, cuánto tarda en verse el cartel, y a qué altura va.
const ESPERA_CARTEL := 1.4
const CARTEL_ARRIBA := 110.0

var cartel := Label.new()
## El jefe muere con su escena (despedida.gd). Solo jugando: en una prueba el cartel sale en el momento.
var con_despedida := false:
	set(si):
		con_despedida = si and "con_despedida" in jefe
		if "con_despedida" in jefe:
			jefe.con_despedida = con_despedida
var despedida: Despedida
var bajada: BajadaArana
var _otra_lista := false
var _barra: BarraJefe
## Se empezó de nuevo: la entrada del jefe ya se vio, va la corta.
static var _de_nuevo := false


func _ready() -> void:
	texto.text = "G: comer una mosca (cura)   Ctrl + Shift + R: empezar de nuevo   Esc o Menú: pausa"
	_letra(texto, 15)
	texto.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	texto.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_to_group("pelea")
	var de_jefe := BarraJefe.new()
	_barra = de_jefe
	de_jefe.vida = jefe.vida
	de_jefe.nombre = nombre
	de_jefe.forma = barra
	$Textos.add_child(de_jefe)
	cartel.set_anchors_preset(Control.PRESET_FULL_RECT)
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cartel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra(cartel, 64)
	cartel.hide()
	$Textos.add_child(cartel)
	var corto := nombre.get_slice(",", 0).strip_edges().to_upper()
	arana.vida.agotada.connect(_terminar.bind(("TE VENCIÓ " if nombre_propio else "TE VENCIÓ EL ") + corto))
	var vencido := ("¡VENCISTE A %s!" if nombre_propio else "¡VENCISTE AL %s!") % corto
	jefe.vida.agotada.connect(_terminar.bind(vencido.replace("¡VENCISTE A EL ", "¡VENCISTE AL ")))
	Precarga.preparar(self, jefe, jefe.scene_file_path)
	con_despedida = get_tree().current_scene == self
	var otra_vez := _de_nuevo
	_de_nuevo = false
	# solo jugando: una prueba que arma la escena suelta encuentra al jefe ya listo
	if jefe.has_method("entrar") and get_tree().current_scene == self:
		_barra.modulate.a = 0.0
		jefe.se_presento.connect(_presentar.bind(otra_vez))
		if not _contar_leyenda(otra_vez):
			_bajar_arana.call_deferred(otra_vez)


## La primera vez que se entra, las láminas del jefe tapan todo y el juego espera. Después empieza la pelea como siempre.
## Devuelve si las puso.
func _contar_leyenda(otra_vez: bool) -> bool:
	if Laminas.apagadas or Ajustes.valor("laminas_historia") <= 0.0 or Laminas.vistas.has(trofeo):
		return false
	var suyas := Laminas.del_jefe(trofeo)
	if suyas.is_empty():
		return false
	Laminas.vistas[trofeo] = true
	var capa := CanvasLayer.new()
	capa.name = "Leyenda"
	capa.layer = 40
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	var laminas := Laminas.new()
	laminas.hojas = suyas
	laminas.cuales = trofeo
	laminas.terminaron.connect(func() -> void:
		get_tree().paused = false
		capa.queue_free()
		_bajar_arana(otra_vez))
	capa.add_child(laminas)
	add_child(capa)
	get_tree().paused = true
	return true


## La araña baja del techo por su hilo. La primera vez se la ve sola: el jefe espera escondido, y entra cuando ella ya está en
## el piso. Al empezar de nuevo cae mientras él hace su entrada corta, para no hacer esperar.
func _bajar_arana(otra_vez: bool) -> void:
	if BajadaArana.apagada:
		jefe.entrar(otra_vez)
		return
	bajada = BajadaArana.new()
	bajada.arana = arana
	bajada.corta = otra_vez
	if otra_vez:
		add_child(bajada)
		jefe.entrar(true)
		return
	if jefe.has_method("donde_baja"):
		arana.colocar(jefe.donde_baja())
	jefe.hide()
	jefe.process_mode = Node.PROCESS_MODE_DISABLED
	bajada.llego.connect(func() -> void:
		jefe.process_mode = Node.PROCESS_MODE_INHERIT
		jefe.show()
		jefe.entrar(false))
	add_child(bajada)


## Antes de volver a cargar la pelea.
func al_reiniciar() -> void:
	_de_nuevo = true


## El jefe terminó de entrar: aparece su barra y, la primera vez, su nombre en grande.
func _presentar(otra_vez: bool) -> void:
	_barra.create_tween().tween_property(_barra, "modulate:a", 1.0, 0.4)
	if otra_vez:
		return
	var titulo := Label.new()
	titulo.name = "Titulo"
	titulo.text = nombre.to_upper()
	titulo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	titulo.offset_top = -190.0
	titulo.offset_bottom = -110.0
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letra(titulo, 58)
	titulo.modulate.a = 0.0
	$Textos.add_child(titulo)
	var pasa := titulo.create_tween()
	pasa.tween_property(titulo, "modulate:a", 1.0, 0.15)
	pasa.tween_interval(1.9)
	pasa.tween_property(titulo, "modulate:a", 0.0, 0.5)
	pasa.tween_callback(titulo.queue_free)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("reiniciar") or _otra(evento):
		al_reiniciar()
		get_tree().reload_current_scene()


## La pelea terminó y pide otra con un solo botón.
func _otra(evento: InputEvent) -> bool:
	if not evento.is_pressed() or evento.is_echo() or not _otra_lista:
		return false
	if evento is InputEventKey:
		return evento.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]
	return evento is InputEventJoypadButton and evento.button_index == (JOY_BUTTON_A if arana.vida.actual <= 0.0 else JOY_BUTTON_BACK)


func _terminar(mensaje: String) -> void:
	if cartel.visible or despedida:
		return
	var vencida := arana.vida.actual <= 0.0
	var otra := "\nEnter%s: pelear de nuevo" % ("" if Input.get_connected_joypads().is_empty() else (" o A" if vencida else " o Vista"))
	cartel.text = mensaje + otra
	if not vencida and trofeo and Progreso.vencer(trofeo) and premio:
		cartel.text = mensaje + "\n" + premio + otra
		cartel.add_theme_font_size_override("font_size", 44)
	if con_despedida and not vencida:
		_despedir()
		return
	_mostrar_cartel()
	if vencida:  # primero se la ve caer; el cartel va arriba, para no taparla. Empezar de nuevo se puede igual
		cartel.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		cartel.offset_top = CARTEL_ARRIBA
		cartel.modulate.a = 0.0
		cartel.create_tween().tween_property(cartel, "modulate:a", 1.0, 0.6).set_delay(ESPERA_CARTEL)
		arana.controlada = false
		arana.direccion = Vector2.ZERO


## espera: cuánto tarda el sonido, para que antes se oiga cómo cae el vencido.
func _mostrar_cartel(espera := 1.2) -> void:
	create_tween().set_ignore_time_scale().tween_callback(func() -> void: _otra_lista = true).set_delay(ESPERA_OTRA)
	cartel.show()
	create_tween().tween_callback(Sonidos.tocar.bind(self, "derrota" if arana.vida.actual <= 0.0 else "victoria")).set_delay(espera)


## La muerte del jefe, el terrario visto desde afuera con el cartel, y de vuelta con la araña.
func _despedir() -> void:
	despedida = Despedida.new()
	despedida.jefe = jefe
	despedida.arana = arana
	despedida.desde = afuera_desde
	despedida.mirando = afuera_mira
	despedida.afuera.connect(func() -> void:
		cartel.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		cartel.offset_top = CARTEL_ARRIBA * 0.5
		cartel.modulate.a = 0.0
		cartel.create_tween().tween_property(cartel, "modulate:a", 1.0, 0.5)
		_barra.hide()
		_mostrar_cartel(0.05))
	add_child(despedida)


func _letra(l: Label, tamano: int) -> void:
	l.add_theme_font_override("font", Trazo.LETRA)
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", Trazo.PAPEL)
	l.add_theme_color_override("font_outline_color", Trazo.TINTA)
	l.add_theme_constant_override("outline_size", 8)
