class_name MarcasObi
extends Node3D
## Las marcas que deja el obi de Kiyohime en un enemigo. Cada golpe del combo pone una escama, el triángulo del dibujo de la tela,
## hasta cinco: con el lugar de la sexta forman un triángulo grande. Siempre son los golpes seguidos que lleva (katana.gd, seguidos):
## si le pegan a la araña se rompen y se empieza de cero. Por cada una, el golpe que sigue pega más. El que cierra
## el combo pone la última: la tela se le enrosca al enemigo como una serpiente, aprieta, y las descarga juntas en un solo número.
## Cuelga de la Vida del marcado. Cuándo está atado el obi lo decide arana/katana.gd.

const TOPE := 5
## Cuánto más pega cada golpe por marca, y cuánto daño suma cada una al descargarlas.
const SUMA := 0.04
const DESCARGA := 13.0
## Cuando la racha está por cortarse titilan, desde esto antes.
const TITILA := 2.5
## Cuánto tarda la tela en enroscarse y cerrarse, y con cuánta fuerza sacude.
const APRIETA := 0.60
const FUERZA := 2.4
const JADE := Color("1a9e8c")
const JADE_HONDO := Color("0f5b56")
const COBRE := Color("d97c41")
const CLARO := Color("ffe2bd")
const TINTA := Color(0.106, 0.071, 0.094)
## El dibujo: el lado de cada escama, y cuánto se acerca a la cámara para que no la tape el cuerpo.
const LADO := 0.42
const ADELANTE := 0.6
## Dónde va cada una, en filas: tres abajo, dos en el medio y la que cierra arriba.
const LUGARES: Array[Vector2] = [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0, 1)]
## El medio del triángulo grande, en filas, y su lado, en escamas.
const CENTRO := Vector2(0, -0.333)
const LADO_GRANDE := 3.75
## Cada golpe: cuánto tarda la escama en clavarse, y cuánto dura el destello y el lazo que le da la tela.
const CLAVA := 0.15
const DESTELLO := 0.42
## La tela que se enrosca (por dónde, lo dice EnvolturaObi): cuánto más afuera empieza, cuánto queda contra el cuerpo, y en
## cuántos tramos va cada vuelta. ANCHO: la mitad del ancho del lazo que da con cada golpe.
const SUELTA := 1.55
const PEGADA := 1.05
const TRAMOS := 22
const ANCHO := 0.19
## Al reventar: cuánto dura, cuántas esquirlas y cuántas lenguas de fuego.
const REVIENTA := 0.60
const ESQUIRLAS := 30
const LENGUAS := 12
## Sin descargar, las escamas se sueltan y se caen en esto.
const SE_VA := 0.45

var vida: Vida
var cuantas := 0
var _arana: Node3D
var _zona: ZonaGolpeable
var _punto := Vector3.ZERO     # dónde pegó el último, en los ejes de esa zona
var _nacen := PackedFloat32Array()   # hace cuánto está cada una
var _t := 0.0
var _apretando := -1.0         # hace cuánto; negativo, todavía no
var _yendo := -1.0
var _descarga := 0
var _esquirlas: Array[Vector3] = []
var _envuelve: EnvolturaObi
var _luz := OmniLight3D.new()
var _dibujo := ImmediateMesh.new()
var _tela := ImmediateMesh.new()


static func de(quien: Vida) -> MarcasObi:
	for n in quien.get_children():
		if n is MarcasObi and not n.is_queued_for_deletion() and n._yendo < 0.0 and n._apretando < 0.0:
			return n
	return null


## Al golpe le agrega lo que valen las marcas que ya lleva puestas. Lo llama la vida que lo recibe, antes de defenderse.
static func sumar(golpe: Golpe) -> void:
	if golpe.sin_marcas < 0.0:
		golpe.sin_marcas = golpe.dano
	golpe.dano = golpe.sin_marcas * (1.0 + SUMA * mini(golpe.autor.katana.seguidos, TOPE))


## El corte ya entró: deja la marca, o las descarga si cierra. Lo que se frena o rebota no marca.
static func pegar(arana: Node3D, zona: ZonaGolpeable, golpe: Golpe) -> void:
	if golpe.resultado != Golpe.Resultado.RECIBIDO or golpe.duro or zona.vida.actual <= 0.0:
		return
	var van: int = arana.katana.acertar()
	var m := de(zona.vida)
	if not m:  # si le venía pegando a otro, la racha se pasa a este
		m = MarcasObi.new()
		m.vida = zona.vida
		m._arana = arana
		zona.vida.add_child(m)
	m._mover_a(zona, golpe.punto)
	if golpe.cierra:
		m._marcar(TOPE)
		m._apretar()
		arana.katana.cortar_seguidos()
	else:
		m._marcar(van)
		for otra: MarcasObi in arana.get_tree().get_nodes_in_group("marcas_obi"):
			if otra.cuantas < van:
				otra.irse()


func _ready() -> void:
	add_to_group("marcas_obi")
	top_level = true
	for capa: Array in [[_dibujo, true], [_tela, false]]:
		var malla := MeshInstance3D.new()
		malla.mesh = capa[0]
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malla.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.no_depth_test = capa[1]
		m.render_priority = 20 if capa[1] else 2
		malla.material_override = m
		add_child(malla)
	_luz.light_color = JADE.lightened(0.35)
	_luz.light_energy = 0.0
	_luz.omni_range = 9.0
	add_child(_luz)


func _mover_a(zona: ZonaGolpeable, punto: Vector3) -> void:
	_zona = zona
	_punto = zona.to_local(punto)


func _marcar(van: int) -> void:
	if cuantas >= mini(van, TOPE):
		return
	cuantas = mini(van, TOPE)
	while _nacen.size() < cuantas:
		_nacen.append(0.0)
	Sonidos.tocar(_arana, "tela_pega", -2.0, 0.9 + 0.12 * cuantas)
	if cuantas == TOPE:  # listas para descargar
		Sonidos.tocar(_arana, "serpiente_campana", -8.0, 1.8)


func _apretar() -> void:
	_apretando = 0.0
	_descarga = cuantas
	_envuelve = EnvolturaObi.new(vida.get_parent())
	_luz.omni_range = 9.0 * _envuelve.grande
	_nacen.append(0.0)
	for i in ESQUIRLAS:
		_esquirlas.append(Vector3(randf_range(-1, 1), randf_range(-0.35, 1), randf_range(-1, 1)).normalized() * randf_range(4.0, 10.0))
	Sonidos.tocar(_arana, "tela_tira", 3.0, 0.65)
	Sonidos.tocar(_arana, "serpiente_escamas", 3.0, 1.2)


## Se rompe sin descargar.
func irse() -> void:
	if _apretando < 0.0 and _yendo < 0.0:
		_yendo = 0.0
		if is_instance_valid(_arana):
			Sonidos.tocar(_arana, "tela_tira", -4.0, 0.55)


func _physics_process(delta: float) -> void:
	if _apretando >= 0.0 and _yendo < 0.0:
		_apretando += delta
		if _apretando >= APRIETA:
			_yendo = 0.0
			_descargar()


func _descargar() -> void:
	if not is_instance_valid(_arana) or not is_instance_valid(_zona) or vida.actual <= 0.0:
		return
	var golpe := Golpe.new(DESCARGA * _descarga, FUERZA, _arana)
	golpe.aprieta = true
	golpe.corta = true
	golpe.de_lejos = true  # no es la katana: no se la frena ni se la contesta
	golpe.zona = _zona
	golpe.punto = _zona.to_global(_punto)
	golpe.direccion = ((golpe.punto - _arana.global_position) * Vector3(1, 0, 1)).normalized()
	vida.recibir(golpe)
	Impacto.mostrar(_arana.get_parent(), golpe)
	Sonidos.tocar(_arana, "serpiente_campana", 0.0, 1.25)


func _process(delta: float) -> void:
	_t += delta
	for i in _nacen.size():
		_nacen[i] += delta
	if _yendo >= 0.0:
		_yendo += delta
	if _yendo > (REVIENTA if _apretando >= 0.0 else SE_VA) or not is_instance_valid(_zona) or _envuelve and not _envuelve.sirve():
		queue_free()
		return
	if vida.actual <= 0.0:
		irse()
	global_transform = Transform3D(Basis.IDENTITY, _zona.to_global(_punto))
	_dibujo.clear_surfaces()
	_tela.clear_surfaces()
	_luz.light_energy = _cuanta_luz()
	if _envuelve:
		_envuelve.poner()
		_luz.position = _envuelve.medio() - global_position
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var a := cam.global_basis.x
	var b := cam.global_basis.y
	var centro := (cam.global_position - global_position).normalized() * ADELANTE
	_dibujo.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_tela.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if _apretando < 0.0:
		_dibujar_golpe(centro, a, b)
		_dibujar_marcas(centro, a, b)
	elif _yendo < 0.0:
		_dibujar_enrosque(centro, a, b)
	else:
		_dibujar_estallido(centro, a, b)
	_triangulo(_dibujo, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Color.TRANSPARENT)  # Godot se queja si quedan vacías
	_triangulo(_tela, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Color.TRANSPARENT)
	_dibujo.surface_end()
	_tela.surface_end()


func _cuanta_luz() -> float:
	if _apretando >= 0.0:
		return 2.5 * pow(_apretando / APRIETA, 2.0) if _yendo < 0.0 else 5.0 * pow(1.0 - _yendo / REVIENTA, 2.0)
	return 1.5 * pow(1.0 - clampf(_nacen[-1] / DESTELLO, 0.0, 1.0), 2.0) if _nacen else 0.0


# ---- las marcas

## Las que tiene y el hueco de las que faltan. Con las cinco, el triángulo grande se prende y late: falta cerrar.
func _dibujar_marcas(centro: Vector3, a: Vector3, b: Vector3) -> void:
	var queda := 1.0 - clampf(_yendo / SE_VA, 0.0, 1.0) if _yendo >= 0.0 else 1.0
	if _yendo < 0.0 and is_instance_valid(_arana) and _arana.katana.seguidos_queda < TITILA:
		queda *= 0.6 + 0.4 * sin(_t * 16.0)
	var lleno := cuantas >= TOPE
	var late := 0.5 + 0.5 * sin(_t * (11.0 if lleno else 7.0))
	var medio := _en_filas(CENTRO, a, b)
	if lleno and _yendo < 0.0:
		var nace := clampf(_nacen[-1] / 0.2, 0.0, 1.0)
		var lado := LADO * LADO_GRANDE * (lerpf(1.7, 1.0, nace) + 0.05 * late)
		_marco(centro + medio, a, b, lado + 0.10, 0.17, Color(TINTA, queda * nace))
		_marco(centro + medio, a, b, lado, 0.09, Color(COBRE.lerp(CLARO, late), queda * nace))
	for i in LUGARES.size():
		var lugar := centro + _en_filas(LUGARES[i], a, b)
		if _yendo >= 0.0:  # se sueltan y se caen, cada una para su lado
			if i < cuantas:
				var cae := _yendo / SE_VA
				var gira := cae * (3.0 + i) * (1.0 if i % 2 == 0 else -1.0)
				_escama_entera(lugar + a * LUGARES[i].x * 0.9 * cae + b * (0.5 * cae - 2.4 * cae * cae), a.rotated(a.cross(b), gira), b.rotated(a.cross(b), gira),
						1.0 - 0.4 * cae, 0.0, queda)
			continue
		if i >= cuantas:  # el hueco que falta llenar
			_escama(lugar, a, b, LADO * 0.80, Color(COBRE, 0.75 * late * queda) if lleno else Color(JADE_HONDO, 0.30 * queda))
			continue
		var nace: float = _nacen[i]
		var clava := pow(1.0 - clampf(nace / CLAVA, 0.0, 1.0), 2.0)  # llega enorme y girando
		var rebota := 0.22 * sin(clampf((nace - CLAVA) / 0.16, 0.0, 1.0) * PI)
		_escama_entera(lugar, a.rotated(a.cross(b), clava * 2.4), b.rotated(a.cross(b), clava * 2.4), 1.0 + 3.0 * clava + rebota,
				maxf(clampf(1.0 - nace / 0.30, 0.0, 1.0), 0.3 * late * cuantas / TOPE), queda)


## El golpe que la puso: rayos, un triángulo que se abre, y la tela que le pega un lazo. Cada uno es más grande que el de antes.
func _dibujar_golpe(centro: Vector3, a: Vector3, b: Vector3) -> void:
	if not _nacen or _nacen[-1] > DESTELLO or _yendo >= 0.0:
		return
	var s: float = _nacen[-1] / DESTELLO
	var fuerza := 0.75 + 0.13 * cuantas
	var lugar := centro + _en_filas(LUGARES[cuantas - 1], a, b)
	var abre := 1.0 - pow(1.0 - s, 3.0)
	_rayos(lugar, a, b, 7 + cuantas, 0.35 + abre * 0.9, (0.5 + abre * 1.5) * fuerza, 0.10 * (1.0 - s), cuantas * 0.7, Color(CLARO, 1.0 - s))
	_marco(lugar, a, b, (0.5 + 2.6 * abre) * fuerza, 0.20 * (1.0 - s), Color(JADE.lightened(0.25), 1.0 - s * s))
	# el lazo, cada vez para otro lado
	var ejes := Basis(Vector3.RIGHT.rotated(Vector3.UP, cuantas * 2.3), 0.5) * Basis(Vector3.UP, cuantas * 1.9)
	var punta := clampf(s / 0.45, 0.0, 1.0)
	var cola := clampf((s - 0.5) / 0.5, 0.0, 1.0)
	var radio := lerpf(1.7, 0.95, abre) * fuerza
	_cinta(func(q: float) -> Vector3: return ejes * Vector3(sin(q * TAU * 1.25), (q - 0.5) * 0.5, cos(q * TAU * 1.25)) * radio,
			cola, punta, 36, ANCHO * 0.85, 1.0, 0.0)


# ---- la descarga

## La tela le recorre el cuerpo enroscándosele como una serpiente, se cierra de golpe, y le corre una luz por encima hasta que
## revienta. Las escamas giran, se abren para tomar envión y se juntan.
func _dibujar_enrosque(centro: Vector3, a: Vector3, b: Vector3) -> void:
	var s := clampf(_apretando / APRIETA, 0.0, 1.0)
	var cierra := pow(clampf((s - 0.52) / 0.26, 0.0, 1.0), 2.0)
	var tiembla := 0.02 * sin(_t * 90.0) * smoothstep(0.78, 1.0, s)
	_enroscar(lerpf(SUELTA, PEGADA, cierra) + tiembla, smoothstep(0.0, 0.58, s), s * 2.0, 1.0, 0.0, smoothstep(0.6, 1.0, s))
	var grande := _tamano()
	var junta := (1.0 + 0.45 * sin(clampf(s / 0.6, 0.0, 1.0) * PI * 0.5) - 1.05 * cierra) * grande
	var eje := a.cross(b)
	var gira := -TAU * s * s
	var ga := a.rotated(eje, gira)
	var gb := b.rotated(eje, gira)
	var medio := centro + _en_filas(CENTRO, a, b)
	_rayos(medio, a, b, 16, lerpf(3.4, 0.9, s) * grande, lerpf(4.4, 1.6, s) * grande, 0.05 * grande, s, Color(CLARO, 0.8 * s))  # todo va para el medio
	_marco(medio, ga, gb, LADO * LADO_GRANDE * junta + 0.10, 0.18, Color(TINTA, 1.0))
	_marco(medio, ga, gb, LADO * LADO_GRANDE * junta, 0.10, Color(COBRE.lerp(CLARO, s), 1.0))
	for i in LUGARES.size():
		if i < _descarga or i == LUGARES.size() - 1:
			_escama_entera(medio + _en_filas(LUGARES[i] - CENTRO, ga, gb) * junta, ga, gb, lerpf(1.0, grande, s), 0.3 + 0.7 * s, 1.0)


## Las escamas son un dibujo: crecen con el enemigo, pero menos que él.
func _tamano() -> float:
	return pow(_envuelve.grande, 0.6)


## Reventó: la tela salta del cuerpo en pedazos, vuelan esquirlas de todo su largo, dos triángulos se abren y un fuego de jade le
## sale del piso.
func _dibujar_estallido(centro: Vector3, a: Vector3, b: Vector3) -> void:
	var s := clampf(_yendo / REVIENTA, 0.0, 1.0)
	var abre := 1.0 - pow(1.0 - s, 3.0)
	var fuerza := lerpf(0.7, 1.0, float(_descarga) / TOPE)
	var grande := _envuelve.grande * fuerza
	var piso := _envuelve.piso() - global_position.y
	for i in LENGUAS:
		_lengua(i, piso, s, grande)
	var pie := _envuelve.medio() - global_position
	pie.y = piso + 0.06
	_aro(pie, lerpf(1.0, 4.4, abre) * grande, 0.5 * (1.0 - s) * grande, Color(JADE.lightened(0.2), 1.0 - s))
	_aro(pie + Vector3.UP * 0.01, lerpf(0.7, 3.4, abre) * grande, 0.2 * (1.0 - s) * grande, Color(CLARO, 1.0 - s))
	_enroscar(lerpf(PEGADA, 2.1, abre), 1.0, 2.0 + abre * 0.7, pow(1.0 - s, 1.5), s, 1.0 - s)
	var medio := centro + _en_filas(CENTRO, a, b)
	var dibujo := _tamano() * fuerza
	_rayos(medio, a, b, 14, (0.5 + abre * 2.2) * dibujo, (1.6 + abre * 3.4) * dibujo, 0.16 * (1.0 - s) * dibujo, 0.3, Color(CLARO, 1.0 - s))
	for n in 2:
		var q := clampf(s * 1.4 - n * 0.2, 0.0, 1.0)
		if q > 0.0:
			var gira := (1.0 - pow(1.0 - q, 3.0)) * (0.5 if n % 2 == 0 else -0.5)
			_marco(medio, a.rotated(a.cross(b), gira), b.rotated(a.cross(b), gira), lerpf(0.8, 6.2 - n * 1.1, 1.0 - pow(1.0 - q, 3.0)) * dibujo,
					0.26 * (1.0 - q) * dibujo, Color([CLARO, COBRE][n], 1.0 - q * q))
	for i in roundi(ESQUIRLAS * fuerza):
		var va := _esquirlas[i]
		var p := _envuelve.punto(float(i) / ESQUIRLAS, i * 2.4) - global_position + va * abre * 0.24 * grande + Vector3.DOWN * 3.5 * s * s
		var g := s * (6.0 + i % 5) + i
		var lado := (0.20 + 0.05 * (i % 4)) * (1.0 - s * s) * dibujo
		var ga := a.rotated(a.cross(b), g)
		var gb := b.rotated(a.cross(b), g) * maxf(absf(cos(g * 1.3)), 0.25)
		_escama(p, ga, gb, lado * 1.5, Color(TINTA, 1.0 - s * s))
		_escama(p, ga, gb, lado, Color(COBRE.lerp(CLARO, 1.0 - s) if i % 3 == 0 else JADE.lightened(0.3 * (1.0 - s)), 1.0 - s * s))


## La tela alrededor del cuerpo, hasta esa parte del largo.
func _enroscar(suelta: float, hasta: float, giro: float, alfa: float, rota: float, prende: float) -> void:
	var e := _envuelve
	_cinta(func(q: float) -> Vector3: return e.punto(q, q * TAU * e.vueltas + giro, suelta) - global_position,
			0.0, hasta, ceili(TRAMOS * e.vueltas * maxf(hasta, 0.2)), e.ancho, alfa, rota, prende,
			func(q: float) -> Vector3: return (e.punto(q + 0.02, q * TAU * e.vueltas + giro, suelta) - e.punto(q - 0.02, q * TAU * e.vueltas + giro, suelta)).normalized())


## Una llama: sale del piso contra el cuerpo, sube de golpe, se dobla y se consume. Rodean al que está parado; al que está
## echado le salen a lo largo, de los dos lados.
func _lengua(i: int, piso: float, s: float, fuerza: float) -> void:
	var q := clampf(s * 1.25 - 0.06 * (i % 3), 0.0, 1.0)
	var pie: Vector3
	var desde: Vector3
	if _envuelve.parado:
		pie = _envuelve.punto(0.1, TAU * i / LENGUAS + s * 0.8, lerpf(1.1, 1.7, q))
		desde = _envuelve.punto(0.1, 0.0, 0.0)
	else:
		var largo := (i / 2 + 0.5) / (LENGUAS / 2)
		pie = _envuelve.punto(largo, PI * (0.5 if i % 2 == 0 else 1.5), lerpf(1.1, 2.0, q))
		desde = _envuelve.punto(largo, 0.0, 0.0)
	var afuera := ((pie - desde) * Vector3(1, 0, 1)).normalized()
	var costado := Vector3(afuera.z, 0, -afuera.x)
	pie -= global_position
	pie.y = piso
	if not _envuelve.parado:  # el echado es bajo: si no, lo tapan
		fuerza *= 0.6
	var alto := (2.0 + 0.7 * (i % 3)) * sin(pow(q, 0.45) * PI) * fuerza
	var ancho := 0.40 * (1.0 - q * 0.7) * fuerza
	for capa: Array in [[1.22, 1.08, TINTA, 0.0], [1.0, 1.0, JADE, 0.012], [0.62, 0.70, JADE.lightened(0.45), 0.024], [0.30, 0.42, CLARO, 0.036]]:
		var w: Vector3 = costado * ancho * capa[0]
		var h: float = alto * capa[1]
		var sale: Vector3 = pie + afuera * capa[3]
		var panza := sale + Vector3.UP * h * 0.32 + costado * 0.10 * fuerza * sin(_t * 22.0 + i)
		var punta := sale + Vector3.UP * h + costado * 0.35 * fuerza * sin(_t * 15.0 + i * 1.7) + afuera * 0.25
		var color := Color(capa[2] as Color, 1.0 - q * q)
		_triangulo(_tela, sale - w * 0.5, sale + w * 0.5, panza + w, color)
		_triangulo(_tela, sale - w * 0.5, panza + w, panza - w, color)
		_triangulo(_tela, panza - w, panza + w, punta, color)


# ---- las piezas

## De filas y columnas del dibujo a la pantalla.
func _en_filas(lugar: Vector2, a: Vector3, b: Vector3) -> Vector3:
	return (a * lugar.x + b * lugar.y * 0.866) * LADO * 1.06


## La escama con su borde: qué tan grande, cuánto prende el cobre, y cuánto se ve.
func _escama_entera(centro: Vector3, a: Vector3, b: Vector3, grande: float, prende: float, queda: float) -> void:
	_escama(centro, a, b, LADO * 1.20 * grande, Color(TINTA, queda))
	_escama(centro, a, b, LADO * 0.98 * grande, Color(JADE.lerp(CLARO, prende * 0.35), queda))
	_escama(centro, a, b, LADO * 0.64 * grande, Color(COBRE.lerp(CLARO, prende), queda))


## Un triángulo con el centro ahí.
func _escama(centro: Vector3, a: Vector3, b: Vector3, lado: float, color: Color) -> void:
	_triangulo(_dibujo, centro + (b * -0.289 - a * 0.5) * lado, centro + b * 0.577 * lado, centro + (b * -0.289 + a * 0.5) * lado, color)


## Un triángulo hueco.
func _marco(centro: Vector3, a: Vector3, b: Vector3, lado: float, grosor: float, color: Color) -> void:
	var puntas: Array[Vector3] = [b * -0.289 - a * 0.5, b * 0.577, b * -0.289 + a * 0.5]
	var adentro := maxf(lado - grosor * 3.46, 0.0)
	for i in 3:
		var u := puntas[i]
		var v := puntas[(i + 1) % 3]
		_triangulo(_dibujo, centro + u * lado, centro + v * lado, centro + u * adentro, color)
		_triangulo(_dibujo, centro + v * lado, centro + v * adentro, centro + u * adentro, color)


## Rayos en ronda, de un radio al otro, en punta para los dos lados. Los hay largos y cortos.
func _rayos(centro: Vector3, a: Vector3, b: Vector3, cuantos: int, desde: float, hasta: float, ancho: float, giro: float, color: Color) -> void:
	for i in cuantos:
		var g := giro + TAU * (i + 0.3 * sin(i * 5.1)) / cuantos
		var va := a * cos(g) + b * sin(g)
		var costado := (b * cos(g) - a * sin(g)) * ancho
		var lejos := lerpf(desde, hasta, 1.0 if i % 2 == 0 else 0.6)
		var panza := centro + va * lerpf(desde, lejos, 0.35)
		_triangulo(_dibujo, centro + va * desde, panza + costado, panza - costado, color)
		_triangulo(_dibujo, panza + costado, centro + va * lejos, panza - costado, color)


## Un aro acostado en el piso.
func _aro(centro: Vector3, radio: float, grosor: float, color: Color) -> void:
	for i in 36:
		var u := Vector3(sin(TAU * i / 36), 0, cos(TAU * i / 36))
		var v := Vector3(sin(TAU * (i + 1) / 36), 0, cos(TAU * (i + 1) / 36))
		_triangulo(_tela, centro + u * radio, centro + v * radio, centro + u * (radio - grosor), color)
		_triangulo(_tela, centro + v * radio, centro + v * (radio - grosor), centro + u * (radio - grosor), color)


## La tela del obi por ese camino, entre desde y hasta (de 0 a 1): borde, jade y el dibujo de cobre. La cola termina en punta; la
## cabeza se ensancha y también. "Rota" es cuánto se separaron los pedazos, "prende" la luz que la recorre, y "a_lo_ancho" para
## dónde va su ancho en cada punto (sin eso, parada).
func _cinta(camino: Callable, desde: float, hasta: float, tramos: int, ancho: float, alfa: float, rota: float, prende := 0.0, a_lo_ancho := Callable()) -> void:
	if hasta - desde < 0.01:
		return
	var antes: Vector3 = camino.call(desde)
	var medio_antes := Vector3.ZERO
	for i in range(1, tramos + 1):
		var q := float(i) / tramos
		var en := lerpf(desde, hasta, q)
		var p: Vector3 = camino.call(en)
		var medio: Vector3 = (a_lo_ancho.call(en) if a_lo_ancho.is_valid() else Vector3.UP) * ancho * minf(q * 5.0, 1.0) * (1.0 + 0.75 * smoothstep(0.80, 0.92, q)) * minf((1.0 - q) * 14.0, 1.0)
		var u := antes
		var v := p
		var w0 := medio_antes
		var w1 := medio
		antes = p
		medio_antes = medio
		if rota > 0.0:  # de a tres tramos, cada pedazo se achica sobre su medio
			if i % 3 == 0:
				continue
			var suelto := w1.normalized() * 2.5 * ancho * rota * sin(i / 3 * 2.4)
			u += suelto
			v += suelto
			w0 *= 1.0 - rota * 0.6
			w1 *= 1.0 - rota * 0.6
		var luz := prende * pow(maxf(sin(q * 14.0 - _t * 26.0), 0.0), 2.0)
		_faja(u, v, w0, -w0, w1, -w1, (JADE if i % 2 == 0 else JADE_HONDO.lerp(JADE, 0.7)).lerp(CLARO, luz * 0.7), alfa)
		_faja(u, v, w0 * 1.28, w0, w1 * 1.28, w1, TINTA, alfa)
		_faja(u, v, -w0, -w0 * 1.28, -w1, -w1 * 1.28, TINTA, alfa)
		# la escama de cobre, apenas afuera de cada cara
		var cara := (v - u).cross(w0 + w1).normalized() * 0.012
		for lado: float in [-1.0, 1.0]:
			_triangulo(_tela, u - w0 * 0.6 + cara * lado, (u + v) * 0.5 + (w0 + w1) * 0.3 + cara * lado, v - w1 * 0.6 + cara * lado, Color(COBRE.lerp(CLARO, luz), alfa))


func _faja(u: Vector3, v: Vector3, u_arriba: Vector3, u_abajo: Vector3, v_arriba: Vector3, v_abajo: Vector3, color: Color, alfa: float) -> void:
	_triangulo(_tela, u + u_arriba, v + v_arriba, u + u_abajo, Color(color, alfa))
	_triangulo(_tela, v + v_arriba, v + v_abajo, u + u_abajo, Color(color, alfa))


func _triangulo(en: ImmediateMesh, u: Vector3, v: Vector3, w: Vector3, color: Color) -> void:
	en.surface_set_color(color)
	en.surface_add_vertex(u)
	en.surface_add_vertex(v)
	en.surface_add_vertex(w)
