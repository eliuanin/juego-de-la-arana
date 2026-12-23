class_name EstomagoSapo
extends Node3D
## La panza del sapo por dentro. El ácido va sacando vida; para salir hay que cortar la llaga que late.
## Está debajo del terrario, donde no se ve. Mientras la araña está acá, los límites del juego son estos.

signal cortada

## Cuánta vida saca el ácido por segundo.
const ACIDO := 4.0
const LLAGA_VIDA := 45.0
const RADIO := 9.6
const ALTO := 8.0

var adentro := false
var _afuera: AABB          # los límites del terrario, para devolverlos al salir
var _t := 0.0
var _golpeada := 0.0
var _arana: Arana
var _llaga := Node3D.new()
var _bulto := MeshInstance3D.new()
var _vida := Vida.new()
var _sonido: AudioStreamPlayer


func _ready() -> void:
	_pared_de_carne()
	_choques()
	_armar_llaga()
	_sonido = Sonidos.repetido(self, "estomago")
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 6.5, -2)
	luz.omni_range = 26.0
	luz.omni_attenuation = 0.2
	luz.light_color = Color(1.0, 0.86, 0.78)
	add_child(luz)
	hide()


func _physics_process(delta: float) -> void:
	if not adentro:
		return
	_t += delta
	_golpeada = maxf(_golpeada - delta * 4.0, 0.0)
	var late := 1.0 + 0.10 * absf(sin(_t * 4.5)) - 0.25 * _golpeada
	_bulto.scale = Vector3(late, late, 0.75 * late)
	if _arana.vida.actual > 0.0 and not _arana.vida.inmortal:
		_arana.vida.actual = maxf(_arana.vida.actual - ACIDO * delta, 0.0)
		if _arana.vida.actual <= 0.0:
			_arana.vida.agotada.emit()


func entrar(arana: Arana) -> void:
	_arana = arana
	adentro = true
	_t = 0.0
	show()
	_sonido.play()
	get_tree().call_group("ambiente", "tapar", true)
	_vida.actual = _vida.maxima
	(_llaga.get_node("Zona") as ZonaGolpeable).collision_layer = 4
	_llaga.get_node("Zona").add_to_group("objetivos")
	_afuera = Terrario.INTERIOR
	Terrario.INTERIOR = AABB(global_position + Vector3(-RADIO, 0, -RADIO), Vector3(RADIO * 2, ALTO, RADIO * 2))
	mudar(arana, global_position + Vector3(0, 0, -4.5), 0.0)
	_mirar(_llaga)


func salir(lugar: Vector3, angulo: float, sapo: Node3D) -> void:
	adentro = false
	hide()
	_sonido.stop()
	get_tree().call_group("ambiente", "tapar", false)
	_llaga.get_node("Zona").remove_from_group("objetivos")
	Terrario.INTERIOR = _afuera
	mudar(_arana, lugar, angulo)
	_mirar(sapo)


func _exit_tree() -> void:
	if adentro:
		Terrario.INTERIOR = _afuera


## Cambia a la araña de lugar sin regalarle estamina ni seda.
static func mudar(arana: Arana, lugar: Vector3, angulo: float) -> void:
	var estamina := arana.estamina.actual
	var seda := arana.seda.actual
	arana.katana.cancelar()
	arana.rotation.y = angulo
	arana.colocar(lugar)
	arana.estamina.actual = estamina
	arana.seda.actual = seda


## Si la cámara tenía fijado al sapo (o a la llaga), pasa a lo que ahora hay que cortar.
func _mirar(que: Node3D) -> void:
	for cam in get_tree().get_nodes_in_group("camara_accion"):
		if cam is CamaraArana and cam.fijado:
			cam.fijar(que)


func _pared_de_carne() -> void:
	var domo := SphereMesh.new()
	domo.radius = RADIO + 1.0
	domo.height = (ALTO + 1.5) * 2.0
	domo.flip_faces = true
	_malla(domo, false, Vector3.ZERO)
	var piso := CylinderMesh.new()
	piso.top_radius = RADIO + 1.0
	piso.bottom_radius = RADIO + 1.0
	piso.height = 0.1
	_malla(piso, true, Vector3.DOWN * 0.05)


func _malla(malla: Mesh, piso: bool, lugar: Vector3) -> void:
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.position = lugar
	var m := ShaderMaterial.new()
	m.shader = preload("res://jefes/sapo/carne.gdshader")
	m.set_shader_parameter("piso", piso)
	nodo.material_override = m
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)


func _choques() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	add_child(cuerpo)
	var lado := RADIO * 2.0 + 4.0
	_caja(cuerpo, Vector3(lado, 2, lado), Transform3D(Basis.IDENTITY, Vector3.DOWN))
	_caja(cuerpo, Vector3(lado, 2, lado), Transform3D(Basis.IDENTITY, Vector3.UP * (ALTO + 1.0)))
	for i in 12:
		var giro := Basis(Vector3.UP, TAU * i / 12.0)
		_caja(cuerpo, Vector3(6, ALTO, 2), Transform3D(giro, giro * Vector3(0, ALTO / 2.0, RADIO + 1.0)))


func _caja(cuerpo: Node3D, medida: Vector3, donde: Transform3D) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	forma.transform = donde
	cuerpo.add_child(forma)


func _armar_llaga() -> void:
	_llaga.name = "Llaga"
	_llaga.position = Vector3(0, 0, RADIO - 1.4)
	_vida.name = "Vida"
	_vida.maxima = LLAGA_VIDA
	_llaga.add_child(_vida)
	var esfera := SphereMesh.new()
	esfera.radius = 1.35
	esfera.height = 2.7
	esfera.radial_segments = 20
	esfera.rings = 10
	_bulto.mesh = esfera
	_bulto.position.y = 1.5
	_bulto.set_surface_override_material(0, EstiloComic.pintura(null, Color("ffb03a")))
	EstiloComic.agregar_tinta(_bulto, 0, 3.2, 12.0)
	_llaga.add_child(_bulto)
	var zona := ZonaGolpeable.new()
	zona.name = "Zona"
	zona.vida = _vida
	zona.position.y = 1.4
	var forma := CollisionShape3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 1.55
	forma.shape = bola
	zona.add_child(forma)
	_llaga.add_child(zona)
	add_child(_llaga)
	zona.collision_layer = 0
	zona.remove_from_group("objetivos")
	_vida.golpeada.connect(func(_g: Golpe) -> void: _golpeada = 1.0)
	_vida.agotada.connect(func() -> void: cortada.emit.call_deferred())
