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


## Sale desde "desde" hacia "hacia" (en el piso).
static func medialuna(en: Node, desde: Vector3, hacia: Vector3) -> EfectoHoz:
	var e := EfectoHoz.new()
	en.add_child(e)
	e._direccion = ((hacia - desde) * Vector3(1, 0, 1)).normalized()
	e.global_position = Vector3(desde.x, hacia.y + ALTO, desde.z)
	e.rotation.y = atan2(e._direccion.x, e._direccion.z)
	var luna := e._pieza("medialuna")
	luna.rotation.z = 0.22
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
	if absf(d.x) < LUNA.x and absf(d.z) < LUNA.y and d.y + ALTO < LUNA.z:
		_pegar()
		if _golpe.resultado != Golpe.Resultado.IGNORADO:
			queue_free()


func _pegar() -> void:
	_golpe.punto = _arana.global_position + Vector3.UP
	_golpe.resultado = Golpe.Resultado.RECIBIDO
	_arana.vida.recibir(_golpe)
	Impacto.mostrar(get_parent(), _golpe)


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
