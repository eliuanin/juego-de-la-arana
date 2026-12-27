class_name ArenaVacia
extends Arena
## Una pecera sin nada: piso liso, vidrios, tapa y luz pareja. Es para mirar y probar a un jefe nuevo antes de hacerle
## su terrario. Se arma sola del tamaño de "interior", que se cambia en la escena de cada jefe sin tocar esta.

const PISO := Color("50555f")
const PARED := 1.0
const TAPA := 0.5
## Cuánta mesa se ve alrededor.
const MESA := 28.0
const MESA_ALTO := 3.0
## La base del marco (marco_tatami.gd), que es donde apoya.
const BASE_MARCO := -2.3
const GRUESO_MARCO := 1.6

const VIDRIO := preload("res://terrarios/vidrio.gdshader")
const MESA_SOMBRA := preload("res://terrarios/mantis/mesa_tatami.gdshader")
const TABLA := preload("res://terrarios/escorpion/tabla.png")


func _enter_tree() -> void:
	super()
	if not $Modelo.has_node("Piso"):
		_armar()


func _armar() -> void:
	var medio := Vector2(interior.size.x, interior.size.z) / 2.0
	var alto := interior.size.y
	var ancho := interior.size + Vector3(PARED, 0, PARED) * 2.0

	var piso := _choque("Piso", Vector3(0, -PARED / 2.0, 0), Vector3(ancho.x, PARED, ancho.z))
	var pintura := ShaderMaterial.new()
	pintura.shader = EstiloMundo.MUNDO
	pintura.set_shader_parameter("color", PISO)
	piso.material = pintura

	var vidrio := ShaderMaterial.new()
	vidrio.shader = VIDRIO
	vidrio.set_shader_parameter("suciedad", 0.0)
	for lado: Array in [["Fondo", Vector3.FORWARD], ["Frente", Vector3.BACK], ["Izquierda", Vector3.LEFT], ["Derecha", Vector3.RIGHT]]:
		var afuera: Vector3 = lado[1]
		var a_lo_largo := afuera.x == 0.0
		var lejos := medio.y if a_lo_largo else medio.x
		var pared := _choque("Pared" + lado[0], afuera * (lejos + PARED / 2.0) + Vector3.UP * alto / 2.0,
				Vector3(ancho.x, alto, PARED) if a_lo_largo else Vector3(PARED, alto, interior.size.z))
		pared.layers = 0
		_hoja(pared, -afuera * PARED / 2.0, Vector2((medio.x if a_lo_largo else medio.y) * 2.0, alto), Basis.looking_at(afuera), vidrio)
	var tapa := _choque("Tapa", Vector3.UP * (alto + TAPA / 2.0), Vector3(ancho.x, TAPA, ancho.z))
	tapa.layers = 0
	_hoja(tapa, Vector3.DOWN * TAPA / 2.0, medio * 2.0, Basis.looking_at(Vector3.UP, Vector3.BACK), vidrio)

	var marco := MarcoTatami.new()
	marco.name = "Marco"
	marco.medio = medio
	$Afuera.add_child(marco)
	var madera := ShaderMaterial.new()
	madera.shader = MESA_SOMBRA
	madera.set_shader_parameter("tabla", TABLA)
	madera.set_shader_parameter("apoyo", medio + Vector2.ONE * GRUESO_MARCO)
	var tablas := BoxMesh.new()
	tablas.size = Vector3(medio.x * 2.0 + MESA * 2.0, MESA_ALTO, medio.y * 2.0 + MESA * 2.0)
	tablas.material = madera
	var mesa := MeshInstance3D.new()
	mesa.name = "Mesa"
	mesa.mesh = tablas
	mesa.position.y = BASE_MARCO - MESA_ALTO / 2.0
	$Afuera.add_child(mesa)


func _choque(nombre: String, donde: Vector3, medida: Vector3) -> CSGBox3D:
	var c := CSGBox3D.new()
	c.name = nombre
	c.position = donde
	c.size = medida
	c.use_collision = true
	c.collision_layer = 1
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$Modelo.add_child(c)
	return c


func _hoja(de: Node3D, donde: Vector3, medida: Vector2, giro: Basis, material: Material) -> void:
	var plano := QuadMesh.new()
	plano.size = medida
	plano.material = material
	var hoja := MeshInstance3D.new()
	hoja.name = "Vidrio"
	hoja.mesh = plano
	hoja.transform = Transform3D(giro, donde)
	hoja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	de.add_child(hoja)


func suelo_en(_punto: Vector3) -> StringName:
	return &"piedra"
