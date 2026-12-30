class_name Desafio
extends Node3D
## Lo que hay adelante de la estatua de un jefe: parada ahí, con "usar" (T, o la cruceta para abajo) la araña lo desafía y se
## va a la pelea. Lo saluda, la estatua despierta (se le encienden los ojos y tiembla) mientras la sala se oscurece, y ella
## sube por su hilo: del otro lado, la pelea empieza con ella bajando del techo por el mismo hilo (arana/bajada.gd).
## Lo pone portal_jefe.gd. Mira a +Z, con la estatua atrás.

## Desde dónde se puede: a esta distancia de este punto. Con la sala llena de jefes no se pisa con el de al lado.
const ALCANCE := 3.2
const CENTRO := Vector3(0, 0, -1.0)
## Dónde se para a saludar, y con qué rapidez va hasta ahí.
const LUGAR := Vector3(0, 0, 0.3)
const SE_ACERCA := 6.0
## Los tiempos, en segundos: el saludo entero, cuándo despierta la estatua y cuánto tarda en encenderse; lo que tarda la araña en
## darse vuelta con el hilo, y lo que tarda en subir.
const SALUDA := 1.55
const DESPIERTA := 0.45
const ENCIENDE := 0.45
const VOLTEA := 0.34
const SUBE := 0.80
const CIERRA := 0.35
const AGACHE := 0.42
## A qué altura queda la punta de la cola cuando se da vuelta, y cuánto debajo del techo termina.
const COLGADA := 3.4
const BAJO_TECHO := 0.5
## Cuánto baja la luz de la sala, y cuánto sube la de la estatua.
const PENUMBRA := 0.25
const LUZ := 4.0
## El halo de los ojos: cuánto se agrandan sus dos capas, y cuánto se ven.
const HALO := [0.07, 0.16]
const HALO_FUERZA := [0.45, 0.22]
const TIEMBLA := 0.035
## Cuánto se aviva el aura del que toca al despertar.
const AVIVA := 1.7
## La cámara en el saludo, de dónde a dónde se acerca y qué mira; y mientras sube.
const MIRA_SALUDO := [Vector3(3.9, 1.5, 5.2), Vector3(3.3, 1.2, 4.3)]
const MIRA_A := Vector3(-0.3, 2.7, -3.6)
const MIRA_SUBE := Vector3(3.3, 0.9, 4.1)
const CAMARA := 0.55

enum Paso { NADA, ACERCA, SALUDA, SUBE, ESPERA }

var destino := ""
## A quién se desafía, como se lee después de "desafiar": "al sapo".
var a_quien := ""
var color := Color.WHITE
var figura: Node3D
var luz: OmniLight3D
var aura: AuraJefe             # si es el jefe que toca

var paso := Paso.NADA
var _t := 0.0
var _arana: Arana
var _camara: CamaraArana
var _cartel := Label3D.new()
var _telon := ColorRect.new()
var _halos: Array[StandardMaterial3D] = []
var _luz_antes := 0.0
var _apagar := {}               # las luces de la sala, y cuánto daban
var _ambiente: Environment
var _ambiente_antes := 0.0
var _figura_en := Vector3.ZERO
var _desperto := false
var _parada := Transform3D.IDENTITY    # el dibujo de la araña, antes de subir
var _techo := Vector3.ZERO


func _ready() -> void:
	_cartel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cartel.font = Trazo.LETRA
	_cartel.font_size = 64
	_cartel.outline_size = 20
	_cartel.modulate = Trazo.PAPEL
	_cartel.outline_modulate = Trazo.TINTA
	_cartel.pixel_size = 0.008
	_cartel.position = Vector3(0, 2.3, -1.6)
	_cartel.no_depth_test = true
	_cartel.hide()
	add_child(_cartel)
	var capa := CanvasLayer.new()
	capa.layer = 90
	_telon.color = Color("0b0710")
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telon.modulate.a = 0.0
	capa.add_child(_telon)
	add_child(capa)


func _process(_delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	_cartel.visible = puede(arana)
	if _cartel.visible:
		_cartel.text = "%s: desafiar %s" % [Ajustes.nombre_control(Ajustes.control("usar", arana.con_mando())), a_quien]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("usar"):
		usar()


## Parada adelante de la estatua, en el piso y sin nada que la esté llevando.
func puede(arana: Arana) -> bool:
	if paso != Paso.NADA or not arana or not arana.is_physics_processing():
		return false
	if arana.en_aire or arana.pegada or arana.agarrada or arana.vida.actual <= 0.0:
		return false
	return to_local(arana.global_position).distance_to(CENTRO) < ALCANCE


## Lo desafía, si está adelante. Devuelve si pudo.
func usar() -> bool:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not puede(arana):
		return false
	_arana = arana
	_camara = get_viewport().get_camera_3d() as CamaraArana
	_tomar()
	_pasar(Paso.ACERCA)
	return true


## La araña deja de manejarse sola: la lleva esta escena, hasta que cambia.
func _tomar() -> void:
	_arana.controlada = false
	_arana.direccion = Vector2.ZERO
	_arana.corriendo = false
	_arana.katana.apretado = false
	_arana.katana.cancelar()
	_arana.desvio.bajar()
	_arana.salto.cortar()
	_arana.telarana.cortar()
	_arana.moscas.cortar()
	_arana.set_physics_process(false)
	var pantalla := _arana.get_node_or_null("Pantalla") as CanvasLayer
	if pantalla:
		pantalla.hide()


func _pasar(a: Paso) -> void:
	paso = a
	_t = 0.0


func _physics_process(delta: float) -> void:
	if paso == Paso.NADA:
		return
	_t += delta
	match paso:
		Paso.ACERCA:
			var p := to_local(_arana.global_position)
			var va := p.move_toward(Vector3(LUGAR.x, p.y, LUGAR.z), SE_ACERCA * delta)
			_llevar(delta, va, 0.0)
			_filmar_saludo(0.0)
			if Vector2(va.x - LUGAR.x, va.z - LUGAR.z).length() < 0.05 and (_de_frente() or _t > 1.0):
				_pasar(Paso.SALUDA)
		Paso.SALUDA:
			_llevar(delta, LUGAR, AGACHE * smoothstep(0.0, 0.28, _t) * (1.0 - smoothstep(0.75, 1.05, _t)))
			_filmar_saludo(smoothstep(0.0, SALUDA, _t))
			if _t >= DESPIERTA:
				_despertar(clampf((_t - DESPIERTA) / ENCIENDE, 0.0, 1.0))
			if _t >= SALUDA:
				_colgarse()
				_pasar(Paso.SUBE)
		Paso.SUBE:
			_despertar(1.0)
			_subir(delta)
			_telon.modulate.a = smoothstep(VOLTEA + SUBE - CIERRA, VOLTEA + SUBE, _t)
			if _t >= VOLTEA + SUBE + 0.05:
				_pasar(Paso.ESPERA)
				Circulo.vengo_de = get_tree().current_scene.name
				get_tree().change_scene_to_file(destino)


func _llevar(delta: float, lugar: Vector3, agache: float) -> void:
	_arana.caminar_a(delta, to_global(lugar), atan2(-global_basis.z.x, -global_basis.z.z), 0.0, agache)


func _de_frente() -> bool:
	return _arana.global_basis.z.dot(-global_basis.z) > 0.97


func _filmar_saludo(s: float) -> void:
	_filmar(MIRA_SALUDO[0].lerp(MIRA_SALUDO[1], s), to_global(MIRA_A))


func _filmar(desde: Vector3, mira: Vector3) -> void:
	if _camara:
		_camara.filmar(Transform3D(Basis.IDENTITY, to_global(desde)).looking_at(mira), 0.0, CAMARA)


# ---- la estatua

## Se le encienden los ojos y su luz, tiembla y suelta polvo, mientras la sala se oscurece. s va de 0 a 1.
func _despertar(s: float) -> void:
	if not _desperto:
		_desperto = true
		_figura_en = figura.position
		_luz_antes = luz.light_energy
		_encender_ojos()
		_juntar_luces()
		_polvo()
		Sonidos.tocar(self, "portal", 3.0, 0.75)
		get_tree().call_group("camara_accion", "sacudir", 0.12)
	var late := 1.0 + 0.12 * sin(_t * 19.0)
	for i in _halos.size():
		_halos[i].albedo_color.a = HALO_FUERZA[i] * s * late
		_halos[i].grow_amount = HALO[i] * s * late
	luz.light_energy = lerpf(_luz_antes, _luz_antes + LUZ, s) * late
	if aura:
		aura.fuerza = lerpf(1.0, AVIVA, s)
	for l: Light3D in _apagar:
		l.light_energy = _apagar[l] * lerpf(1.0, PENUMBRA, s)
	if _ambiente:
		_ambiente.ambient_light_energy = _ambiente_antes * lerpf(1.0, PENUMBRA, s)
	var tiembla := TIEMBLA * (1.0 - smoothstep(0.5, 1.0, _t)) if paso == Paso.SALUDA else 0.0
	figura.position = _figura_en + Vector3(sin(_t * 71.0), 0, cos(_t * 83.0)) * tiembla


## Los ojos prendidos con el color del jefe (también los de una estatua rota, que estaban apagados), y un halo alrededor.
func _encender_ojos() -> void:
	var brillo := PortalJefe.brillo(color)
	for i in HALO.size():
		var h := StandardMaterial3D.new()
		h.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		h.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		h.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		h.albedo_color = Color(color.lerp(Color.WHITE, 0.2), 0.0)
		h.grow = true
		_halos.append(h)
	_halos[0].next_pass = _halos[1]
	brillo.next_pass = _halos[0]
	PortalJefe.pintar_ojos(figura, brillo)


## Las luces de la sala: todas menos las de las estatuas.
func _juntar_luces() -> void:
	var sala := get_tree().current_scene if get_tree().current_scene else owner
	if not sala:
		return
	for l: Light3D in sala.find_children("*", "DirectionalLight3D", true, false):
		_apagar[l] = l.light_energy
	for a: WorldEnvironment in sala.find_children("*", "WorldEnvironment", true, false):
		_ambiente = a.environment.duplicate()  # el de la escena queda guardado, y oscuro para la próxima vez
		a.environment = _ambiente
		_ambiente_antes = _ambiente.ambient_light_energy


## Polvo y piedritas que se le caen al temblar.
func _polvo() -> void:
	var p := CPUParticles3D.new()
	var piedrita := BoxMesh.new()
	piedrita.size = Vector3(0.12, 0.09, 0.10)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("8a8494").lerp(color, 0.25)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	piedrita.material = m
	p.mesh = piedrita
	p.one_shot = true
	p.explosiveness = 0.35
	p.amount = 46
	p.lifetime = 1.1
	p.direction = Vector3(0, 0.2, 1)
	p.spread = 50.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0, -11, 0)
	p.scale_amount_min = 0.3
	p.scale_amount_max = 1.3
	p.angular_velocity_max = 400.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.9, 1.3, 1.2)
	p.position = _figura_en + Vector3(0, 3.6, 0.6)
	add_child(p)
	p.emitting = true


# ---- la subida

## El hilo le sale de la cola y se pega al techo.
func _colgarse() -> void:
	_parada = _arana.patas.global_transform
	var piso := _arana.global_position
	var r := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(piso + Vector3.UP * 3.0, piso + Vector3.UP * 60.0, TelaranaArana.AL_ESCENARIO))
	_techo = r.position if r else piso + Vector3.UP * Terrario.INTERIOR.size.y
	_arana.telarana.colgar(_techo, r.get("normal", Vector3.DOWN), r.get("collider"), 10.0)
	_arana.patas.colgando = true
	Sonidos.tocar(_arana, "tela_tira", 2.0, 0.9)


## El tirón la da vuelta, con la cabeza para abajo, y el hilo se la lleva cada vez más rápido.
func _subir(delta: float) -> void:
	var patas := _arana.patas
	var vuelta := clampf(_t / VOLTEA, 0.0, 1.0)
	var s := clampf((_t - VOLTEA) / SUBE, 0.0, 1.0)
	if s > 0.0 and _t - delta <= VOLTEA:
		Sonidos.tocar(_arana, "dash", 0.0, 0.85)
	var alto := lerpf(COLGADA, maxf(_techo.y - _arana.global_position.y - BAJO_TECHO, COLGADA), pow(s, 1.9))
	var abajo := _parada.basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2.0)
	var ejes := Basis(_parada.basis.get_rotation_quaternion().slerp(abajo.get_rotation_quaternion(), smoothstep(0.0, 1.0, vuelta)))
	var cola := Vector3(_techo.x, _arana.global_position.y + alto, _techo.z)
	var colgada := cola - abajo * PatasArana.PUNTA_COLA
	patas.pared = Transform3D(ejes, _parada.origin.lerp(colgada, vuelta * (2.0 - vuelta)))
	patas.cae = 1.0 - smoothstep(0.0, 0.8, vuelta)
	patas.abre = 1.0 - smoothstep(0.0, 0.5, s)
	patas.hilo = _techo.y - cola.y
	_arana.descolgar(delta)
	_filmar(MIRA_SUBE, to_global(MIRA_A).lerp(patas.pared.origin, smoothstep(0.0, 0.5, _t)))
