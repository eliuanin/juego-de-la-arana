@tool
class_name Pecera
extends Habitacion
## El marco de una pecera rectangular, por afuera de los vidrios: listones abajo y arriba, esquinas de
## metal, la tapa de vidrio con su marco y la barra de la lámpara cruzada arriba.
## Los postes de las esquinas no van acá: son nodos aparte (Poste1..4) para que se escondan solos si tapan.
## No choca con nada; los choques son las paredes y la tapa de la arena.
## Con la cámara arriba de la pecera (la araña en el techo, mirada desde afuera) la lámpara no se ve y la madera
## de arriba queda translúcida, como lo demás que tapa a la araña.

## Medio ancho y medio fondo de afuera de los vidrios, y el alto del vidrio.
@export var medio := Vector2(49.0, 33.0)
@export var alto := 16.0
## Grueso de los listones.
@export var grueso := 1.3

## Lo que se saca de la vista con la cámara arriba, y lo que queda translúcido.
const LAMPARA := ["lampara", "luz", "lampara_oro", "lampara_patas"]
const MADERA_ARRIBA := ["laca_tapa", "oro_arriba"]
## Desde qué altura la cámara cuenta como arriba de la pecera (un poco antes del borde de arriba del vidrio).
const ANTES_DE_ARRIBA := 0.5

## Si la cámara está arriba de la pecera ahora.
var desde_arriba := false
var _velos: Array[MeshInstance3D] = []


func _init() -> void:
	colores = {
		"laca_negra": ["231a1c", 2.2],
		"oro": ["ae8a3a", 1.6],
		"lampara": ["2b2a2e", 2.2],
		"luz": ["fff1c4", 0.0, true],
		"laca_tapa": ["231a1c", 2.2],
		"oro_arriba": ["ae8a3a", 1.6],
		"lampara_oro": ["ae8a3a", 1.6],
		"lampara_patas": ["231a1c", 2.2],
	}


func _armar() -> void:
	var x := medio.x
	var z := medio.y
	var g := grueso
	# listón de abajo (tapa el borde del piso) y de arriba (donde apoya la tapa)
	for y: Vector2 in [Vector2(-0.5, 1.2), Vector2(alto - 0.2, alto + 1.4)]:
		var laca := "laca_negra" if y.x < 0.0 else "laca_tapa"
		caja(Vector3(-x - g / 2.0, y.x, -z - g / 2.0), Vector3(x + g / 2.0, y.y, -z + g / 2.0), laca)
		caja(Vector3(-x - g / 2.0, y.x, z - g / 2.0), Vector3(x + g / 2.0, y.y, z + g / 2.0), laca)
		caja(Vector3(-x - g / 2.0, y.x, -z), Vector3(-x + g / 2.0, y.y, z), laca)
		caja(Vector3(x - g / 2.0, y.x, -z), Vector3(x + g / 2.0, y.y, z), laca)
	# herrajes dorados en las ocho esquinas, como en los muebles laqueados
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for y: float in [0.35, alto + 0.6]:
				bloque(Vector3(sx * x, y, sz * z), Vector3(g + 0.5, 2.0, g + 0.5), "oro" if y < 1.0 else "oro_arriba")
			bloque(Vector3(sx * x, alto / 2.0, sz * z), Vector3(g + 0.3, 0.5, g + 0.3), "oro")
	# la tapa: marco alrededor y una cruz que la divide en cuatro vidrios
	var arriba := alto + 1.4
	caja(Vector3(-x + g / 2.0, arriba, -0.6), Vector3(x - g / 2.0, arriba + 0.6, 0.6), "laca_tapa")
	caja(Vector3(-0.6, arriba, -z + g / 2.0), Vector3(0.6, arriba + 0.6, z - g / 2.0), "laca_tapa")
	# manija al frente
	for sx: float in [-3.0, 3.0]:
		palo(Vector3(sx, arriba, z - 4.0), Vector3(sx, arriba + 1.6, z - 4.0), 0.5, "oro_arriba")
	palo(Vector3(-3.2, arriba + 1.6, z - 4.0), Vector3(3.2, arriba + 1.6, z - 4.0), 0.55, "oro_arriba")
	# la barra con la lámpara, de lado a lado, sobre dos patas
	var barra := arriba + 4.0
	for sx: float in [-1.0, 1.0]:
		palo(Vector3(sx * (x - 2.0), arriba, -7.0), Vector3(sx * (x - 2.0), barra, -7.0), 0.9, "lampara_patas")
		palo(Vector3(sx * (x - 2.0), arriba, 7.0), Vector3(sx * (x - 2.0), barra, 7.0), 0.9, "lampara_patas")
	caja(Vector3(-x + 1.0, barra, -8.0), Vector3(x - 1.0, barra + 2.2, 8.0), "lampara")
	caja(Vector3(-x + 3.0, barra - 0.15, -6.5), Vector3(x - 3.0, barra + 0.05, 6.5), "luz")
	caja(Vector3(-x + 1.0, barra + 2.2, -8.0), Vector3(x - 1.0, barra + 2.6, -7.2), "lampara_oro")
	caja(Vector3(-x + 1.0, barra + 2.2, 7.2), Vector3(x - 1.0, barra + 2.6, 8.0), "lampara_oro")


func _ready() -> void:
	super()
	desde_arriba = false
	_velos.clear()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var arriba := to_local(cam.global_position).y > alto - ANTES_DE_ARRIBA
	if arriba != desde_arriba:
		mirar_desde_arriba(arriba)
	if arriba:
		var arana := get_tree().get_first_node_in_group("aranas") as Node3D
		if arana:
			for velo in _velos:
				for i in velo.get_surface_override_material_count():
					_centrar(velo.get_surface_override_material(i), arana.global_position + Vector3.UP)


## Con la cámara arriba: la lámpara no se ve y la madera de arriba queda translúcida (su sombra no cambia).
func mirar_desde_arriba(si: bool) -> void:
	desde_arriba = si
	for nombre: String in LAMPARA:
		var malla := malla_de(nombre)
		if malla:
			malla.visible = not si
	for nombre: String in MADERA_ARRIBA:
		var malla := malla_de(nombre)
		if not malla:
			continue
		var velo := malla.get_node_or_null("Velo") as MeshInstance3D
		if not velo and si:
			velo = MeshInstance3D.new()
			velo.name = "Velo"
			velo.mesh = malla.mesh
			velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			velo.set_surface_override_material(0, EstiloMundo.velar(malla.material_override))
			velo.set_instance_shader_parameter("fuerza", Terrario.VELO)
			malla.add_child(velo)
			_velos.append(velo)
		# la original se saca de la vista; el velo es su hijo, así que se dibuja por otra capa
		if not malla.has_meta("capas"):
			malla.set_meta("capas", malla.layers)
		malla.layers = 0 if si else malla.get_meta("capas")
		if velo:
			velo.visible = si
			velo.layers = malla.get_meta("capas")


## La malla de un material de la pecera.
func malla_de(nombre: String) -> MeshInstance3D:
	return get_node_or_null(nombre.capitalize().replace(" ", "")) as MeshInstance3D


func _centrar(m: Material, cuerpo: Vector3) -> void:
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("arana", cuerpo)
	if m and m.next_pass:
		_centrar(m.next_pass, cuerpo)
