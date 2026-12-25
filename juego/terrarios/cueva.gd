class_name Cueva
extends Arena
## La sala de los portales, adentro de la madriguera del terrario: redonda, con un portal y una estatua por jefe.
## Para sumar un jefe: hacer su estatua (terrario/fuentes/cueva/estatuas.py) y agregar otro PortalJefe adentro de
## "Portales" en cueva.tscn. No hace falta ubicarlo: se reparten solos contra la pared, en el orden de la escena,
## con los del medio enfrente de donde aparece la araña. La salida queda del otro lado.

## Como en terrario/fuentes/cueva/cueva.py.
const RADIO := 22.0
## A qué distancia del centro va cada círculo.
const LEJOS := 12.6
## Ángulo entre dos portales vecinos mientras sobra lugar, y el que queda libre para la salida (grados).
const SEPARA := 45.0
const LIBRE := 56.0
## Con más jefes que estos, las estatuas se tocan: hay que agrandar la sala.
const ENTRAN := 11

## La cáscara de la sala se ve solo desde adentro: si la cámara queda del otro lado de la pared, no tapa.
static var _un_lado: Shader


func _ready() -> void:
	super()
	_repartir()
	var cascara := EstiloMundo.material("roca_cueva").duplicate() as ShaderMaterial
	if not _un_lado:
		_un_lado = Shader.new()
		_un_lado.code = EstiloMundo.MUNDO.code.replace("cull_disabled", "cull_back")
	cascara.shader = _un_lado
	cascara.next_pass = null
	cascara.set_shader_parameter("facetas", false)
	cascara.set_shader_parameter("color", Color("8f8296"))
	for malla: MeshInstance3D in $Modelo/Sala.find_children("*", "MeshInstance3D", true, false):
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in malla.mesh.get_surface_count():
			if malla.mesh.surface_get_material(i).resource_name == "cascara":
				malla.set_surface_override_material(i, cascara)


func _repartir() -> void:
	var portales := $Portales.get_children()
	if portales.size() > ENTRAN:
		push_warning("En la cueva entran %d jefes sin que se toquen las estatuas" % ENTRAN)
	var paso := minf(SEPARA, (360.0 - LIBRE) / maxi(portales.size(), 1))
	for i in portales.size():
		var giro := deg_to_rad((portales.size() - 1) / 2.0 - i) * paso
		(portales[i] as Node3D).transform = Transform3D(Basis(Vector3.UP, giro), Vector3(0, 0, -LEJOS).rotated(Vector3.UP, giro))


## Las estatuas y la salida se ponen translúcidas si tapan a la araña. La sala y las telas, no.
func _juntar_piezas() -> void:
	for portal: PortalJefe in $Portales.get_children():
		_sumar_pieza(portal.figura, "", true, false)
	_sumar_pieza($Modelo/Tunel, "", true, false)


## No tiene marco: es una cueva.
func _marcos() -> Array[Node]:
	return []
