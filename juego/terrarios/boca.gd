class_name Boca
extends Node3D
## La boca de una cueva que lleva a otra escena, sin ningún círculo: al caminar hacia adentro, la araña se agacha,
## tantea y se mete corriendo en la oscuridad. Del otro lado sale de la otra boca de la misma manera.
##
## Va en el fondo del túnel, en el piso, con +Z para afuera. Ahí hay un plano opaco (negro, o la luz del día), que es
## lo que la tapa: del otro lado sigue caminando un poco y no se ve.

signal salio

@export var arana: Arana
@export var camara: CamaraArana
@export_file("*.tscn") var destino: String
## Desde qué escena se aparece por esta boca.
@export var viene_de := ""
## Lo que mide el túnel, del fondo a la boca, y hasta dónde camina al salir: lo justo para que la cámara, al ponerse
## atrás de ella, no quede metida en la piedra.
@export var largo := 5.2
@export var sale_hasta := 12.0
## Desde dónde se la mira entrar y salir, y a qué punto.
@export var mira_entrar: Array[Vector3] = [Vector3(2.8, 3.0, 12.5), Vector3(0, 1.3, 1.0)]
@export var mira_salir: Array[Vector3] = [Vector3(5.2, 2.7, 12.0), Vector3(0, 1.2, 5.6)]
## Medio ancho de la boca, y cuánto antes de llegar ya se la toma como que entra.
@export var ancho := 2.0
@export var antes := 1.6
## Si es más ancha que ella, entra por donde venía: hasta cuánto del medio.
@export var carril := 0.0
## Con qué nombre se anota de dónde viene. Vacío: el de esta escena.
@export var viene_como := ""
## Lo que choca y le molestaría para pasar al otro lado.
@export var estorba: Node3D

## Los tiempos, en segundos: lo que tantea agachada, lo que tarda en cerrarse la pantalla y en abrirse.
const TANTEA := 0.5
const CIERRA := 0.4
const ABRE := 0.5
const CAMARA := 0.6
const CAMARA_VUELVE := 1.1
## Cuánto tiene que haber salido para que la cámara deje de mostrarla de frente.
const YA_SALIO := 1.8
## Rapidez al acomodarse frente a la boca, al meterse y al salir.
const SE_ACERCA := 5.0
const SE_METE := 9.0
const SALE := 7.5
const ACELERA := 26.0
## Cuánto sigue del otro lado del fondo.
const ADENTRO := 3.4

enum Paso { NADA, ACERCA, TANTEA, METE, ESPERA, SALE }

var paso := Paso.NADA
var _t := 0.0
var _rapidez := 0.0
var _controlaba := false
var _telon := ColorRect.new()
var _capas := {}
var _vuelve := false
var _al_medio := 0.0


func _ready() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 90
	_telon.color = Color("0b0710")
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telon.modulate.a = 0.0
	capa.add_child(_telon)
	add_child(capa)
	if viene_de != "" and Circulo.vengo_de == viene_de:
		_empezar_a_salir()
	Circulo.vengo_de = ""


## Si la araña está entrando o saliendo por acá, y no la maneja el jugador.
func ocupada() -> bool:
	return paso != Paso.NADA


func _physics_process(delta: float) -> void:
	_t += delta
	var p := to_local(arana.global_position)
	match paso:
		Paso.NADA:
			if _entra(p):
				_empezar_a_entrar()
		Paso.ACERCA:
			var meta := Vector3(_al_medio, p.y, largo + 0.4)
			var va := p.move_toward(meta, SE_ACERCA * delta)
			_llevar(delta, va, 0.0, 0.0)
			if va.distance_to(meta) < 0.05 or _t > 0.8:
				_pasar(Paso.TANTEA)
		Paso.TANTEA:  # se agacha y se balancea, midiendo el agujero
			var f := _t / TANTEA
			_llevar(delta, p, 0.34 * sin(f * PI), 0.16 * sin(f * TAU))
			if _t >= TANTEA:
				_pasar(Paso.METE)
				_rapidez = 0.0
				Sonidos.tocar(arana, "dash")
				_tierra()
		Paso.METE:
			_rapidez = move_toward(_rapidez, SE_METE, ACELERA * delta)
			p.x = lerpf(p.x, _al_medio, 1.0 - exp(-8.0 * delta))
			p.z = maxf(p.z - _rapidez * delta, -ADENTRO)
			_llevar(delta, p, 0.30, 0.0)
			_telon.modulate.a = clampf((1.2 - p.z) / (_rapidez * CIERRA), 0.0, 1.0)
			if p.z <= -ADENTRO and _telon.modulate.a >= 1.0:
				_pasar(Paso.ESPERA)
				Circulo.vengo_de = viene_como if viene_como else String(get_tree().current_scene.name)
				get_tree().change_scene_to_file(destino)
		Paso.SALE:
			_telon.modulate.a = 1.0 - smoothstep(0.0, ABRE, _t)
			var frena := clampf((sale_hasta - p.z) / 1.5, 0.25, 1.0)
			_rapidez = move_toward(_rapidez, SALE * frena, ACELERA * delta)
			p.z += _rapidez * delta
			_llevar(delta, p, 0.26 * (1.0 - smoothstep(largo - 1.0, largo + 1.5, p.z)), 0.0, 1.0)
			if p.z >= largo + YA_SALIO and not _vuelve:  # mientras sigue caminando, la cámara se le pone atrás
				_vuelve = true
				camara.dejar_de_filmar(CAMARA_VUELVE)
			if p.z >= sale_hasta:
				_terminar_de_salir()


## Entra si va caminando para adentro, por el piso y por el medio de la boca.
func _entra(p: Vector3) -> bool:
	if arana.en_aire or arana.pegada or arana.agarrada or arana.vida.actual <= 0.0:
		return false
	if absf(p.x) > ancho or absf(p.y) > 1.0 or p.z > largo + antes or p.z < 0.0:
		return false
	return (global_basis.inverse() * arana.velocity).z < -1.0


func _empezar_a_entrar() -> void:
	_tomar()
	_al_medio = clampf(to_local(arana.global_position).x, -carril, carril)
	_pasar(Paso.ACERCA)
	var desde := mira_entrar[0]
	if to_local(camara.global_position).x < 0.0:  # del lado en el que ya está la cámara
		desde.x = -desde.x
	_filmar(desde, mira_entrar[1])


func _empezar_a_salir() -> void:
	_tomar()
	_pasar(Paso.SALE)
	_telon.modulate.a = 1.0
	arana.colocar(to_global(Vector3(0, 0, -2.0)))
	arana.rotation.y = global_rotation.y
	arana.patas.apoyar()
	camara.giro_inicial = rad_to_deg(global_rotation.y) + 180.0
	_plantar.call_deferred()


## La cámara arranca ya en su lugar, sin recorrer el camino.
func _plantar() -> void:
	camara.plantar()
	_filmar(mira_salir[0], mira_salir[1])
	camara.cortar_a_la_toma()


func _filmar(desde: Vector3, mira: Vector3) -> void:
	camara.filmar(Transform3D(Basis.IDENTITY, to_global(desde)).looking_at(to_global(mira)), 0.0, CAMARA)


func _pasar(a: Paso) -> void:
	paso = a
	_t = 0.0


## La araña deja de manejarse sola: la lleva esta escena.
func _tomar() -> void:
	_controlaba = arana.controlada
	arana.controlada = false
	arana.direccion = Vector2.ZERO
	arana.corriendo = false
	arana.katana.apretado = false
	arana.katana.cancelar()
	arana.desvio.bajar()
	arana.salto.cortar()
	arana.telarana.cortar()
	arana.moscas.cortar()
	arana.set_physics_process(false)
	if estorba:
		for cuerpo: CollisionObject3D in estorba.find_children("*", "CollisionObject3D", true, false):
			_capas[cuerpo] = cuerpo.collision_layer
			cuerpo.collision_layer = 0


func _terminar_de_salir() -> void:
	_pasar(Paso.NADA)
	_telon.modulate.a = 0.0
	for cuerpo: CollisionObject3D in _capas:
		cuerpo.collision_layer = _capas[cuerpo]
	_capas.clear()
	arana.controlada = _controlaba
	arana.set_physics_process(true)
	salio.emit()


func _llevar(delta: float, lugar: Vector3, agache: float, ladeo: float, hacia := -1.0) -> void:
	arana.caminar_a(delta, to_global(lugar), atan2(global_basis.z.x * hacia, global_basis.z.z * hacia), ladeo, agache)


## La tierra que levanta con las patas de atrás al meterse.
func _tierra() -> void:
	var p := CPUParticles3D.new()
	var cascote := BoxMesh.new()
	cascote.size = Vector3(0.13, 0.09, 0.11)
	var color := StandardMaterial3D.new()
	color.albedo_color = Color("9a7650")
	color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cascote.material = color
	p.mesh = cascote
	p.one_shot = true
	p.explosiveness = 0.75
	p.amount = 22
	p.lifetime = 0.7
	p.direction = Vector3(0, 0.9, 1)
	p.spread = 38.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.angular_velocity_max = 400.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.1, 0.05, 0.4)
	p.position = Vector3(0, 0.1, to_local(arana.global_position).z + 0.6)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
