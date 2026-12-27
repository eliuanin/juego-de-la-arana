class_name Circulo
extends Node3D
## Círculo en el piso que lleva a otra escena cuando la araña se queda parada encima.

@export_file("*.tscn") var destino: String
@export var texto := ""
@export var color := Color("ff4fd8")
## A qué altura va el texto.
@export var alto_texto := 2.3

## La escena de la que se salió por el último círculo o boca: boca.gd la mira para saber si la araña aparece por ahí.
static var vengo_de := ""

const RADIO := 1.4
## Cuánto hay que quedarse, para no entrar sin querer al pasar corriendo.
const ESPERA := 0.8

var _parada := 0.0
var _saliendo := false
var _relleno: MeshInstance3D


func _ready() -> void:
	_cilindro(RADIO, 0.05, Color(color, 0.6), 0.06)
	_cilindro(RADIO, 1.6, Color(color, 0.25), 0.8)
	_relleno = _cilindro(RADIO, 0.05, color, 0.1)
	_relleno.scale = Vector3(0.25, 1, 0.25)
	var cartel := Label3D.new()
	cartel.text = texto
	cartel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cartel.font_size = 96
	cartel.outline_size = 28
	cartel.pixel_size = 0.006
	cartel.position.y = alto_texto
	add_child(cartel)


## El centro se llena mientras la araña está parada encima. Si se va, se vacía.
func _physics_process(delta: float) -> void:
	if _saliendo:
		return
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	var encima := false
	if arana and not arana.en_aire:
		var d := arana.global_position - global_position
		encima = Vector2(d.x, d.z).length() < RADIO and absf(d.y) < 1.0
	_parada = clampf(_parada + (delta if encima else -2.0 * delta), 0.0, ESPERA)
	var lleno := lerpf(0.25, 1.0, _parada / ESPERA)
	_relleno.scale = Vector3(lleno, 1, lleno)
	if _parada >= ESPERA:
		_saliendo = true
		Sonidos.tocar(self, "portal")
		vengo_de = get_tree().current_scene.name
		get_tree().change_scene_to_file(destino)


func _cilindro(radio: float, alto: float, tono: Color, altura: float) -> MeshInstance3D:
	var malla := CylinderMesh.new()
	malla.top_radius = radio
	malla.bottom_radius = radio
	malla.height = alto
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = tono
	if tono.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.material_override = m
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.position.y = altura
	add_child(nodo)
	return nodo
