@tool
class_name Habitacion
extends Node3D
## Un cuarto alrededor de un terrario, armado con formas simples. Todas las piezas de un mismo material
## se juntan en una sola malla, así el cuarto entero son unas pocas llamadas de dibujo (la web lo agradece).
## Cada cuarto pone sus piezas en _armar(), con caja(), cilindro(), esfera() y los demás, en unidades del
## terrario (el piso del terrario está en y = 0). Se ve también en el editor.
## No choca con nada: es decorado de afuera.

const MUNDO := preload("res://estilo/comic_mundo.gdshader")
const TINTA := preload("res://estilo/tinta.gdshader")

## nombre: [color, grosor de la tinta (0 = sin borde), plano (true = no recibe luz: papel iluminado, faroles),
## de un lado (true = se ve solo de frente: paredes y techo, para que la cámara las atraviese desde afuera)]
var colores := {}

var _partes := {}   # material -> SurfaceTool


func _ready() -> void:
	rehacer()


func rehacer() -> void:
	for hijo in get_children():
		if hijo.has_meta("habitacion"):
			remove_child(hijo)
			hijo.free()
	_partes.clear()
	_armar()
	for nombre: String in _partes:
		var st: SurfaceTool = _partes[nombre]
		var malla := MeshInstance3D.new()
		malla.name = nombre.capitalize().replace(" ", "")
		malla.set_meta("habitacion", true)
		malla.mesh = st.commit()
		malla.material_override = _material(nombre)
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(malla)
	_partes.clear()


## Lo pone cada cuarto.
func _armar() -> void:
	pass


static var _un_lado: Shader

func _material(nombre: String) -> Material:
	var c: Array = colores.get(nombre, ["ff00ff", 0.0, false])
	if c.size() > 3 and c[3]:
		if not _un_lado:
			_un_lado = Shader.new()
			_un_lado.code = MUNDO.code.replace("cull_disabled", "cull_back")
		var pared := ShaderMaterial.new()
		pared.shader = _un_lado
		pared.set_shader_parameter("color", Color(c[0]))
		return pared
	if c.size() > 2 and c[2]:
		var liso := StandardMaterial3D.new()
		liso.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		liso.cull_mode = BaseMaterial3D.CULL_DISABLED
		liso.albedo_color = Color(c[0])
		return liso
	var m := ShaderMaterial.new()
	m.shader = MUNDO
	m.set_shader_parameter("color", Color(c[0]))
	if c[1] > 0.0:
		var borde := ShaderMaterial.new()
		borde.shader = TINTA
		borde.set_shader_parameter("grosor", c[1])
		m.next_pass = borde
	return m


func _sumar(malla: Mesh, donde: Transform3D, material: String) -> void:
	if not _partes.has(material):
		var nueva := SurfaceTool.new()
		nueva.begin(Mesh.PRIMITIVE_TRIANGLES)
		_partes[material] = nueva
	var st: SurfaceTool = _partes[material]
	st.append_from(malla, 0, donde)


## Una caja de "desde" a "hasta" (dos esquinas), girada "giro" radianes en el eje Y alrededor de su centro.
func caja(desde: Vector3, hasta: Vector3, material: String, giro := 0.0) -> void:
	var b := BoxMesh.new()
	b.size = (hasta - desde).abs()
	_sumar(b, Transform3D(Basis(Vector3.UP, giro), (desde + hasta) / 2.0), material)


## Una caja por centro y tamaño, con cualquier giro.
func bloque(centro: Vector3, tamano: Vector3, material: String, base := Basis.IDENTITY) -> void:
	var b := BoxMesh.new()
	b.size = tamano
	_sumar(b, Transform3D(base, centro), material)


## Un cilindro parado en "centro" (el centro de su altura). "base" lo acuesta o lo gira.
func cilindro(centro: Vector3, radio: float, alto: float, material: String, lados := 16, base := Basis.IDENTITY, radio_arriba := -1.0) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = radio
	c.top_radius = radio if radio_arriba < 0.0 else radio_arriba
	c.height = alto
	c.radial_segments = lados
	c.rings = 1
	_sumar(c, Transform3D(base, centro), material)


## Una esfera estirada a "medida" (los tres diámetros).
func esfera(centro: Vector3, medida: Vector3, material: String, base := Basis.IDENTITY, lados := 14) -> void:
	var e := SphereMesh.new()
	e.radius = 0.5
	e.height = 1.0
	e.radial_segments = lados
	e.rings = maxi(floori(lados * 0.5), 4)
	_sumar(e, Transform3D(base.scaled(medida), centro), material)


## Un aro (para sogas y bordes), acostado en el piso salvo que "base" diga otra cosa.
func aro(centro: Vector3, radio: float, grueso: float, material: String, base := Basis.IDENTITY, lados := 24) -> void:
	var t := TorusMesh.new()
	t.inner_radius = radio - grueso
	t.outer_radius = radio + grueso
	t.rings = lados
	t.ring_segments = 8
	_sumar(t, Transform3D(base, centro), material)


## Un palo recto de un punto a otro, de sección cuadrada.
func palo(desde: Vector3, hasta: Vector3, grueso: float, material: String) -> void:
	var largo := desde.distance_to(hasta)
	var y := (hasta - desde) / largo
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	bloque((desde + hasta) / 2.0, Vector3(grueso, largo, grueso), material, Basis(x, y, x.cross(y)))


## Un plano que se ve solo desde el lado al que mira "hacia" (para paredes y techo con un material de un lado).
func plano(centro: Vector3, medida: Vector2, hacia: Vector3, material: String) -> void:
	var q := QuadMesh.new()
	q.size = medida
	var z := hacia.normalized()
	var y := Vector3.UP if absf(z.y) < 0.9 else Vector3.FORWARD
	var x := y.cross(z).normalized()
	_sumar(q, Transform3D(Basis(x, z.cross(x), z), centro), material)
