class_name EstiloMundo
## Viste los modelos de escenario: a cada superficie le pone la pintura que dice el nombre de su material.
## Los modelos y las pinturas salen de terrario/fuentes/escorpion y terrario/fuentes/sapo.

const MUNDO := preload("res://estilo/comic_mundo.gdshader")
const TINTA := preload("res://estilo/tinta.gdshader")
## Una pintura sin carpeta es de las del escorpión.
const PINTURAS := "res://terrarios/%s.png"

## material: [pintura, color, grosor de la tinta (0 = sin borde)]
const PINTADOS := {
	"corteza": ["corteza", "ffffff", 2.6],
	"corte": ["corte", "ffffff", 2.4],
	"tabla": ["tabla", "ffffff", 2.4],
	"cactus": ["cactus", "ffffff", 2.4],
	"marco": ["marco", "ffffff", 2.4],
	"paja": ["paja", "ffffff", 2.8],
	"paja_abajo": ["", "7a4f28", 0.0],
	"faja": ["", "c22a30", 2.0],
	"faja_oscura": ["", "7d1a22", 1.6],
	"laton": ["", "d9a83a", 1.8],
	"cuero": ["", "ecdcb4", 2.0],
	"soga": ["", "c9ab62", 2.0],
	"carne": ["", "9fbf4a", 1.6],
	"petalo": ["", "ff7f96", 0.0],
	"petalo_oscuro": ["", "8a2f4c", 0.0],
	"nopal": ["nopal", "ffffff", 2.4],
	"pasto": ["", "c9ab62", 0.0],
	"chapa": ["", "39424d", 2.4],
	"palo": ["corteza", "e2d3c4", 2.4],
	"laca": ["laca", "ffffff", 2.6],
	"negro_laca": ["", "2b2632", 2.2],
	"acero": ["", "b4c4cc", 1.8],
	"mango": ["", "42293a", 1.4],
	"estandarte": ["estandarte", "ffffff", 2.0],
	"emblema": ["emblema", "ffffff", 0.0],
	"dial": ["dial", "ffffff", 0.0],
	"agave": ["agave", "ffffff", 2.0],
	"barro_adentro": ["", "4c2a25", 0.0],
	"barro_claro": ["", "e2b586", 0.0],
	# el jardín del sapo
	"corteza_humeda": ["corteza", "b7a596", 2.6],
	"tabla_vieja": ["tabla", "b9a288", 2.0],
	"musgo_manto": ["sapo/musgo", "ffffff", 0.0],
	"musgo_fleco": ["", "4c6a31", 0.0],
	"hongo": ["", "d8a35c", 1.4],
	"laca_torii": ["laca", "ffb09a", 2.6],
	"laca_oscura": ["", "5a1f20", 2.0],
	"laton_plano": ["", "d9a83a", 0.0],
	"bambu": ["sapo/bambu", "ffffff", 1.8],
	"bambu_rama": ["", "71863c", 0.0],
	"hoja_bambu": ["", "5f7f37", 0.0],
	"hoja_bambu_clara": ["", "8fa74c", 0.0],
	"helecho": ["", "4f7a37", 0.0],
	"helecho_claro": ["", "7a9c48", 0.0],
	"pasto_verde": ["", "66863a", 0.0],
	"junco": ["", "4d7a45", 0.0],
	"lirio": ["", "7d6bc4", 0.0],
	"camalote": ["", "4f8a4a", 0.0],
	"loto": ["", "e79ab0", 0.0],
	"loto_claro": ["", "f7d9dc", 0.0],
	"arce_hoja": ["", "d2452c", 0.0],
	"arce_suelta": ["", "a8322a", 0.0],
}
## Piedra: caras planas y pintura proyectada.
const TALLADOS := {
	"roca": ["piedra", "piedra_arriba", "ffe0c4", 2.8],
	"laja": ["piedra", "piedra_arriba", "d8cfc4", 2.2],
	"barro": ["barro", "barro", "ffffff", 2.4],
	"hueso": ["", "", "e0d2ae", 2.0],
	"granito": ["", "", "94806f", 2.4],
	"canto": ["", "", "a08a72", 1.6],
	"canto_claro": ["", "", "cdb592", 1.6],
	"canto_oscuro": ["", "", "6b5a55", 1.6],
	# el jardín del sapo
	"roca_musgo": ["sapo/piedra", "sapo/musgo", "ffffff", 2.8],
	"laja_musgo": ["sapo/piedra", "sapo/musgo", "e6e6e0", 2.0],
	"piedra_clara": ["sapo/piedra", "sapo/piedra", "fff6e4", 2.2],
	"piedra_paso": ["sapo/piedra", "sapo/piedra", "cfccc0", 1.6],
	"canto_gris": ["", "", "7c8584", 1.4],
	"canto_gris_claro": ["", "", "a9ada0", 1.4],
	"canto_gris_oscuro": ["", "", "545e62", 1.4],
	"arce": ["sapo/hojas", "sapo/hojas", "d8492e", 2.4],
	"arce_oscuro": ["sapo/hojas", "sapo/hojas", "9a2c2a", 2.4],
	"pino": ["sapo/agujas", "sapo/agujas", "6f9348", 2.4],
	"pino_oscuro": ["sapo/agujas", "sapo/agujas", "4a6a3a", 2.4],
}
## Lo que brilla solo o no recibe luz.
const PLANOS := {"negro": "06050a", "foco": "fff0b0", "brasa": "ff8a2b", "lumbre": "ffc65c", "papel": "d6d3bd"}
const CASCADA := preload("res://terrarios/sapo/cascada.gdshader")
const AGUA := preload("res://terrarios/escorpion/agua_plato.gdshader")

const ACLARAR := """	vec3 al_cuerpo = normalize((VIEW_MATRIX * vec4(arana, 1.0)).xyz);
	ALPHA = velo * mix(0.3, 1.0, smoothstep(1.0, 3.2, length(cross(VERTEX, al_cuerpo))));
"""

static var _hechos := {}
static var _translucidos := {}
static var _focos := PackedVector4Array()


## Las luces chicas del escenario (x, y, z y alcance): tiñen lo que tienen cerca sin gastar luces de verdad.
static func poner_focos(focos: PackedVector4Array) -> void:
	_focos = focos
	for m: Material in _hechos.values():
		if m is ShaderMaterial:
			_iluminar(m)


static func _iluminar(m: ShaderMaterial) -> void:
	var cuatro := _focos.duplicate()
	cuatro.resize(4)
	m.set_shader_parameter("focos", cuatro)


static func vestir(raiz: Node) -> void:
	for malla: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			var original := malla.mesh.surface_get_material(i)
			if original:
				var m := material(original.resource_name)
				if m:
					malla.set_surface_override_material(i, m)


## El material de ese nombre, uno solo para todas las piezas. null si no es de los de acá.
static func material(nombre: String) -> Material:
	if not _hechos.has(nombre):
		_hechos[nombre] = _hacer(nombre)
	return _hechos[nombre]


## El mismo sombreador, pero translúcido: se maneja con el parámetro "velo". Escribe profundidad y muestra
## solo las caras de adelante, para que no se vea la pieza por adentro. Alrededor de la "arana" (en el mundo)
## se aclara más, así a ella se la ve bien.
static func translucido(original: Shader) -> Shader:
	if not _translucidos.has(original):
		var codigo := original.code
		codigo = codigo.replace("cull_disabled", "cull_back")
		codigo = codigo.replace("shader_type spatial;", "shader_type spatial;\nrender_mode depth_draw_always;\nuniform float velo = 0.4;\nuniform vec3 arana;")
		codigo = codigo.replace("void fragment() {", "void fragment() {\n" + ACLARAR)
		var s := Shader.new()
		s.code = codigo
		_translucidos[original] = s
	return _translucidos[original]


static func _pintura(nombre: String) -> Texture2D:
	return load(PINTURAS % (nombre if "/" in nombre else "escorpion/" + nombre))


static func _hacer(nombre: String) -> Material:
	if PLANOS.has(nombre):
		var plano := StandardMaterial3D.new()
		plano.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		plano.cull_mode = BaseMaterial3D.CULL_DISABLED
		plano.albedo_color = Color(PLANOS[nombre])
		return plano
	var m := ShaderMaterial.new()
	if nombre == "agua" or nombre == "cascada":
		m.shader = AGUA if nombre == "agua" else CASCADA
		return m
	m.shader = MUNDO
	_iluminar(m)
	var grosor := 0.0
	if PINTADOS.has(nombre):
		var p: Array = PINTADOS[nombre]
		if p[0]:
			m.set_shader_parameter("pintura", _pintura(p[0]))
		m.set_shader_parameter("color", Color(p[1]))
		grosor = p[2]
	elif TALLADOS.has(nombre):
		var p: Array = TALLADOS[nombre]
		if p[0]:
			m.set_shader_parameter("pintura", _pintura(p[0]))
			m.set_shader_parameter("pintura_arriba", _pintura(p[1]))
		m.set_shader_parameter("por_ejes", p[0] != "")
		m.set_shader_parameter("facetas", true)
		m.set_shader_parameter("color", Color(p[2]))
		grosor = p[3]
	else:
		return null
	if grosor > 0.0:
		var borde := ShaderMaterial.new()
		borde.shader = TINTA
		borde.set_shader_parameter("grosor", grosor)
		m.next_pass = borde
	return m
