class_name EstiloMundo
## Viste los modelos de escenario: a cada superficie le pone la pintura que dice el nombre de su material.
## Los modelos y las pinturas salen de terrario/fuentes, una carpeta por jefe.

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
	# lo que deja la mantis
	"trapo": ["", "2b2724", 2.2],
	"trapo_crema": ["", "efe3c8", 1.4],
	"tatami": ["", "aca674", 1.6],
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
	# la cueva de los portales
	"seda": ["", "e9e2d6", 1.4],
	"seda_vieja": ["", "c2b7a6", 2.0],
	"seda_piso": ["", "8f8697", 0.0],
	# el puesto de guardia del gekko, y la entrada de la casa donde está su pecera
	"viga_guardia": ["tabla", "6b4a40", 2.0],
	"tabla_guardia": ["tabla", "8a6252", 1.6],
	"reja_guardia": ["", "4a2c26", 1.2],
	"reja_fina": ["", "4a2c26", 0.0],
	"tranca": ["tabla", "c08a5c", 2.6],
	"hierro_guardia": ["", "39394a", 1.6],
	"papel_guardia": ["gekko/papel", "ffffff", 0.0],
	"noches": ["gekko/noches", "ffffff", 0.0],
	"placas": ["gekko/placas", "ffffff", 0.0],
	"techo_guardia": ["gekko/techo", "ffffff", 0.0],
	"bandera_guardia": ["gekko/bandera", "ffffff", 1.6],
	"yeso": ["gekko/yeso", "ffffff", 0.0],
	"azul_guardia": ["", "2f3c63", 1.8],
	"carne_madera": ["", "d8b07a", 0.0],
	"papel_viejo": ["", "c2b592", 0.0],
	"papel_quemado": ["", "4a372e", 0.0],
	"marco_pecera": ["", "2c2f3d", 2.4],
	"casa_pared": ["", "5b6480", 0.0],
	"casa_techo": ["", "3f4660", 0.0],
	"casa_piso": ["tabla", "7d6a78", 0.0],
	"casa_baldosa": ["", "4f566e", 0.0],
	"casa_junta": ["", "2c3044", 0.0],
	"casa_madera": ["tabla", "8c6c66", 2.0],
	"casa_blanco": ["", "8d95ad", 2.0],
	"casa_puerta": ["", "2f5a5c", 2.4],
	"casa_puerta_hundida": ["", "264a4e", 1.4],
	"casa_oscuro": ["", "2a2c40", 2.0],
	"casa_felpudo": ["", "7a5a44", 1.6],
	"casa_rojo": ["", "8c343c", 2.0],
	"casa_amarillo": ["", "c79a3c", 2.0],
	"casa_azul": ["", "3b5488", 2.0],
	"casa_espejo": ["", "7f93b8", 0.0],
	"casa_luz_piso": ["", "a9b4d6", 0.0],
	# el volcán de Kiyohime
	"corteza_volcan": ["corteza", "a58f92", 2.8],
	"madera_quemada": ["serpiente/madera_quemada", "ffffff", 2.4],
	"carbon": ["", "1f1a22", 1.4],
	"cobre_verde": ["", "256b64", 2.4],
	"cobre_borde": ["", "37877b", 1.6],
	"bronce_viejo": ["", "b0653c", 1.8],
	"muda": ["serpiente/muda", "ffffff", 1.8],
	"porcelana": ["", "d9d4cc", 2.0],
	"paja_sandalia": ["", "c9ab62", 1.8],
	"trapo_monje": ["", "c9822f", 1.6],
	# el ring de Kuroyama
	"sumo_corteza": ["corteza", "c79f86", 2.8],
	"sumo_corteza_b": ["corteza", "a9907f", 2.8],
	"sumo_corte": ["corte", "ffe9c8", 2.2],
	"sumo_paja": ["paja", "ffffff", 2.0],
	"sumo_paja_punta": ["", "b98a45", 1.6],
	"sumo_soga": ["", "d8bd7c", 1.4],
	"sumo_palito": ["tabla", "ffe6b4", 1.6],
	"sumo_chapa": ["", "c3ccd0", 1.6],
	"sumo_chapa_azul": ["", "3f69b0", 1.6],
	"sumo_oro": ["", "dfae3f", 1.6],
	"sumo_oro_liso": ["", "e0b04a", 1.4],
	"sumo_sal": ["", "fbf8f0", 1.6],
	"sumo_hongo": ["", "d99a55", 0.0],
	"sumo_hongo_borde": ["", "dcb981", 2.2],
	"sumo_hongo_abajo": ["", "e6c795", 0.0],
	"sumo_gelatina_ambar": ["", "eda33a", 1.4],
	"sumo_gelatina_uva": ["", "8a63b8", 1.4],
	"sumo_gelatina_melon": ["", "9cc65a", 1.4],
	"sumo_pote": ["", "f4f1e6", 1.4],
	"sumo_marco": ["", "3b4a4c", 2.2],
	"sumo_tierra": ["", "4a3226", 0.0],
	"sumo_musgo": ["", "5f8a3c", 0.0],
	"sumo_musgo_b": ["", "7fa648", 0.0],
	"sumo_hoja": ["", "b9793a", 0.0],
	"sumo_hoja_b": ["", "8c5a34", 0.0],
	"sumo_hoja_c": ["", "a99a45", 0.0],
	"sumo_ramita": ["", "6a4a38", 0.0],
	"sumo_bellota": ["", "a8703a", 1.4],
	"sumo_viruta": ["", "dcb67c", 0.0],
	"sumo_bandera": ["kuroyama/banderas", "ffffff", 1.6],
	"sumo_victorias": ["kuroyama/victorias", "ffffff", 0.0],
	"sumo_dibujo": ["kuroyama/dibujo", "ffffff", 0.0],
	"sumo_cinta": ["", "d8cf9a", 0.0],
	"sumo_plastico": ["", "4f9a72", 2.0],
	"sumo_red": ["", "e8e6da", 1.6],
	# la pecera de Suigetsu
	"pecera_madera": ["corteza", "9a8494", 2.4],
	"pecera_hoja": ["", "3f7a5c", 1.8],
	"pecera_hoja_b": ["", "2f6355", 1.8],
	"pecera_hoja_canto": ["", "79ab7c", 0.0],
	"pecera_loto": ["", "3c7d5f", 2.4],
	"pecera_loto_claro": ["", "7fb483", 0.0],
	"pecera_loto_abajo": ["", "5d3a5e", 2.0],
	"pecera_soga": ["", "cdb88a", 1.8],
	"pecera_papel": ["", "f0f1f6", 1.2],
	"pecera_petalo": ["", "f2eefa", 1.4],
	"pecera_petalo_b": ["", "d9cdf0", 1.4],
	"pecera_polen": ["", "e3bd5a", 1.2],
	"pecera_burbuja": ["", "cfe6f2", 1.0],
	"pecera_burbuja_b": ["", "a5cbe0", 1.0],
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
	# la cueva de los portales
	"roca_cueva": ["piedra", "piedra_arriba", "cbb39c", 2.8],
	"roca_cueva_clara": ["piedra", "piedra_arriba", "e6ccb0", 2.8],
	"roca_cueva_oscura": ["piedra", "piedra_arriba", "a08c80", 2.8],
	"piso_cueva": ["piedra_arriba", "piedra_arriba", "8c7f92", 0.0],
	"estatua": ["", "", "7d7f86", 2.0],
	"estatua_oscura": ["", "", "5b5866", 2.0],
	"estatua_noche": ["", "", "4a516e", 2.0],
	"estatua_clara": ["", "", "bcc1d2", 2.0],
	"estatua_quebrada": ["", "", "a19fa4", 1.6],
	"grieta": ["", "", "2e2a35", 0.0],
	"pedestal": ["sapo/piedra", "sapo/piedra", "a8a4b0", 2.4],
	"pino_oscuro": ["sapo/agujas", "sapo/agujas", "4a6a3a", 2.4],
	# el volcán de Kiyohime
	"basalto": ["serpiente/basalto", "serpiente/basalto_arriba", "aaa5a5", 2.6],
	"basalto_fondo": ["serpiente/basalto", "serpiente/basalto_arriba", "827f86", 1.8],
	"canto_lava": ["", "", "3b3a42", 1.4],
	"canto_lava_claro": ["", "", "5f5e68", 1.4],
	# la pecera de Suigetsu
	"pecera_piedra": ["sapo/piedra", "sapo/piedra", "8f9ab0", 2.6],
	"pecera_roca": ["piedra", "piedra_arriba", "93a8d8", 2.6],
	"pecera_piedra_b": ["sapo/piedra", "sapo/piedra", "b3b9c8", 2.4],
	"pecera_canto": ["", "", "7f8aa0", 1.4],
	"pecera_canto_b": ["", "", "b9bfce", 1.4],
}
## Lo que brilla solo o no recibe luz.
const PLANOS := {"negro": "06050a", "foco": "fff0b0", "brasa": "ff8a2b", "lumbre": "ffc65c", "pantalla": "9fc7a8", "papel": "d6d3bd", "sumo_jardin": "3a7048", "pecera_bolita": "f4f7ff"}
## Lo mismo, con dibujo.
const PLANOS_PINTADOS := {"vidrio_puerta": "gekko/vidrio_puerta", "sumo_paisaje": "kuroyama/paisaje"}
const CASCADA := preload("res://terrarios/sapo/cascada.gdshader")
const VIDRIO := preload("res://terrarios/vidrio.gdshader")
const AGUA := preload("res://terrarios/escorpion/agua_plato.gdshader")

## Con la cámara adentro de la pieza ("adentro" = 1) se ven las caras de atrás, que son las únicas que hay
## adelante, y la tinta no se dibuja: desde adentro taparía la pantalla entera.
const SIN_DORSO := "	if (!FRONT_FACING && adentro < 0.5) discard;\n"
const SIN_TINTA := "	if (adentro > 0.5) discard;\n"
const ACLARAR := """	vec3 cuerpo = (VIEW_MATRIX * vec4(arana, 1.0)).xyz;
	// a qué distancia del cuerpo se ve en la pantalla, esté cerca o lejos de la cámara
	float al_lado = length(cross(normalize(VERTEX), normalize(cuerpo))) * length(cuerpo);
	ALPHA = fuerza * mix(0.3, 1.0, smoothstep(1.2, 3.2, al_lado));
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


## Un color parejo, para velar los materiales comunes.
const LISO := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform sampler2D pintura : source_color, hint_default_white;
void fragment() {
	ALBEDO = color.rgb * texture(pintura, UV).rgb;
}
"""
static var _liso: Shader


## La versión translúcida de un material, con su tinta si la tiene.
static func velar(original: Material) -> ShaderMaterial:
	var m: ShaderMaterial
	if original is ShaderMaterial:
		m = original.duplicate()
	else:
		if not _liso:
			_liso = Shader.new()
			_liso.code = LISO
		m = ShaderMaterial.new()
		m.shader = _liso
		if original is BaseMaterial3D:
			m.set_shader_parameter("color", original.albedo_color)
			m.set_shader_parameter("pintura", original.albedo_texture)
	m.shader = translucido(m.shader)
	if original and original.next_pass:  # la tinta va después: queda solo el contorno, no se ve por adentro
		m.next_pass = velar(original.next_pass)
		m.next_pass.render_priority = m.render_priority + 1
	return m


## El mismo sombreador, pero translúcido: cada malla dice cuánto se ve con "fuerza". Escribe profundidad y muestra
## solo las caras de adelante, para que no se vea la pieza por adentro. Alrededor de la "arana" (en el mundo)
## se aclara más, así a ella se la ve bien.
static func translucido(original: Shader) -> Shader:
	if not _translucidos.has(original):
		var codigo := _con_incluidos(original.code)
		var es_tinta := "cull_front" in codigo
		codigo = codigo.replace("shader_type spatial;", "shader_type spatial;\nrender_mode depth_draw_always;\ninstance uniform float fuerza = 0.25;\ninstance uniform float adentro = 0.0;\nuniform vec3 arana;")
		codigo = codigo.replace("void fragment() {", "void fragment() {\n" + (SIN_TINTA if es_tinta else SIN_DORSO) + ACLARAR)
		assert("ALPHA = fuerza" in codigo, "Este sombreador no se puede velar: " + original.resource_path)
		var s := Shader.new()
		s.code = codigo
		_translucidos[original] = s
	return _translucidos[original]


## El código con sus #include ya puestos adentro, para poder tocarlo.
static func _con_incluidos(codigo: String) -> String:
	var busca := RegEx.create_from_string("#include \"([^\"]+)\"")
	var hallado := busca.search(codigo)
	while hallado:
		var incluido := (load(hallado.get_string(1)) as ShaderInclude).code
		codigo = codigo.replace(hallado.get_string(), incluido)
		hallado = busca.search(codigo)
	return codigo


static func _pintura(nombre: String) -> Texture2D:
	return load(PINTURAS % (nombre if "/" in nombre else "escorpion/" + nombre))


static func _hacer(nombre: String) -> Material:
	if PLANOS.has(nombre) or PLANOS_PINTADOS.has(nombre):
		var plano := StandardMaterial3D.new()
		plano.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		plano.cull_mode = BaseMaterial3D.CULL_DISABLED
		if PLANOS.has(nombre):
			plano.albedo_color = Color(PLANOS[nombre])
		else:
			plano.albedo_texture = _pintura(PLANOS_PINTADOS[nombre])
		return plano
	var m := ShaderMaterial.new()
	if nombre == "agua" or nombre == "cascada":
		m.shader = AGUA if nombre == "agua" else CASCADA
		return m
	if nombre == "vidrio":  # el de una pecera: casi nada, con sus reflejos
		m.shader = VIDRIO
		m.set_shader_parameter("reflejo", 0.17)
		m.set_shader_parameter("tinte", Color(0.45, 0.75, 0.7, 0.09))
		return m
	m.shader = MUNDO
	_iluminar(m)
	if nombre.begins_with("casa_"):  # la casa del gekko: su piso está mucho más abajo que la pecera
		m.set_shader_parameter("suelo", -38.0)
	elif nombre.begins_with("sumo_"):  # el cero es la arcilla del ring; el piso de la pecera está más abajo
		m.set_shader_parameter("suelo", ArenaKuroyama.PISO)
	elif nombre.begins_with("pecera_"):  # el cero es el agua; la arena está en el fondo
		m.set_shader_parameter("suelo", -ArenaSuigetsu.HONDO)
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
