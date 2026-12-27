class_name FarolGekko
extends Node3D
## El farol de Yamori, enganchado a la punta de la cola con una cadena (cadena_gekko.gd). Suelto, cuelga y se hamaca solo, siempre para abajo,
## aunque él esté cabeza abajo en el techo. En un golpe lo lleva combate_gekko.gd con llevar(), y la cadena se alarga lo que
## haga falta. También es la única luz de verdad de la arena: la llama crece antes de pegar.

const CAIDA := 70.0
const ROCE := 4.5
## Lo más rápido que puede ir suelto: en un salto acompaña a la cola, no da vueltas.
const TOPE := 26.0
## Suelto se hamaca hasta este ángulo y no más (DrSaper: "se tiene que mover un poco menos"). Recién soltado de un golpe
## tarda este rato en calmarse.
const HAMACA := 0.38
const SE_CALMA := 0.45
## Cuánto se separa el fondo del farol de lo que toca, y dónde está su centro desde el nudo.
const HOLGURA := 0.5
const CENTRO := 0.85
const FONDO := 1.45
## Suelto, la cadena vuelve a su largo a esta rapidez.
const RECOGE := 22.0
const LUZ := Color("ffb45a")
## Alumbra parejo y corta de golpe, como todo lo pintado: se ve hasta 3/4 del alcance.
const ENERGIA := 1.5
const ALCANCE := 14.0
const PAPEL := Color(1.25, 1.1, 0.85)
const FURIA := Color(1.9, 0.75, 0.32)
## Cuando lo que viene no se desvía, el papel y la luz se ponen rojos.
const PELIGRO := Color(2.0, 0.16, 0.10)
const LUZ_PELIGRO := Color("ff3a22")

## De 0 a 1: cuánto creció la llama. Es el aviso de que viene un golpe con el farol.
var llama := 0.0
## De 0 a 1: cuánto se puso rojo.
var peligro := 0.0
var prendido := true
## Dónde está el nudo de arriba del farol, en el mundo.
var lugar := Vector3.ZERO
## De la punta de la cola al nudo, y su largo de siempre.
var largo := 1.0
var corta := 1.0
var cadena := CadenaGekko.new()

var _antes := Vector3.ZERO
var _llevado := false
var _inquieto := 0.0        # de 1 a 0 desde que un golpe lo soltó
var _huesos: Skeleton3D
var _punta: int
var _soga: int
var _farol: int
var _papel := StandardMaterial3D.new()
var _luz := OmniLight3D.new()
var _brillo := 0.0
var _rojo := 0.0
var _t := 0.0


func armar(huesos: Skeleton3D, papel: MeshInstance3D) -> void:
	_huesos = huesos
	_punta = huesos.find_bone("cola7")
	_soga = huesos.find_bone("soga")
	_farol = huesos.find_bone("cuelga")
	corta = huesos.get_bone_rest(_farol).origin.length()
	largo = corta
	_papel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_papel.albedo_texture = (papel.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
	papel.material_override = _papel
	papel.extra_cull_margin = 4.0  # se aleja del cuerpo: si no, de cerca desaparece
	papel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_luz.light_color = LUZ
	_luz.omni_range = ALCANCE
	_luz.omni_attenuation = 0.0
	_luz.top_level = true
	add_child(_luz)
	cadena.armar(huesos)
	add_child(cadena)
	plantar()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY


## La punta de la cola, de donde sale la cadena.
func nace() -> Vector3:
	return _huesos.global_transform * (_huesos.get_bone_global_pose(_punta) * _huesos.get_bone_rest(_soga).origin)


func hacia() -> Vector3:
	return (lugar - nace()).normalized() if lugar.distance_squared_to(nace()) > 0.0001 else Vector3.DOWN


## El medio del farol, en el mundo.
func centro() -> Vector3:
	return lugar + hacia() * CENTRO


func fondo() -> Vector3:
	return lugar + hacia() * FONDO


## Cambió de lugar de golpe: que no salga disparado.
func plantar() -> void:
	lugar = nace() + Vector3.DOWN * corta
	_antes = lugar
	largo = corta
	if cadena.is_inside_tree():
		cadena.plantar(nace(), lugar)


## En este paso el farol va ahí (el centro), y no donde lo lleve su peso.
func llevar(medio: Vector3) -> void:
	var de := nace()
	_antes = lugar
	lugar = medio - (medio - de).normalized() * CENTRO
	largo = maxf(de.distance_to(lugar), corta * 0.5)
	_llevado = true
	_inquieto = 1.0


## El chicotazo: con la cola ya apuntando, el farol sale de atrás de la punta, pasa por arriba y cae en el blanco, siempre a
## cadena de la cola. desde: dónde estaba el centro visto desde la punta. k: de 0 a 1.
func chicotear(desde: Vector3, blanco: Vector3, k: float) -> void:
	var va := blanco - nace()
	var arriba := (Vector3.UP + (va * Vector3(1, 0, 1)).normalized() * 0.35).normalized() * (desde.length() + va.length()) * 0.5
	llevar(nace() + desde.slerp(arriba, k).slerp(arriba.slerp(va, k), k))


## Un paso. Se llama después de posar el cuerpo.
func pasar(delta: float) -> void:
	_t += delta
	if not _llevado:
		_caer(delta)
	_llevado = false
	_posar()
	cadena.pasar(delta, nace(), lugar)
	_brillo = lerpf(_brillo, llama if prendido else -1.0, 1.0 - exp(-16.0 * delta))
	_rojo = lerpf(_rojo, peligro, 1.0 - exp(-14.0 * delta))
	var titila := 1.0 + 0.05 * sin(_t * 13.0) + 0.04 * sin(_t * 21.7 + 1.0)
	_papel.albedo_color = PAPEL.lerp(FURIA, maxf(_brillo, 0.0)) if _brillo >= 0.0 else PAPEL.lerp(Color(0.32, 0.29, 0.30), -_brillo)
	_papel.albedo_color = _papel.albedo_color.lerp(PELIGRO, _rojo)
	_luz.light_color = LUZ.lerp(LUZ_PELIGRO, _rojo)
	_luz.global_position = centro()
	_luz.light_energy = ENERGIA * maxf(1.0 + _brillo * (1.1 if _brillo > 0.0 else 1.0), 0.0) * titila
	_luz.omni_range = ALCANCE * (1.0 + 0.25 * maxf(_brillo, 0.0))
	_luz.visible = _brillo > -0.97


func _caer(delta: float) -> void:
	var ahora := lugar
	lugar += (lugar - _antes).limit_length(TOPE * delta) * exp(-ROCE * delta) + Vector3.DOWN * CAIDA * delta * delta
	_antes = ahora
	largo = move_toward(largo, corta, RECOGE * delta)
	_inquieto = move_toward(_inquieto, 0.0, delta / SE_CALMA)
	var de := nace()
	var cuelga := (lugar - de).normalized()
	var tope := lerpf(HAMACA, PI, _inquieto)
	var abre := cuelga.angle_to(Vector3.DOWN)
	if abre > tope:
		var eje := Vector3.DOWN.cross(cuelga)
		eje = eje.normalized() if eje.length() > 0.001 else Vector3.RIGHT
		lugar = de + Vector3.DOWN.rotated(eje, tope) * (lugar - de).length()
	for i in 2:
		var d := lugar - de
		if d.length() > largo or d.length() < largo * 0.9:
			lugar = de + d.normalized() * clampf(d.length(), largo * 0.9, largo)
		# el fondo no atraviesa el piso ni las paredes
		var baja := lugar + (lugar - de).normalized() * FONDO
		lugar += baja.clamp(Terrario.INTERIOR.position + Vector3(HOLGURA, 0.05, HOLGURA), Terrario.INTERIOR.end - Vector3.ONE * HOLGURA) - baja


## El farol cuelga en la línea de la cadena, sin deformarse.
func _posar() -> void:
	var al_cuerpo := _huesos.global_transform.affine_inverse()
	var punta := _huesos.get_bone_global_pose(_punta)
	var de := punta * _huesos.get_bone_rest(_soga).origin
	var d := al_cuerpo * lugar - de
	var lejos := maxf(d.length(), 0.01)
	var y := d / lejos
	var x := y.cross(punta.basis.z if absf(y.dot(punta.basis.z.normalized())) < 0.9 else punta.basis.x).normalized()
	var va := punta.affine_inverse() * Transform3D(Basis(x, y, x.cross(y)), de)
	_huesos.set_bone_pose_position(_soga, va.origin)
	_huesos.set_bone_pose_rotation(_soga, va.basis.get_rotation_quaternion())
	_huesos.set_bone_pose_position(_farol, Vector3(0, lejos, 0))
	_huesos.set_bone_pose_rotation(_farol, Quaternion.IDENTITY)
