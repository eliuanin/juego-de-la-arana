class_name ArenaSuigetsu
extends ArenaVacia
## La pecera de Suigetsu: de verdad es una pecera, llena de agua y de noche. El agua está en y = 0 y no se pisa: la araña va
## por las PLATAFORMAS, una roca grande en el medio y ocho hojas de loto gigantes, y salta de una a otra. Si cae, se da un
## chapuzón y vuelve a subir sola por su hilo. El pez tiene HONDO de profundidad para nadar alrededor de la roca, y sale para atacar.
## Las piezas salen de terrario/fuentes/suigetsu/pecera.py.
##
## Con "pez" y "contrario" puestos, en los vidrios se ve al contrario donde tendría que reflejarse el pez (reflejo_pecera.gd).

## La araña se cayó al agua. Por ahora no le saca vida: eso lo decide la pelea.
signal al_agua(arana: Arana)

const HONDO := 20.0
## La luna pintada en la lámina de atrás (x, y) y su radio. El agua la refleja.
const LUNA := Vector2(9.0, 13.5)
const LUNA_RADIO := 6.0
## Dónde se pisa: centro, medio ancho y medio fondo, y alto. Los mismos números que en pecera.py.
const PLATAFORMAS: Array[Dictionary] = [
	{"centro": Vector2(0, 0), "medio": Vector2(12.0, 9.5), "alto": 1.2},
	{"centro": Vector2(-15.2, -11.4), "medio": Vector2(3.6, 3.6), "alto": 0.35},
	{"centro": Vector2(15.2, -11.4), "medio": Vector2(3.6, 3.6), "alto": 0.35},
	{"centro": Vector2(-15.2, 11.4), "medio": Vector2(3.6, 3.6), "alto": 0.35},
	{"centro": Vector2(15.2, 11.4), "medio": Vector2(3.6, 3.6), "alto": 0.35},
	{"centro": Vector2(-25.5, -19), "medio": Vector2(6.0, 6.0), "alto": 0.35},
	{"centro": Vector2(25.5, -19), "medio": Vector2(6.0, 6.0), "alto": 0.35},
	{"centro": Vector2(-25.5, 19), "medio": Vector2(6.0, 6.0), "alto": 0.35},
	{"centro": Vector2(25.5, 19), "medio": Vector2(6.0, 6.0), "alto": 0.35},
]
## El fondo de la pecera está en una capa aparte: las patas lo miden, pero la telaraña tirada al agua no se engancha en él.
const CAPA_FONDO := 64
## Con los pies más abajo que esto, cayó al agua.
const SE_MOJA := -0.5
## Cuánto se hunde y cuánto tarda en salir; después, cuánto tarda en treparse a la plataforma y qué tan alto pasa.
const HUNDIDA := 2.2
const SUMERGIDA := 0.55
const TREPA := 0.70
const SUBE_ALTO := 3.2
## A cuánto del borde la deja.
const ORILLA := 2.2
const RAPIDA := 6.0
## El agua avisa al pez desde esta profundidad del lomo.
const LOMO := 13.0
const AVISA := 6.0
## A cuánto del vidrio de adelante está la ventana del cuarto.
const VENTANA := 52.0
const PLANTAS := {"pecera_planta": Color("3f8f74"), "pecera_planta_b": Color("2b6f74"), "pecera_planta_c": Color("6a9f6a")}
const PIEZAS: Array[String] = ["piedras", "tronco", "torii", "plantas", "flotan", "roca", "lotos"]

var pez: Node3D
var reflejo: ReflejoPecera
var _agua: ShaderMaterial
var _antes := Vector3.ZERO
var _mueve := [0.0, 0.0, 0.0]
var _hoja_mojada := PLATAFORMAS[1]
var _nadando := -1.0            # cuánto hace que cayó al agua; negativo si está afuera
var _cayo := Vector3.ZERO
var _sale := Vector3.ZERO
var _hilo := MeshInstance3D.new()


func _armar() -> void:
	# "interior" es todo, con el agua; la pecera vacía se arma con lo de arriba
	var todo := interior
	interior = AABB(Vector3(todo.position.x, 0, todo.position.z), Vector3(todo.size.x, todo.end.y, todo.size.z))
	super()
	interior = todo
	var medio := Vector2(interior.size.x, interior.size.z) / 2.0
	var alto := interior.size.y
	var piso: CSGBox3D = $Modelo/Piso
	piso.layers = 0
	piso.collision_layer = CAPA_FONDO
	piso.position.y -= HONDO
	var vidrio := _pintura("vidrio_pecera")
	for lado: String in ["Fondo", "Frente", "Izquierda", "Derecha"]:
		# el choque queda del agua para arriba: abajo no hay de dónde agarrarse
		var hoja: MeshInstance3D = $Modelo.get_node("Pared" + lado + "/Vidrio")
		hoja.position.y = -HONDO / 2.0
		(hoja.mesh as QuadMesh).size.y = alto
		(hoja.mesh as QuadMesh).material = vidrio
	var lamina := _pintura("lamina_luna")
	lamina.set_shader_parameter("luna", LUNA)
	lamina.set_shader_parameter("luna_radio", LUNA_RADIO)
	lamina.set_shader_parameter("esquina", Vector2(medio.x, -medio.y))
	_hoja($Modelo/ParedFondo, Vector3(0, -HONDO / 2.0, -PARED / 2.0), Vector2((medio.x + PARED) * 2.0, alto), Basis.IDENTITY, lamina)
	for lado: float in [-1.0, 1.0]:
		_hoja($Modelo.get_node("ParedDerecha" if lado > 0.0 else "ParedIzquierda"), Vector3(lado * PARED / 2.0, -HONDO / 2.0, 0), Vector2((medio.y + PARED) * 2.0, alto), Basis.looking_at(Vector3.RIGHT * lado), lamina)

	_agua = _pintura("agua_pecera")
	_agua.set_shader_parameter("luna", Vector3(LUNA.x, LUNA.y, interior.position.z - PARED))
	_agua.set_shader_parameter("luna_radio", LUNA_RADIO)
	_plano("Agua", 0.0, medio * 2.0, _agua)
	_plano("Arena", -HONDO, medio * 2.0, _pintura("fondo_arena"))
	# con la cámara afuera, el agua también se ve de costado
	var de_lado: ShaderMaterial = _agua.duplicate()
	de_lado.set_shader_parameter("costado", true)
	for lado: Array in [[&"Fondo", Vector3.FORWARD], [&"Frente", Vector3.BACK], [&"Izquierda", Vector3.LEFT], [&"Derecha", Vector3.RIGHT]]:
		var afuera: Vector3 = lado[1]
		_hoja($Modelo, afuera * (medio.y if afuera.x == 0.0 else medio.x) + Vector3.DOWN * HONDO / 2.0,
				Vector2((medio.x if afuera.x == 0.0 else medio.y) * 2.0, HONDO), Basis.looking_at(afuera), de_lado)
		var hoja := $Modelo.get_child(-1) as MeshInstance3D
		hoja.name = "Agua" + lado[0]
		hoja.visible = false
		hoja.set_meta("fija", true)
	for pieza in PIEZAS:
		var cosa: Node3D = load("res://terrarios/suigetsu/%s.glb" % pieza).instantiate()
		cosa.name = pieza.capitalize()
		cosa.set_meta("fija", true)
		$Modelo.add_child(cosa)
	_burbujas(Vector3(-24.0, -HONDO + 0.5, 8.0))
	_hoja($Afuera, Vector3(0, 4.0, medio.y + VENTANA), Vector2(150, 90), Basis.looking_at(Vector3.BACK), _pintura("ventana_papel"))
	($Afuera.get_child(-1) as Node3D).position.y += HONDO
	# el mueble baja con el fondo de la pecera, y otro marco igual va arriba
	for cosa: Node3D in $Afuera.get_children():
		cosa.position.y -= HONDO
	var arriba := MarcoTatami.new()
	arriba.name = "Borde"
	arriba.medio = medio
	arriba.position.y = interior.end.y + 1.5
	$Afuera.add_child(arriba)


func _ready() -> void:
	super()
	for malla: MeshInstance3D in $Modelo/Plantas.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			var hoja := _pintura("planta")
			hoja.set_shader_parameter("color", PLANTAS[malla.mesh.surface_get_material(i).resource_name])
			malla.set_surface_override_material(i, hoja)
	for malla: GeometryInstance3D in $Modelo.find_children("*", "GeometryInstance3D", true, false):
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reflejo = ReflejoPecera.new()
	reflejo.name = "Reflejo"
	add_child(reflejo)
	var seda := CylinderMesh.new()
	seda.top_radius = 0.035
	seda.bottom_radius = 0.035
	seda.height = 1.0
	seda.radial_segments = 5
	var pintura := StandardMaterial3D.new()
	pintura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pintura.albedo_color = Color("e8eefa")
	seda.material = pintura
	_hilo.mesh = seda
	_hilo.name = "Hilo"
	_hilo.hide()
	add_child(_hilo)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var mojados := PackedVector4Array()
	# parada en una hoja, la hoja se hamaca y hace anillos
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	var p := to_local(arana.global_position) if arana else Vector3.UP * 99.0
	var hoja := plataforma(p) if arana and not arana.en_aire and not arana.pegada else -1
	var meta := clampf(p.distance_to(_antes) / delta / RAPIDA, 0.15, 0.8) if hoja > 0 else 0.0
	_antes = p
	if hoja > 0:
		_hoja_mojada = PLATAFORMAS[hoja]
	_mueve[0] = lerpf(_mueve[0], meta, 1.0 - exp(-5.0 * delta))
	mojados.append(Vector4(_hoja_mojada.centro.x, _hoja_mojada.centro.y, _mueve[0], _hoja_mojada.medio.x * 0.95))
	# el pez la mueve al atravesarla, y desde abajo cuando el lomo viene cerca
	var q := to_local(pez.global_position) if is_instance_valid(pez) else Vector3.DOWN * 99.0
	var lomo := q.y + LOMO
	meta = smoothstep(-AVISA, 0.0, lomo) * (1.0 - smoothstep(0.5, 3.0, q.y))
	_mueve[1] = lerpf(_mueve[1], meta, 1.0 - exp(-5.0 * delta))
	mojados.append(Vector4(q.x, q.z, _mueve[1], 4.5))
	# y donde cayó la araña
	_mueve[2] = maxf(_mueve[2] - delta * 0.5, 0.0)
	mojados.append(Vector4(_cayo.x, _cayo.z, minf(_mueve[2], 1.0), 2.0))
	_agua.set_shader_parameter("mojados", mojados)


# ---- las plataformas y el agua, que no se pisa

## En cuál está parada, o -1.
func plataforma(punto: Vector3) -> int:
	for i in PLATAFORMAS.size():
		var f: Dictionary = PLATAFORMAS[i]
		if ((Vector2(punto.x, punto.z) - f.centro) / f.medio).length() <= 1.05 and absf(punto.y - f.alto) < 0.6:
			return i
	return -1


## El lugar donde vuelve a subir: el más cercano de todas las plataformas, metido un poco para adentro.
func orilla(punto: Vector3) -> Vector3:
	var mejor := Vector3.INF
	for f: Dictionary in PLATAFORMAS:
		var lugar: Vector2 = Vector2(punto.x, punto.z) - f.centro
		var adentro: Vector2 = f.medio - Vector2.ONE * ORILLA
		if (lugar / adentro).length() > 1.0:
			lugar = (lugar / adentro).normalized() * adentro
		lugar += f.centro
		var donde := Vector3(lugar.x, f.alto, lugar.y)
		if Vector2(donde.x - punto.x, donde.z - punto.z).length() < Vector2(mejor.x - punto.x, mejor.z - punto.z).length():
			mejor = donde
	return mejor


func _physics_process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not arana:
		return
	arana.patas.capas_suelo |= CAPA_FONDO
	if _nadando < 0.0:
		if not arana.agarrada and arana.vida.actual > 0.0 and to_local(arana.global_position).y < SE_MOJA:
			_caer_al_agua(arana)
		return
	if not arana.agarrada:  # alguien más se la llevó, o se quedó sin vida
		_nadando = -1.0
		_hilo.hide()
		return
	_nadando += delta
	var s := clampf((_nadando - SUMERGIDA) / TREPA, 0.0, 1.0)
	var lugar := _cayo + Vector3.DOWN * HUNDIDA * sin(PI * 0.5 * clampf(_nadando / SUMERGIDA, 0.0, 1.0))
	if s > 0.0:
		var v := s * s * (3.0 - 2.0 * s)
		lugar = lugar.lerp(_sale, v) + Vector3.UP * SUBE_ALTO * sin(PI * v)
		if _nadando - delta <= SUMERGIDA:
			Salpicadura.corona(self, to_global(Vector3(_cayo.x, 0, _cayo.z)), 1.1, 1.8)
	arana.llevar(to_global(lugar))
	# el hilo del que se trepa, pegado en la tapa
	_hilo.visible = _nadando > SUMERGIDA * 0.4
	var desde := lugar + Vector3.UP * 1.6
	var hasta := Vector3(lerpf(_cayo.x, _sale.x, 0.8), interior.end.y, lerpf(_cayo.z, _sale.z, 0.8))
	_hilo.transform = Transform3D(Basis(Quaternion(Vector3.UP, (hasta - desde).normalized())).scaled_local(Vector3(1, desde.distance_to(hasta), 1)), (desde + hasta) / 2.0)
	if s >= 1.0:
		_nadando = -1.0
		_hilo.hide()
		arana.bajar(to_global(_sale))


func _caer_al_agua(arana: Arana) -> void:
	_cayo = to_local(arana.global_position)
	_sale = orilla(_cayo)
	_mueve[2] = 1.6
	_nadando = 0.0
	arana.agarrar()
	Salpicadura.corona(self, to_global(Vector3(_cayo.x, 0, _cayo.z)), 1.5, 2.6)
	al_agua.emit(arana)


## Además de lo de toda arena: el costado del agua se ve solo desde afuera, que es cuando el vidrio se esconde.
func despejar_vista(camara: Vector3, activo := true) -> void:
	super(camara, activo)
	for lado: String in ["Fondo", "Frente", "Izquierda", "Derecha"]:
		($Modelo.get_node("Agua" + lado) as Node3D).visible = not ($Modelo.get_node("Pared" + lado) as Node3D).visible
	($Afuera/Borde as Node3D).visible = ($Modelo/Tapa as Node3D).visible  # mirando desde arriba, cruzaría la pantalla


func suelo_en(punto: Vector3) -> StringName:
	var cual := plataforma(to_local(punto))
	return &"agua" if cual < 0 else (&"piedra" if cual == 0 else &"musgo")


func _pintura(cual: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://terrarios/suigetsu/%s.gdshader" % cual)
	return m


func _plano(nombre: String, altura: float, medida: Vector2, material: Material) -> void:
	var plano := PlaneMesh.new()
	plano.size = medida
	plano.material = material
	var hoja := MeshInstance3D.new()
	hoja.name = nombre
	hoja.mesh = plano
	hoja.position.y = altura
	hoja.set_meta("fija", true)
	$Modelo.add_child(hoja)


## La piedrita de aire: un hilo de burbujas que sube contra un costado.
func _burbujas(donde: Vector3) -> void:
	var bola := SphereMesh.new()
	bola.radius = 0.5
	bola.height = 1.0
	bola.radial_segments = 8
	bola.rings = 4
	var pintura := StandardMaterial3D.new()
	pintura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pintura.albedo_color = Color("a9d3ea")
	bola.material = pintura
	var b := CPUParticles3D.new()
	b.name = "Burbujas"
	b.mesh = bola
	b.amount = 26
	b.lifetime = 2.6
	b.preprocess = 2.6
	b.position = donde
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	b.emission_sphere_radius = 0.5
	b.direction = Vector3.UP
	b.spread = 4.0
	b.gravity = Vector3.ZERO
	b.initial_velocity_min = 6.6
	b.initial_velocity_max = 7.3
	b.scale_amount_min = 0.25
	b.scale_amount_max = 0.75
	b.set_meta("fija", true)
	$Modelo.add_child(b)
