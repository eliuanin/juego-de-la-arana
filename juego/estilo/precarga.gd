class_name Precarga
extends SubViewport
## Prepara de entrada todo lo que la pelea recién dibujaría al usarlo (las olas, las grietas, las chispas, el fuego...), para
## que no se trabe la primera vez que sale. Godot arma cada dibujo la primera vez que lo ve: acá se le muestra todo junto, en
## un mundo aparte que no está en la pantalla, apenas se carga la pelea, antes de que la araña empiece a bajar. No se ve ni
## se oye. La arranca terrarios/pelea.gd, una vez por jefe desde que se abrió el juego.
##
## Lo que está escondido (en la araña, el jefe o el escenario) se copia solo. Lo que se crea recién en medio de la pelea hay
## que sumarlo: lo de un jefe, en su "precargar(en: Node3D)"; lo que usan todos, en _comunes() de acá.

## Cuántos cuadros se dibuja antes de tirarlo.
const CUADROS := 4

## Las pruebas (--script) no la hacen, salvo la suya.
static var apagada := OS.get_cmdline_args().has("--script")
static var _hechas := {}
## Las pinturas armadas por código se descartan cuando nadie las usa, y habría que armarlas de nuevo: se guardan.
static var _guardadas: Array[Material] = []

var pelea: Node
var jefe: Node3D
var cual := ""
var _mundo := Node3D.new()
var _cuadros := 0


## Para que se vuelva a preparar (cambiaron los ajustes gráficos).
static func olvidar() -> void:
	_hechas.clear()


static func preparar(en: Node, el_jefe: Node3D, nombre: String) -> void:
	if apagada or _hechas.has(nombre):
		return
	var p := Precarga.new()
	p.name = "Precarga"
	p.pelea = en
	p.jefe = el_jefe
	p.cual = nombre
	en.add_child(p)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # también con el juego en pausa por las láminas
	# igual que la pantalla en todo lo que cambia cómo se arma un dibujo
	var pantalla := pelea.get_viewport()
	size = Vector2i(96, 96)
	msaa_3d = pantalla.msaa_3d
	screen_space_aa = pantalla.screen_space_aa
	use_debanding = pantalla.use_debanding
	use_hdr_2d = pantalla.use_hdr_2d
	positional_shadow_atlas_size = pantalla.positional_shadow_atlas_size
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var ambientes := pelea.find_children("*", "WorldEnvironment", true, false)
	if ambientes:
		var ambiente := WorldEnvironment.new()
		ambiente.environment = (ambientes[0] as WorldEnvironment).environment
		add_child(ambiente)
	var camara := Camera3D.new()
	camara.position = Vector3(0, 9, 30)
	camara.rotation.x = -0.28
	camara.far = 400.0
	add_child(camara)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 0.5, 0.0)
	sol.shadow_enabled = true
	add_child(sol)
	var foco := OmniLight3D.new()
	foco.position = Vector3(0, 3, 2)
	foco.omni_range = 20.0
	foco.shadow_enabled = true
	add_child(foco)
	_mundo.process_mode = Node.PROCESS_MODE_DISABLED  # nada se mueve, pega ni suena: solo se dibuja
	add_child(_mundo)
	Sonidos.mudo = true
	_copiar_lo_escondido()
	_comunes()
	if jefe.has_method("precargar"):
		jefe.precargar(_mundo)
	for p: CPUParticles3D in _mundo.find_children("*", "CPUParticles3D", true, false):
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.emitting = true
	Sonidos.mudo = false
	Sonidos.cargar_todos()


## Lo que ya está armado en la pelea pero no se ve todavía.
func _copiar_lo_escondido() -> void:
	for pieza: GeometryInstance3D in pelea.find_children("*", "GeometryInstance3D", true, false):
		if pieza.is_visible_in_tree() and not (pieza is CPUParticles3D and not pieza.emitting):
			continue
		var copia := pieza.duplicate(0) as GeometryInstance3D
		for hijo in copia.get_children():
			hijo.free()
		copia.visible = true
		copia.transform = Transform3D.IDENTITY
		_mundo.add_child(copia)


func _comunes() -> void:
	var golpes := Impacto.new()
	_mundo.add_child(golpes)
	golpes._estallar("guardia", 1.0, 1.0, [Color.BLACK, Color.ORANGE, Color.WHITE])
	golpes._chispas(4, Color.WHITE, 3.0)
	for suelo: StringName in PisoRoto.SUELOS:
		var grieta := PisoRoto.new()  # una por suelo: cada una se borra de la cuenta de marcas al tirarse
		_mundo.add_child(grieta)
		if suelo != &"agua":
			grieta._marcar(suelo, 2.0)
		grieta._saltar(suelo, 2.0)
		grieta._reventar(suelo, 2.0)
	var numero := NumeroDano.new()
	numero.text = "0"
	numero.font = Trazo.NUMEROS
	numero.outline_size = 12
	numero.outline_modulate = Trazo.TINTA
	numero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	numero.fixed_size = true
	numero.pixel_size = 0.0012
	numero.no_depth_test = true
	_mundo.add_child(numero)
	numero._brillar()
	for ambar: bool in [false, true]:
		for parte: String in ["ola", "corona", "charco", "rastro"]:
			_mundo.add_child(AguaTambor.pieza(parte, ambar))
		_mundo.add_child(AguaTambor.gotas(ambar))
	Vendaval.precargar(_mundo)
	for chica: bool in [false, true]:
		var llamas := Llamas.crear(1.0, chica)
		_mundo.add_child(llamas)
		llamas.arder(0.5, 1.0)


func _process(_delta: float) -> void:
	_cuadros += 1
	if _cuadros <= CUADROS:
		return
	_hechas[cual] = true
	for n: Node in _mundo.find_children("*", "GeometryInstance3D", true, false):
		_guardar(n)
	queue_free()


func _guardar(n: Node) -> void:
	var pinturas: Array = [(n as GeometryInstance3D).material_override]
	var malla: Mesh = null
	if n is MeshInstance3D:
		malla = n.mesh
		for i in (n as MeshInstance3D).get_surface_override_material_count():
			pinturas.append((n as MeshInstance3D).get_surface_override_material(i))
	elif n is CPUParticles3D:
		malla = n.mesh
	if malla:
		for i in malla.get_surface_count():
			pinturas.append(malla.surface_get_material(i))
	for m: Material in pinturas:
		if m and not _guardadas.has(m):
			_guardadas.append(m)
