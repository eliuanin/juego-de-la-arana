class_name EntradaKuroyama
extends Node
## La presentación de Kuroyama, como la de los grandes campeones de sumo: entra al ring caminando con su delantal bordado, da
## los dos pisotones, saluda bien hondo, y se arranca el delantal de un tirón: recién ahí sale su nombre y empieza la pelea.
## Son cuatro tomas con cortes. Mientras tanto la araña no se maneja. El movimiento es "presenta", en
## jefes/kuroyama/fuentes/golpes_kuroyama.py: si se mueve un momento allá, se mueve acá. La arranca kuroyama.entrar().

## Desde dónde entra (a cuánto de su lugar, para atrás), cuánto camina y cuándo termina de frenar.
const LEJOS := 5.6
const LLEGA := 2.0
## Los momentos de "presenta": cada pie contra el piso, y el tirón.
const PISA := [[1.48, "pie_R"], [3.42, "pie_L"]]
const ARRANCA := 7.56
## Cuándo corta a cada toma: el segundo pisotón, el saludo y el tirón.
const CORTES := [2.02, 4.04, 6.80]
const CIERRA := 0.35
## Hasta cuándo vuela el delantal, y cuánto espera él antes del primer golpe, mientras vuelve la cámara.
const VUELA := 0.95
const ESPERA := 1.1
const VUELVE := 1.0

var jefe: Kuroyama
var _arana: Arana
var _camara: CamaraArana
var _casa := Vector3.ZERO
var _t := 0.0            # desde que empezó a caminar
var _e := -1.0           # desde que empezó "presenta"
var _toma := -1
var _t_toma := 0.0
var _hecho := {}
var _escondidas: Array[CanvasLayer] = []   # la vida de cada uno, hasta que se presenta


func empezar(de: Kuroyama, arana: Arana) -> void:
	jefe = de
	_arana = arana
	_camara = get_viewport().get_camera_3d() as CamaraArana
	_casa = jefe.global_position
	jefe.global_position = _casa - jefe.global_basis.z * LEJOS
	jefe.modelo.de_gala = true
	arana.controlada = false
	arana.direccion = Vector2.ZERO
	for capa: Node in [jefe.get_parent().get_node_or_null("Textos"), arana.get_node_or_null("Pantalla")]:
		if capa is CanvasLayer and capa.visible:
			capa.hide()
			_escondidas.append(capa)
	_cortar(0)


## Un paso. Devuelve si todavía sigue.
func pasar(delta: float) -> bool:
	_t += delta
	_t_toma += delta
	if _e < 0.0:
		_caminar(delta)
	else:
		_e += delta
		for i in CORTES.size():
			if _e >= CORTES[i] and _toma == i:
				_cortar(i + 1)
		for pisa: Array in PISA:
			if _e >= pisa[0] and _una(pisa[1]):
				jefe.pisoton(jefe.modelo.lugar(pisa[1]) * Vector3(1, 0, 1) + Vector3.UP * _casa.y, 0.0)
				_polvo(jefe.modelo.lugar(pisa[1]))
		if _e >= ARRANCA and _una("arranca"):
			_arrancar()
		if _e >= jefe.modelo.dura("presenta"):
			_terminar()
			return false
	_filmar()
	return true


## Frena llegando a su lugar. El modelo da los pasos solo, según lo que se mueve.
func _caminar(delta: float) -> void:
	var antes := jefe.global_position
	var u := minf(_t / LLEGA, 1.0)
	var hecho := u * 1.25 if u < 0.6 else 1.0 - 0.25 * pow((1.0 - u) / 0.4, 2.0)
	jefe.global_position = antes.move_toward(_casa - jefe.global_basis.z * LEJOS * (1.0 - hecho), 6.0 * delta)
	for i in 3:
		if _t >= 0.35 + 0.6 * i and _una("paso%d" % i):
			jefe.pisar()
			get_tree().call_group("camara_accion", "sacudir", 0.08)
	if u >= 1.0:
		jefe.global_position = _casa
		_e = 0.0
		jefe.modelo.hacer("presenta", 0.3)


## El delantal sale volando para su izquierda, tal como estaba, y cae plano en la arcilla.
func _arrancar() -> void:
	var de_tela := jefe.modelo.malla("delantal")
	var vuela := MeshInstance3D.new()
	# sin pantalla (en las pruebas) no hay con qué copiar la forma
	vuela.mesh = de_tela.bake_mesh_from_current_skeleton_pose() if DisplayServer.get_name() != "headless" else de_tela.mesh
	vuela.material_override = de_tela.material_override
	jefe.get_parent().add_child(vuela)
	vuela.global_transform = de_tela.global_transform
	jefe.modelo.de_gala = false
	# gira sobre su propio medio
	var medio := vuela.mesh.get_aabb().get_center()
	var eje := Node3D.new()
	jefe.get_parent().add_child(eje)
	eje.global_position = vuela.to_global(medio)
	eje.global_basis = jefe.global_basis
	vuela.reparent(eje)
	var desde := eje.global_position
	var hasta := _casa + jefe.global_basis * Vector3(9.5, 0.18, -3.0)
	var giro := eje.quaternion
	var acostado := giro * Quaternion(Vector3.UP, 0.7) * Quaternion(Vector3.RIGHT, -PI / 2)
	var vuelo := eje.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	vuelo.tween_method(func(k: float) -> void:
		eje.global_position = desde.lerp(hasta, 1.0 - pow(1.0 - k, 1.6)) + Vector3.UP * 4.2 * sin(PI * pow(k, 0.8))
		eje.quaternion = giro.slerp(acostado, smoothstep(0.0, 0.9, k)) * Quaternion(Vector3.FORWARD, 0.5 * sin(TAU * k))
		eje.scale = Vector3(1.0, 1.0, lerpf(1.0, 0.25, smoothstep(0.7, 1.0, k))), 0.0, 1.0, VUELA)
	vuelo.tween_interval(6.0)
	vuelo.tween_property(eje, "scale", Vector3.ONE * 0.01, 0.4)
	vuelo.tween_callback(eje.queue_free)
	Sonidos.tocar(jefe, "corte_fuerte", 4.0, 0.55)
	Sonidos.tocar(jefe, "sapo_croa", 4.0, 0.55)
	get_tree().call_group("camara_accion", "sacudir", 0.22)
	for capa in _escondidas:
		capa.show()
	jefe.se_presento.emit()


## Una corona de polvo de arcilla que se abre desde el pie.
func _polvo(donde: Vector3) -> void:
	var p := corona()
	jefe.get_parent().add_child(p)
	p.global_position = Vector3(donde.x, _casa.y + 0.1, donde.z)
	p.emitting = true
	p.finished.connect(p.queue_free)


static func corona() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _bola()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 34
	p.lifetime = 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 1.5
	p.emission_ring_inner_radius = 1.0
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -7, 0)
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.0
	var achica := Curve.new()
	achica.add_point(Vector2(0, 0.6))
	achica.add_point(Vector2(0.25, 1.0))
	achica.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = achica
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Lo que la entrada muestra de golpe, para prepararlo antes (kuroyama.precargar): el polvo, y el delantal ya suelto.
static func precargar(en: Node3D, modelo: ModeloKuroyama) -> void:
	var p := corona()
	en.add_child(p)
	p.emitting = true
	var suelto := MeshInstance3D.new()
	suelto.mesh = modelo.malla("delantal").mesh
	suelto.material_override = modelo.malla("delantal").material_override
	en.add_child(suelto)


static func _bola() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 0.38
	m.height = 0.76
	m.radial_segments = 8
	m.rings = 4
	m.material = TiroKuroyama._material(Color(0.93, 0.80, 0.58))
	return m


## Lo deja listo para pelear, y a la araña también.
func _terminar() -> void:
	_arana.controlada = true
	if _camara:
		_camara.giro = 0.0
		_camara.altura = CamaraArana.VISTA_PRESENTADO
		_camara.dejar_de_filmar(VUELVE)
	jefe.modelo.en_guardia()
	queue_free()


func _una(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true


# ---- las tomas

func _cortar(cual: int) -> void:
	_toma = cual
	_t_toma = 0.0
	_filmar()
	if _camara:
		_camara.cortar_a_la_toma()


## En los ejes de él, desde su lugar: mira a +Z, y la araña está adelante, a 14.
func _filmar() -> void:
	if not _camara:
		return
	var t := _t_toma
	match _toma:
		0:  # bajito y de frente: viene caminando, y el primer pisotón
			_desde(Vector3(5.2, 1.3, 9.5 + 3.0 * smoothstep(0.0, LLEGA, t)), Vector3(0, 4.0, 0))
		1:  # desde atrás de la araña: el segundo, y qué chica es ella al lado
			_desde(Vector3(3.2, 3.0, 20.5 - 0.5 * t), Vector3(0, 4.2, 0))
		2:  # bajito y de costado: el saludo
			_desde(Vector3(9.6, 1.6, 9.4 - 0.3 * t), Vector3(0.4, 3.8, 1.6))
		3:
			_desde(Vector3(-3.0, 3.4, 13.0 - 0.45 * t), Vector3(0, 4.0, 0))


func _desde(p: Vector3, hacia: Vector3) -> void:
	var ejes := Transform3D(jefe.global_basis, _casa)
	_camara.filmar(Transform3D(Basis.IDENTITY, ejes * p).looking_at(ejes * hacia), CIERRA)
