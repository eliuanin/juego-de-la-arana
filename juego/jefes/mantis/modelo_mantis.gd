class_name ModeloMantis
extends Node3D
## El cuerpo que se ve: viste mantis.glb al estilo del juego, pasa el reposo y le suma encima la mirada, los
## pasos para girar en el lugar y el sacudón cuando le pegan. También arma la fase 2: se le caen los brazos,
## los ojos se ponen rojos, crece y de la espalda le salen las hoces fantasma. No sabe nada de pelear.
## Los modelos se hacen en jefes/mantis/fuentes.

const HOCES := preload("res://jefes/mantis/hoces.glb")
const FANTASMA := preload("res://jefes/mantis/hoz_fantasma.gdshader")
const HALO := preload("res://jefes/mantis/hoz_halo.gdshader")
const TINTA := 2.4
const TAMANO_FASE2 := 1.25
const OJOS_ROJOS := Color(1.0, 0.07, 0.05)
const VIOLETA := Color("8a3ffc")
## Las capas del resplandor, de adentro para afuera: grosor, fuerza y color. La primera hace de contorno.
const CAPAS := [[0.022, 1.0, Color("d8b4ff")], [0.06, 0.34, Color("6a2be0")], [0.13, 0.17, Color("6a2be0")], [0.23, 0.09, Color("6a2be0")]]
const LUZ := 0.9
## Cuánto se levantan los codos vacíos para que las mangas cuelguen.
const MANGAS := 0.75
## Hasta dónde gira la cabeza para seguirla, y qué tan rápido.
const CABEZA_GIRO := 0.8
const CABEZA_RAPIDEZ := 3.0
## Los pasos para girar en el lugar: cuánto levanta las patas y cuántas vueltas del paso por segundo.
const PASO_ALTO := 0.22
const PASO_RITMO := 2.2
## Cuánto se dobla para atrás cuando le pegan.
const ENCAJE := 0.14

## Está girando el cuerpo: da pasos.
var girando := false
## Hacia dónde mira, en el mundo. INF: de frente.
var mirar_a := Vector3.INF

var _huesos: Skeleton3D
var _animacion: AnimationPlayer
var _ojos: MeshInstance3D
var _brazos: Array[MeshInstance3D] = []
var _hoces: Node3D
var _vuelan: AnimationPlayer
var _luces: Array[OmniLight3D] = []
var _hueso := {}
var _giro := 0.0
var _paso := 0.0
var _anda := 0.0
var _encaje := 0.0
var _sin_brazos := false
var _vencida := 0.0


func _ready() -> void:
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	_animacion = find_children("*", "AnimationPlayer", true, false)[0]
	for nombre: String in ["pecho", "cabeza", "coxa_L", "coxa_R", "musloM_L", "musloM_R", "musloT_L", "musloT_R"]:
		_hueso[nombre] = _huesos.find_bone(nombre)
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	_correr(_animacion, "reposo")
	_armar_hoces()


func _process(delta: float) -> void:
	_huesos.reset_bone_poses()  # los gestos se suman a la animación, no a los del cuadro anterior
	_animacion.advance(delta)
	_gestos(delta)
	if _hoces.visible:
		_vuelan.advance(delta)
		_poner_hoces()


## Lo que queda de los brazos cae al piso, uno para cada lado, y se deshace.
func soltar_brazos() -> void:
	if _sin_brazos:
		return
	_sin_brazos = true
	for lado: float in [1.0, -1.0]:
		_tirar_brazo(lado)
	for m in _brazos:
		m.hide()


## Las hoces crecen desde la espalda mientras ella se agranda y se le encienden los ojos.
func sacar_hoces(tarda := 0.45) -> void:
	_hoces.show()
	(_ojos.material_override as StandardMaterial3D).albedo_color = OJOS_ROJOS
	var t := create_tween().set_parallel()
	t.tween_property(self, "scale", Vector3.ONE * TAMANO_FASE2, tarda)
	t.tween_method(_abrir, 0.02, 1.0, tarda).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## La fase 2 ya puesta, sin la transformación.
func en_fase2() -> void:
	_sin_brazos = true
	for m in _brazos:
		m.hide()
	_hoces.show()
	(_ojos.material_override as StandardMaterial3D).albedo_color = OJOS_ROJOS
	scale = Vector3.ONE * TAMANO_FASE2
	_abrir(1.0)


func encajar(fuerza := 1.0) -> void:
	_encaje = minf(fuerza, 1.5)


## Vencida: se le apagan las hoces y los ojos, y baja la cabeza.
func caer() -> void:
	mirar_a = Vector3.INF
	girando = false
	var t := create_tween().set_parallel()
	t.tween_property(self, "_vencida", 1.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_ojos.material_override, "albedo_color", Color(0.12, 0.10, 0.12), 1.0)
	t.tween_method(_abrir, 1.0, 0.02, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(_hoces.hide)


func _gestos(delta: float) -> void:
	var meta := 0.0
	if mirar_a.is_finite():
		var l := to_local(mirar_a)
		meta = clampf(atan2(l.x, l.z), -CABEZA_GIRO, CABEZA_GIRO)
	_giro = move_toward(_giro, meta, CABEZA_RAPIDEZ * delta * maxf(absf(meta - _giro), 0.15))
	_girar("cabeza", Quaternion(Vector3.UP, _giro) * Quaternion(Vector3.RIGHT, 0.7 * _vencida))
	_encaje = move_toward(_encaje, 0.0, delta * 4.0)
	_girar("pecho", Quaternion(Vector3.LEFT, ENCAJE * _encaje) * Quaternion(Vector3.RIGHT, 0.45 * _vencida))
	if _sin_brazos:
		for lado: String in ["coxa_L", "coxa_R"]:
			_girar(lado, Quaternion(Vector3.RIGHT, MANGAS))
	# los pasos: levanta de a dos patas cruzadas
	_anda = move_toward(_anda, float(girando), delta * 6.0)
	_paso = fmod(_paso + delta * TAU * PASO_RITMO, TAU)
	for pata: Array in [["musloM_L", 1.0, 0.0], ["musloT_R", -1.0, 0.0], ["musloM_R", -1.0, PI], ["musloT_L", 1.0, PI]]:
		_girar(pata[0], Quaternion(Vector3.BACK, pata[1] * PASO_ALTO * _anda * maxf(sin(_paso + pata[2]), 0.0)))


## Suma un giro, en los ejes del modelo, al que dejó la animación.
func _girar(nombre: String, giro: Quaternion) -> void:
	var b: int = _hueso[nombre]
	var g := _huesos.get_bone_global_rest(b).basis.get_rotation_quaternion()
	_huesos.set_bone_pose_rotation(b, _huesos.get_bone_pose_rotation(b) * (g.inverse() * giro * g))


func _correr(anima: AnimationPlayer, nombre: String) -> void:
	anima.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	anima.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL  # para sumarle los gestos
	anima.play(nombre)
	anima.advance(0.0)


func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	if original.resource_name == "ojos":  # brillan solos
		_ojos = malla
		var brillo := StandardMaterial3D.new()
		brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		brillo.albedo_texture = original.albedo_texture
		malla.material_override = brillo
	else:
		malla.material_override = EstiloComic.pintura(original.albedo_texture)
	EstiloComic.agregar_tinta_animada(malla, TINTA, 9.0)
	if original.resource_name == "patas":
		_brazos = [malla, malla.get_parent().get_node(NodePath(malla.name + "_tinta"))]


func _armar_hoces() -> void:
	_hoces = HOCES.instantiate()
	_huesos.add_child(_hoces)
	var malla: MeshInstance3D = _hoces.find_children("*", "MeshInstance3D", true, false)[0]
	var cuerpo := ShaderMaterial.new()
	cuerpo.shader = FANTASMA
	malla.material_override = cuerpo
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for capa: Array in CAPAS:
		var halo := MeshInstance3D.new()
		halo.mesh = malla.mesh
		halo.skin = malla.skin
		var h := ShaderMaterial.new()
		h.shader = HALO
		h.set_shader_parameter("grosor", capa[0])
		h.set_shader_parameter("fuerza", capa[1])
		h.set_shader_parameter("color", capa[2])
		h.render_priority = -1
		halo.material_override = h
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malla.get_parent().add_child(halo)
		halo.skeleton = malla.skeleton
	for lado: float in [1.0, -1.0]:
		var luz := OmniLight3D.new()
		luz.light_color = VIOLETA
		luz.omni_range = 9.0
		luz.position = Vector3(1.3 * lado, 3.5, -1.1)
		add_child(luz)
		_luces.append(luz)
	_vuelan = _hoces.find_children("*", "AnimationPlayer", true, false)[0]
	_correr(_vuelan, "flotar")
	_abrir(0.02)
	_hoces.hide()


var _abierto := 0.02


## De casi 0 a 1: cuánto salieron las hoces. Crecen desde donde nacen, en la espalda.
func _abrir(cuanto: float) -> void:
	_abierto = maxf(cuanto, 0.02)
	for luz in _luces:
		luz.light_energy = LUZ * clampf((_abierto - 0.02) / 0.98, 0.0, 1.0)
		luz.visible = _abierto > 0.03
	_poner_hoces()


func _poner_hoces() -> void:
	var b: int = _hueso["pecho"]
	var reposo := _huesos.get_bone_global_rest(b)
	var nace := reposo.origin
	_hoces.transform = _huesos.get_bone_global_pose(b) * reposo.affine_inverse() \
		* Transform3D(Basis.from_scale(Vector3.ONE * _abierto), nace * (1.0 - _abierto))


## Corta de la malla el brazo de ese lado, tal como está ahora, y lo deja caer.
func _tirar_brazo(lado: float) -> void:
	var datos := _brazos[0].mesh.surface_get_arrays(0)
	_congelar(datos)
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var tris: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	var suyos := PackedInt32Array()
	var medio := Vector3.ZERO
	for i in range(0, tris.size(), 3):
		if puntos[tris[i]].x * lado > 0.0:
			suyos.append_array([tris[i], tris[i + 1], tris[i + 2]])
			medio += puntos[tris[i]]
	if suyos.is_empty():
		return
	medio /= suyos.size() / 3.0
	for i in puntos.size():
		puntos[i] -= medio
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_INDEX] = suyos
	datos[Mesh.ARRAY_BONES] = null
	datos[Mesh.ARRAY_WEIGHTS] = null
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var brazo := MeshInstance3D.new()
	brazo.mesh = malla
	brazo.material_override = _brazos[0].material_override
	brazo.top_level = true
	add_child(brazo)
	brazo.global_transform = _huesos.global_transform * Transform3D(Basis.IDENTITY, medio)
	EstiloComic.agregar_tinta(brazo, 0, TINTA, 9.0)
	var piso := global_position.y + 0.16
	var cae := brazo.global_position + global_basis.orthonormalized() * Vector3(0.45 * lado, 0, 0.55)
	var t := brazo.create_tween()
	t.set_parallel()
	t.tween_property(brazo, "global_position:x", cae.x, 0.5)
	t.tween_property(brazo, "global_position:z", cae.z, 0.5)
	t.tween_property(brazo, "global_position:y", piso, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(brazo, "rotation", brazo.rotation + Vector3(1.35, 0.5 * lado, 0.3 * lado), 0.5)
	t.chain().tween_callback(Sonidos.tocar.bind(self, "golpe_caparazon"))
	t.chain().tween_interval(3.0)
	t.chain().tween_property(brazo, "scale", Vector3.ONE * 0.01, 0.6)
	t.chain().tween_callback(brazo.queue_free)


## Deja la malla de los brazos quieta en la pose de ahora, en los ejes del esqueleto.
func _congelar(datos: Array) -> void:
	var piel := _brazos[0].skin
	var mueve: Array[Transform3D] = []
	for i in piel.get_bind_count():
		var b := piel.get_bind_bone(i)
		if b < 0:
			b = _huesos.find_bone(piel.get_bind_name(i))
		mueve.append(_huesos.get_bone_global_pose(b) * piel.get_bind_pose(i))
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = datos[Mesh.ARRAY_NORMAL]
	var huesos: PackedInt32Array = datos[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = datos[Mesh.ARRAY_WEIGHTS]
	var por_punto := huesos.size() / puntos.size()
	for i in puntos.size():
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		for k in range(i * por_punto, (i + 1) * por_punto):
			if pesos[k] > 0.0:
				p += mueve[huesos[k]] * puntos[i] * pesos[k]
				n += mueve[huesos[k]].basis * normales[i] * pesos[k]
		puntos[i] = p
		normales[i] = n.normalized()
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_NORMAL] = normales
