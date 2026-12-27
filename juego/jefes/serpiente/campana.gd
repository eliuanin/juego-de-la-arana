class_name CampanaKiyohime
extends Node3D
## La campana de cobre que Kiyohime abraza: la pantalla caída de su lámpara. Viste campana.glb y le pone su choque.
## Adentro sigue prendida: la luz sale por las ventanas y late despacio, como si respirara con ella.

const TINTA := 2.4
const RADIO := 2.1
const ALTO := 7.0
## La luz de adentro: su color, cuánto alumbra alrededor y hasta dónde, y cada cuántos segundos late.
const LUZ := Color(1.0, 0.58, 0.24)
const LUZ_FUERZA := 2.4
const LUZ_ALCANCE := 9.0
const LATE := 4.2
## La tapa de luz de la boca (lumbre() en piezas_kiyohime.py) y el foquito del fondo: radio y altura.
const BOCA_LUZ := Vector2(1.70, 0.3)
const FOQUITO := Vector2(0.55, 6.3)
## El reflejo del metal.
const BRILLO := 0.55
const BRILLO_CORTE := 0.90

## Cuánto brilla: 1 es lo normal. Un campanazo la puede subir.
var calor := 1.0
## Su choque.
var cuerpo: StaticBody3D
var _tiempo := 0.0
var _lumbre := StandardMaterial3D.new()
var _luz := OmniLight3D.new()


func _ready() -> void:
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var pintura := (malla.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
		if malla.name == "lumbre":
			_lumbre.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_lumbre.cull_mode = BaseMaterial3D.CULL_DISABLED
			_lumbre.albedo_texture = pintura
			malla.material_override = _lumbre
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		malla.material_override = EstiloComic.pintura(pintura, Color.WHITE, BRILLO, BRILLO_CORTE)
		EstiloComic.agregar_tinta(malla, 0, TINTA, 14.0)
	_luz.light_color = LUZ
	_luz.omni_range = LUZ_ALCANCE
	_luz.position.y = ALTO * 0.75
	add_child(_luz)
	var choque := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = RADIO
	forma.height = ALTO
	choque.shape = forma
	choque.position.y = ALTO / 2.0
	cuerpo = StaticBody3D.new()
	cuerpo.add_child(choque)
	add_child(cuerpo)


func _process(delta: float) -> void:
	_tiempo += delta
	var late := calor * (0.88 + 0.12 * sin(_tiempo * TAU / LATE))
	_lumbre.albedo_color = Color(late, late, late)
	_luz.light_energy = LUZ_FUERZA * late


## Acostada se le ve el fondo: la luz de la boca, que es una tapa, pasa a ser lo que hay adentro. Un foquito.
func destapar() -> void:
	var malla := find_child("lumbre", true, false) as MeshInstance3D
	var partes := malla.mesh.surface_get_arrays(0)
	var puntos: PackedVector3Array = partes[Mesh.ARRAY_VERTEX]
	for i in puntos.size():
		var p := puntos[i]
		if Vector2(p.x, p.z).length() < BOCA_LUZ.x + 0.02 and absf(p.y - BOCA_LUZ.y) < 0.02:
			puntos[i] = Vector3(p.x * FOQUITO.x / BOCA_LUZ.x, FOQUITO.y, p.z * FOQUITO.x / BOCA_LUZ.x)
	partes[Mesh.ARRAY_VERTEX] = puntos
	var nueva := ArrayMesh.new()
	nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes)
	malla.mesh = nueva


## Si choca o no: mientras se cae no empuja a nadie.
func chocar(si: bool) -> void:
	cuerpo.collision_layer = 1 if si else 0
