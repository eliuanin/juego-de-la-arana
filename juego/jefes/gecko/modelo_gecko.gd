class_name ModeloGecko
extends Node3D
## El cuerpo que se ve de Yamori: viste gecko.glb al estilo del juego, pasa sus animaciones, y les suma encima la mirada y
## el farol. No sabe nada de pelear. El modelo y los movimientos se hacen en jefes/gecko/fuentes.

const TINTA := 2.4
const OJOS := Color(1.15, 1.0, 0.82)
## Cuánto avanza en una vuelta de la animación de andar, y desde qué velocidad camina.
const VUELTA := 4.0
const CAMINA := 0.3
## Girando en el lugar también mueve las patas: a cuánta velocidad equivale cada radián por segundo.
const GIRANDO := 1.9
## Hasta dónde gira la cabeza para seguirla: al costado, y para arriba y abajo. Y qué tan rápido.
const MIRA := Vector2(1.15, 0.8)
const MIRA_RAPIDEZ := 11.0

## La velocidad sobre la superficie donde está, en el mundo.
var velocidad := Vector3.ZERO
var rapidez := 1.0
## Hacia dónde mira, en el mundo. INF: donde diga la animación.
var mirar_a := Vector3.INF
var farol := FarolGecko.new()
var temblor := 0.0
var lengua := LenguaGecko.new()

var _huesos: Skeleton3D
var _animacion: AnimationPlayer
var _cuello: int
var _cabeza: int
var _gesto := ""            # la animación que manda; vacío, camina o descansa
var _vista := Vector2.ZERO
var _frente := Basis.IDENTITY


func _ready() -> void:
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	_animacion = find_children("*", "AnimationPlayer", true, false)[0]
	_cuello = _huesos.find_bone("cuello")
	_cabeza = _huesos.find_bone("cabeza")
	for nombre: String in ["reposo", "andar", "aire", "cuelga", "mareado"]:
		_animacion.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	_animacion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL  # para sumarle la mirada y el farol
	_animacion.play("reposo")
	_animacion.advance(0.0)
	var papel: MeshInstance3D
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if malla.name == "papel":
			papel = malla
		else:
			_vestir(malla)
	add_child(farol)
	farol.armar(_huesos, papel)
	lengua.modelo = self
	add_child(lengua)


func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	malla.extra_cull_margin = 4.0
	if malla.name == "ojos":
		var brillo := StandardMaterial3D.new()
		brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		brillo.albedo_texture = original.albedo_texture
		brillo.albedo_color = OJOS
		malla.material_override = brillo
	else:
		malla.material_override = EstiloComic.pintura(original.albedo_texture)
	EstiloComic.agregar_tinta_animada(malla, TINTA, 9.0)


## Hace un gesto. Al terminar se queda en la última pose, hasta que se lo suelte con descansar(). en: que dure justo eso.
func hacer(nombre: String, mezcla := 0.1, desde := 0.0, en := 0.0) -> void:
	_gesto = nombre
	_animacion.stop(true)
	_animacion.play(nombre, mezcla, dura(nombre) / en if en > 0.0 else 1.0)
	_animacion.seek(desde, false)


func descansar(mezcla := 0.2) -> void:
	if _gesto:
		_gesto = ""
		_animacion.play("reposo", mezcla)


func dura(nombre: String) -> float:
	return _animacion.get_animation(nombre).length


func haciendo() -> String:
	return _gesto


## Un paso: lo llama gecko.gd en cada cuadro de física, después de moverlo.
func pasar(delta: float) -> void:
	if delta <= 0.0:
		return
	var gira := (_frente.inverse() * global_basis).get_rotation_quaternion().get_angle() / delta
	_frente = global_basis
	var ritmo := rapidez
	if not _gesto:
		var va := velocidad.length() + (gira * GIRANDO if gira < 12.0 else 0.0)
		if va > CAMINA:
			if _animacion.current_animation != "andar":
				_animacion.play("andar", 0.08)
			ritmo = va / VUELTA * dura("andar") * (-1.0 if velocidad.dot(global_basis.z) < -0.5 * velocidad.length() - 0.1 else 1.0)
		elif _animacion.current_animation != "reposo":
			_animacion.play("reposo", 0.14)
	_animacion.advance(delta * ritmo)
	position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * temblor
	_mirar(delta)
	farol.pasar(delta)


func _mirar(delta: float) -> void:
	var meta := Vector2.ZERO
	if mirar_a.is_finite():
		var d := to_local(mirar_a) - Vector3(0, 1.1, 2.0)
		if d.z > -absf(d.x):  # lo que tiene atrás no lo sigue
			meta = Vector2(clampf(atan2(d.x, maxf(d.z, 0.2)), -MIRA.x, MIRA.x), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -MIRA.y, MIRA.y))
	_vista = _vista.lerp(meta, 1.0 - exp(-MIRA_RAPIDEZ * delta))
	if _vista.length() < 0.01:
		return
	for h: Array in [[_cuello, 0.4], [_cabeza, 0.6]]:
		var padre := _huesos.get_bone_global_pose(_huesos.get_bone_parent(h[0])).basis.orthonormalized()
		var giro := Basis(Vector3.UP, _vista.x * h[1]) * Basis(Vector3.RIGHT, _vista.y * h[1])
		_huesos.set_bone_pose_rotation(h[0], (padre.inverse() * giro * padre).get_rotation_quaternion() * _huesos.get_bone_pose_rotation(h[0]))


## Se pasa la lengua por el ojo: "parte" es cuánto va, de 0 a 1.
func lamer(parte: float) -> void:
	lengua.lamer(parte)


## Un punto pegado a la cabeza, dado como está en el modelo parado y quieto (+Z el hocico), en el mundo.
func punto_cabeza(p: Vector3) -> Vector3:
	return _huesos.global_transform * (_huesos.get_bone_global_pose(_cabeza) * (_huesos.get_bone_global_rest(_cabeza).affine_inverse() * p))


## Dónde está un hueso, en el mundo.
func hueso(nombre: String) -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone(nombre)).origin
