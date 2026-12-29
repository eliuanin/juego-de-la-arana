class_name EfectoHoz
extends Node3D
## Lo que sueltan las hoces fantasma: la medialuna que vuela pegada al piso y las hoces que salen de abajo.
## Lastiman si llevan un golpe (lleva()); si no, son solo dibujo.

const PIEZAS := preload("res://jefes/mantis/efectos_hoces.glb")
const ROJO := Color(1.0, 0.16, 0.12)
## La medialuna: con qué rapidez vuela, cuánto vive y a qué altura va.
const VUELA := 26.0
const VIVE := 1.3
const ALTO := 1.0
## La baja va más al ras, y es colorada: no se desvía.
const ALTO_BAJA := 0.45
const BAJA := {"hondo": Color(0.36, 0.02, 0.05), "medio": Color(1.0, 0.16, 0.12), "claro": Color(1.0, 0.72, 0.58)}
## Las del piso: cuánto antes se marca el lugar, cuánto quedan afuera y qué tan ancha es la marca.
const AVISA := 0.65
const QUEDAN := 0.45
const RADIO := 1.7

## Hasta dónde alcanzan: la medialuna, para los costados, para adelante y para arriba (se salta). Las del piso, además de
## la marca, un poco más, y para arriba.
const LUNA := Vector3(2.4, 1.3, 1.0)
const BROTE := Vector2(0.4, 1.4)

var _direccion := Vector3.ZERO
var _golpe: Golpe
var _arana: Arana
var _baja := false
var _alto := 0.0
var _saltada := false


## Sale desde "desde" hacia "hacia" (en el piso).
static func medialuna(en: Node, desde: Vector3, hacia: Vector3, baja := false) -> EfectoHoz:
	var e := EfectoHoz.new()
	e._baja = baja
	e._alto = ALTO_BAJA if baja else ALTO
	en.add_child(e)
	e._direccion = ((hacia - desde) * Vector3(1, 0, 1)).normalized()
	e.global_position = Vector3(desde.x, hacia.y + e._alto, desde.z)
	e.rotation.y = atan2(e._direccion.x, e._direccion.z)
	var luna := e._pieza("medialuna")
	luna.rotation.z = 0.0 if baja else 0.22
	if baja:
		e._enrojecer(luna)
	else:
		e.add_to_group("tiros")
	luna.scale = Vector3.ONE * 0.3
	var t := e.create_tween()
	t.tween_property(luna, "scale", Vector3.ONE * 1.2, 0.12)
	t.tween_interval(VIVE - 0.27)
	t.tween_property(luna, "scale", Vector3(1.2, 1.2, 0.01), 0.15)
	t.tween_callback(e.queue_free)
	return e


## Marca el piso en rojo y, cuando pasó AVISA, salen tres hoces.
static func del_piso(en: Node, donde: Vector3) -> EfectoHoz:
	var e := EfectoHoz.new()
	en.add_child(e)
	e.global_position = donde
	e._marcar()
	var t := e.create_tween()
	t.tween_interval(AVISA)
	t.tween_callback(e._brotar)
	t.tween_interval(QUEDAN + 0.4)
	t.tween_callback(e.queue_free)
	return e


## El golpe que hace si alcanza a la araña.
func lleva(golpe: Golpe, arana: Arana) -> void:
	_golpe = golpe
	_arana = arana


func _physics_process(delta: float) -> void:
	position += _direccion * VUELA * delta
	if _direccion == Vector3.ZERO or not _golpe or not is_instance_valid(_arana):
		return
	var d := to_local(_arana.global_position)
	if absf(d.x) > LUNA.x or absf(d.z) > LUNA.y:
		return
	if _baja and not _saltada and _golpe.autor is Mantis and _arana.en_aire and Respuesta.acierta(_arana, Respuesta.Cual.SALTAR, -d, 0.0, LUNA.y):
		_saltada = true
		(_golpe.autor as Mantis).contestada(_arana)
	if d.y + _alto < LUNA.z and not _saltada:
		_pegar()
		if _golpe.resultado != Golpe.Resultado.IGNORADO:
			queue_free()


## Se la lleva el Vendaval de la araña: ya no le pega a nadie.
func llevarselo(hacia: Vector3) -> void:
	_golpe = null
	_direccion = hacia


func _pegar() -> void:
	_golpe.punto = _arana.global_position + Vector3.UP
	_golpe.resultado = Golpe.Resultado.RECIBIDO
	_arana.vida.recibir(_golpe)
	Impacto.mostrar(get_parent(), _golpe)


## La medialuna baja: el mismo fuego, en rojo, con una luz que barre el piso.
func _enrojecer(luna: Node3D) -> void:
	for malla: MeshInstance3D in luna.find_children("*", "MeshInstance3D", true, false):
		var m := malla.material_override as ShaderMaterial
		if m and m.shader == ModeloMantis.FANTASMA:
			for tono: String in BAJA:
				m.set_shader_parameter(tono, BAJA[tono])
		elif m:
			m.set_shader_parameter("color", BAJA.medio)
	var luz := OmniLight3D.new()
	luz.light_color = ROJO
	luz.light_energy = 2.5
	luz.omni_range = 6.0
	luz.position.y = 0.6
	add_child(luz)


func _pieza(nombre: String) -> Node3D:
	var pieza := PIEZAS.instantiate()
	for malla: MeshInstance3D in pieza.find_children("*", "MeshInstance3D", true, false):
		if malla.name == nombre:
			ModeloMantis.vestir_fantasma(malla)
		else:
			malla.free()
	add_child(pieza)
	return pieza


func _marcar() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(ROJO, 0.0)
	var aro := TorusMesh.new()
	aro.inner_radius = RADIO - 0.14
	aro.outer_radius = RADIO
	var disco := CylinderMesh.new()
	disco.top_radius = RADIO
	disco.bottom_radius = RADIO
	disco.height = 0.01
	var t := create_tween().set_parallel()
	for malla: Mesh in [aro, disco]:
		var dibujo := MeshInstance3D.new()
		dibujo.mesh = malla
		dibujo.material_override = m
		dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dibujo.position.y = 0.04
		dibujo.scale = Vector3(1, 0.1, 1)
		add_child(dibujo)
		if malla == disco:  # se va llenando: cuando llega al borde, salen
			dibujo.scale = Vector3(0.05, 1, 0.05)
			t.tween_property(dibujo, "scale", Vector3.ONE, AVISA)
	t.tween_property(m, "albedo_color:a", 0.55, 0.15)
	t.chain().tween_property(m, "albedo_color:a", 0.0, 0.2)


func _brotar() -> void:
	Sonidos.tocar(self, "corte_cargado", 0.0, 0.6)
	get_tree().call_group("camara_accion", "sacudir", 0.12)
	PisoRoto.golpear(get_parent(), global_position, RADIO * 1.5)
	if _golpe and is_instance_valid(_arana):
		var d := _arana.global_position - global_position
		if d.y < BROTE.y and Respuesta.acierta(_arana, Respuesta.Cual.SALIR, d, Vector2(d.x, d.z).length(), RADIO + BROTE.x):
			Respuesta.premiar(_arana, _golpe.autor)
		elif Vector2(d.x, d.z).length() < RADIO + BROTE.x and d.y < BROTE.y:
			_pegar()
	for i in 3:
		var hoz := _pieza("hoz_del_piso")
		var a := TAU * i / 3.0 + 0.4
		hoz.position = Vector3(sin(a), 0, cos(a)) * RADIO * 0.62
		hoz.rotation.y = a + PI  # se cierran hacia el medio
		hoz.position.y = -3.2
		var t := create_tween()
		t.tween_property(hoz, "position:y", 0.0, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(QUEDAN)
		t.tween_property(hoz, "position:y", -3.4, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
