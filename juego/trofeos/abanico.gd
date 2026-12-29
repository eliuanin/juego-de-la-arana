class_name AbanicoArana
extends BoneAttachment3D
## El cinto de Kuroyama, atado al abdomen de la araña con el moño en el lomo, y su abanico. El abanico no se ve hasta que carga: el viento
## envuelve la katana, y cuando se arma el Vendaval (golpe VENDAVAL de arana/katana.gd) la katana ya es el abanico. Al terminar
## vuelve a ser katana. El viento que juntó desviando se ve girando alrededor de la hoja: una vuelta por cada desvío.
## Es solo dibujo. Los modelos salen de terrario/fuentes/trofeos/kuroyama.gd, que los saca del jefe.

const MODELO := preload("res://trofeos/abanico.glb")
const PINTURA := preload("res://jefes/kuroyama/kuroyama_puesto.jpg")
## Cuánto mide en la mano contra el del jefe, y en el almohadón; y cuánto tarda en cambiar, y en volver.
const TAMANO := 0.62
const TAMANO_SUELTO := 0.66
const CAMBIA := 0.16
const VUELVE := 0.24
## El viento: cuántas cintas por cada desvío, cuántas más mientras carga, y de cuántos tramos es cada una.
const CINTAS := 5
const CINTAS_CARGA := 12
const TRAMOS := 14
const CELESTE := Color(0.45, 0.74, 0.97)
const CLARO := Color(0.94, 0.985, 1.0)

var arana: Arana
## De 0, katana, a 1, abanico.
var cambio := 0.0
var _abanico: Node3D
var _im := ImmediateMesh.new()
var _t := 0.0
var _hay := 0.0            # cuánto viento se ve girando, en desvíos
var _carga := 0.0


static func lugar() -> Transform3D:
	return Transform3D.IDENTITY


## Una pieza sola, con su pintura y su tinta: "abanico", "cinto", "cordon" o "delantal".
static func pieza(nombre: String) -> MeshInstance3D:
	var modelo: Node3D = MODELO.instantiate()
	var m: MeshInstance3D = modelo.get_node(nombre)
	modelo.remove_child(m)
	m.owner = null
	modelo.free()
	m.set_surface_override_material(0, EstiloComic.pintura(PINTURA, Color.WHITE, 0.3 if nombre == "abanico" else 0.0))
	EstiloComic.agregar_tinta(m, 0, 1.8, 9.0)
	return m


## Como queda en el almohadón: el cordón enrollado y el abanico parado en el medio.
static func suelto() -> Node3D:
	var todo := Node3D.new()
	todo.add_child(pieza("cordon"))
	var a := pieza("abanico")
	a.transform = Transform3D(Basis(Vector3.RIGHT, -0.12).scaled(Vector3.ONE * TAMANO_SUELTO), Vector3(0, 0.42, 0.05))
	todo.add_child(a)
	return todo


## Se lo ata a la araña de este esqueleto.
static func poner(esqueleto: Skeleton3D) -> AbanicoArana:
	var n := AbanicoArana.new()
	n.name = "Abanico"
	n.bone_name = "abdomen"
	esqueleto.add_child(n)
	var cinto := pieza("cinto")
	cinto.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone("abdomen")).affine_inverse() * lugar()
	n.add_child(cinto)
	return n


func _ready() -> void:
	_abanico = pieza("abanico")
	_abanico.top_level = true
	_abanico.hide()
	add_child(_abanico)
	var aire := MeshInstance3D.new()
	aire.mesh = _im
	aire.top_level = true
	aire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aire.custom_aabb = AABB(Vector3(-80, -50, -80), Vector3(160, 100, 160))
	aire.material_override = Vendaval.aire()
	add_child(aire)
	aire.global_transform = Transform3D.IDENTITY
	ObiArana.mono_rojo(get_parent(), false)  # el moño del cinto va en su lugar


func _exit_tree() -> void:
	if not is_instance_valid(arana):
		return
	arana.patas.tamano_katana = 1.0
	if not arana.abanico and not arana.obi:  # al revivir se lo saca y se lo pone en el mismo cuadro
		ObiArana.mono_rojo(get_parent(), true)


func _process(delta: float) -> void:
	if not is_instance_valid(arana) or not arana.katana or delta <= 0.0:
		return
	_t += delta
	var k := arana.katana
	var viva := arana.vida.actual > 0.0
	var g: Dictionary = KatanaArana.GOLPES[KatanaArana.VENDAVAL]
	var es: bool = viva and k.golpe == KatanaArana.VENDAVAL and (k.cargando or k.momento() < g.prep + g.corte + g.vuelta * 0.55)
	cambio = move_toward(cambio, 1.0 if es else 0.0, delta / (CAMBIA if es else VUELVE))
	arana.patas.tamano_katana = 1.0 - smoothstep(0.05, 0.60, cambio)
	var crece := smoothstep(0.35, 1.0, cambio)
	_abanico.visible = crece > 0.0
	if _abanico.visible:
		crece *= 1.0 + 0.35 * sin(crece * PI)  # se pasa un poco y se asienta
		_abanico.global_transform = arana.patas.katana_en_mundo * _en_la_mano(crece)
	var junta := viva and k.cargando and (k.golpe == KatanaArana.VENDAVAL or k.golpe == KatanaArana.CARGADO)
	_carga = move_toward(_carga, (0.35 * k.carga() + 0.65 * k.carga_de_veneno()) if junta else 0.0, delta * (4.0 if junta else 9.0))
	_hay = move_toward(_hay, float(k.viento) if viva else 0.0, delta * 6.0)
	_dibujar()


## El abanico en la mano, a lo largo de la hoja y con la cara para donde corta: empuja el aire de plano.
func _en_la_mano(tamano: float) -> Transform3D:
	var y := KatanaArana.HOJA.normalized()
	var z := (KatanaArana.FILO - y * KatanaArana.FILO.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z).scaled(Vector3.ONE * TAMANO * tamano), KatanaArana.MANO)


# ---- el viento que gira alrededor de la hoja

func _dibujar() -> void:
	_im.clear_surfaces()
	var cuantas := ceili(_hay * CINTAS) + ceili(_carga * CINTAS_CARGA)
	if cuantas == 0:
		return
	var en := arana.patas.katana_en_mundo
	var eje := (en.basis * KatanaArana.HOJA).normalized()
	var x := eje.cross(Vector3.UP if absf(eje.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := eje.cross(x)
	var mano := en * KatanaArana.MANO
	var gordo := lerpf(0.20, 0.80, maxf(cambio, _carga * 0.6)) + 0.05 * _hay
	var rapido := 0.9 + 0.35 * _hay + 1.3 * _carga
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in cuantas:
		var suya := fposmod(i * 0.618, 1.0)
		var fase := fposmod(_t * rapido * (0.55 + 0.45 * suya) + suya * 7.0, 1.0)
		var se_ve := sin(fase * PI)
		var alto := 0.35 + 1.75 * fposmod(i * 0.381 + 0.12, 1.0)
		var ancho := gordo * (0.75 + 0.5 * fposmod(i * 0.755, 1.0)) * (1.0 - 0.35 * _carga * fase)  # cargando se cierra hacia ella
		var giro := i * 2.399 + _t * rapido * 5.0
		var color := CELESTE if i % 3 == 0 else CLARO
		var antes := Vector3.ZERO
		var antes_g := Vector3.ZERO
		for j in TRAMOS + 1:
			var s := float(j) / TRAMOS
			var a := giro + s * TAU * 0.55
			var p := mano + eje * (alto + 0.22 * (s - 0.5)) + (x * cos(a) + y * sin(a)) * ancho
			var grueso := eje * 0.026 * sin(PI * s)
			if j > 0:
				Vendaval.cuadro(_im, antes - antes_g, antes + antes_g, p - grueso, p + grueso, Color(color, 0.9 * se_ve))
			antes = p
			antes_g = grueso
	_im.surface_end()
