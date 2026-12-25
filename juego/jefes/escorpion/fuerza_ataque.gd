extends MeshInstance3D
## Lo que marca la fuerza de los ataques del escorpión, en dibujo de historieta: mientras carga, el arma
## se enciende y chupa líneas; al clavar, revienta la arena, la raja y sacude la cámara; el coletazo la levanta.
## Es solo dibujo: no decide cuándo pega ni cuánto lastima (eso está en ataques_escorpion.gd).

const TINTA := Color(0.024, 0.02, 0.039)
const ARENA := Color(0.80, 0.70, 0.43)
const VENENO := Color(0.62, 0.95, 0.20)
const CREMA := Color(1.0, 0.95, 0.72)
const ROJO := Color(1.0, 0.23, 0.18)

## color: con qué se enciende. armas: cuáles de los filos (en el orden de "armas" del ataque) se encienden.
## tamano: del resplandor. clava: en qué cuadro da contra el piso (0 = no da) y con cuánta fuerza.
## arrastra: si levanta arena por donde pasa la punta.
const ATAQUES := {
	"aguijonazo": {"color": VENENO, "armas": [0], "tamano": 1.5, "clava": 30.0, "fuerza": 1.0},
	"pinzazo": {"color": CREMA, "armas": [2], "tamano": 1.1, "clava": 25.0, "fuerza": 0.6},
	"tenaza": {"color": ROJO, "armas": [0, 1], "tamano": 1.0, "clava": 0.0, "fuerza": 0.0},
	"coletazo": {"color": VENENO, "armas": [4], "tamano": 1.4, "clava": 0.0, "fuerza": 0.0, "arrastra": true},
}
const DURA := 1.1           # segundos que queda la marca del golpe
const SACUDON := 0.22       # cuánto sacude la cámara el golpe más fuerte
const PUAS := 9
const HILOS := 14
const GRIETAS := 11
const TERRONES := 22
const GRAVEDAD := 15.0

var _malla := ArrayMesh.new()
var _puntos := PackedVector3Array()   # los triángulos de este cuadro, y sus colores
var _colores := PackedColorArray()
var _azar := PackedFloat32Array()
var _t := 0.0
var _desde_golpe := INF
var _fuerza := 0.0
var _donde := Vector3.ZERO
var _clavado := false       # este ataque ya dio contra el piso
var _polvo: Array[Dictionary] = []
var _proximo_polvo := 0.0


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _malla
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-80, -50, -80), Vector3(160, 100, 160))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.render_priority = 1
	material_override = m
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	for i in 128:
		_azar.append(azar.randf())


## Una vez por paso, con las armas ya en su lugar. "ataque" vacío = no está atacando.
func actualizar(delta: float, ataque: String, cuadro: float, datos: Dictionary, filos: Array[Filo]) -> void:
	_t += delta
	_desde_golpe += delta
	for p in _polvo:
		p.t += delta
	_polvo = _polvo.filter(func(p: Dictionary) -> bool: return p.t < 0.5)
	var a: Dictionary = ATAQUES.get(ataque, {})
	if a.is_empty() or a.clava <= 0.0 or cuadro < a.clava:
		_clavado = false
	elif not _clavado:
		_clavado = true
		_golpear(filos[a.armas[0]]._punta, a.fuerza)
	if a.get("arrastra", false) and cuadro >= datos.pega.x and cuadro < datos.pega.y:
		_proximo_polvo -= delta
		if _proximo_polvo <= 0.0:
			_proximo_polvo = 0.016
			_polvo.append({"t": 0.0, "lugar": _piso(filos[a.armas[0]]._punta), "n": randi() % 100})
	_dibujar(a, cuadro, datos, filos)


func _golpear(punta: Vector3, fuerza: float) -> void:
	_donde = _piso(punta)
	_fuerza = fuerza
	_desde_golpe = 0.0
	var cam := get_viewport().get_camera_3d() as CamaraArana
	if cam:
		cam.sacudir(SACUDON * fuerza)


func _dibujar(a: Dictionary, cuadro: float, datos: Dictionary, filos: Array[Filo]) -> void:
	_malla.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	var carga := 0.0
	if not a.is_empty() and cuadro < datos.pega.x + 1.0:
		carga = smoothstep(2.0, float(datos.fija) * 0.75, cuadro)
	if not cam or (carga <= 0.0 and _desde_golpe >= DURA and _polvo.is_empty()):
		return
	_puntos.clear()
	_colores.clear()
	var ojo := cam.global_position
	if carga > 0.0:
		for i: int in a.armas:
			_encender(filos[i], a, carga, cuadro < datos.fija, cam)
	if _desde_golpe < DURA:
		_marca(ojo)
	for p in _polvo:
		_nubecita(p, cam)
	if _puntos.is_empty():
		return
	var caras := []
	caras.resize(Mesh.ARRAY_MAX)
	caras[Mesh.ARRAY_VERTEX] = _puntos
	caras[Mesh.ARRAY_COLOR] = _colores
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, caras)


# ---- cargando

## Una estrella de púas que late alrededor del arma, y líneas que se le meten desde afuera.
func _encender(filo: Filo, a: Dictionary, carga: float, junta: bool, cam: Camera3D) -> void:
	var x := cam.global_basis.x
	var y := cam.global_basis.y
	var medio := filo._base.lerp(filo._punta, 0.45)
	# detrás del arma, para que la recorte sin taparla
	medio += (medio - cam.global_position).normalized() * 0.9
	var late := 1.0 + 0.12 * sin(_t * 46.0)
	for capa: Array in [[1.22, TINTA, 0.75], [1.0, a.color, 0.9], [0.62, CREMA, 0.85]]:
		var r: float = a.tamano * carga * late * capa[0]
		var color := Color(capa[1], capa[2])
		for i in PUAS:
			var g := TAU * (i + 0.35 * _azar[i]) / PUAS + _t * 1.6
			var largo := r * (0.85 + 0.75 * _azar[(i + int(_t * 18.0)) % 64])
			var g0 := g - PI / PUAS
			var g1 := g + PI / PUAS
			var p0 := medio + (x * cos(g0) + y * sin(g0)) * r * 0.62
			var p1 := medio + (x * cos(g1) + y * sin(g1)) * r * 0.62
			_triangulo(p0, p1, medio + (x * cos(g) + y * sin(g)) * largo, color)
			_triangulo(medio, p0, p1, color)
	if not junta:
		return
	for i in HILOS:
		var vuelta := _t * 3.2 + _azar[i + 20]
		var s := fmod(vuelta, 1.0)
		var g := TAU * _azar[(i * 7 + int(vuelta) * 13) % 128]
		var dir := x * cos(g) + y * sin(g)
		var lejos: float = a.tamano * lerpf(3.6, 1.3, s * s)
		var hasta: float = lejos + a.tamano * 1.1 * sin(s * PI)
		var fino: Vector3 = (x * -sin(g) + y * cos(g)) * 0.055 * a.tamano
		_triangulo(medio + dir * hasta - fino, medio + dir * hasta + fino, medio + dir * lejos, Color(a.color if i % 3 else CREMA, 0.9 * carga * sin(s * PI)))


# ---- el golpe

## La arena rajada, un anillo que se abre y los terrones que saltan.
func _marca(ojo: Vector3) -> void:
	var s := _desde_golpe / DURA
	var sale := clampf(_desde_golpe / 0.07, 0.0, 1.0)
	var piso := _donde + Vector3.UP * 0.07
	for i in GRIETAS:
		var g := TAU * (i + 0.6 * _azar[i]) / GRIETAS
		var largo := _fuerza * (2.2 + 2.6 * _azar[i + 12]) * sale
		var desde := piso
		var ancho := 0.30 * _fuerza
		for tramo in 3:
			var h := g + (_azar[i * 3 + tramo + 30] - 0.5) * 0.9
			var hasta := desde + Vector3(cos(h), 0, sin(h)) * largo / 3.0
			var fino := Vector3(-sin(h), 0, cos(h)) * ancho
			var afina := (2.0 - tramo) / (3.0 - tramo)
			_cuadro(desde - fino, desde + fino, hasta - fino * afina, hasta + fino * afina, Color(TINTA, 0.9 * (1.0 - s * s * s)))
			desde = hasta
			ancho *= afina
	var u := clampf(_desde_golpe / 0.32, 0.0, 1.0)
	if u < 1.0:
		var radio := _fuerza * lerpf(0.8, 5.0, 1.0 - (1.0 - u) * (1.0 - u))
		_aro(piso + Vector3.UP * 0.05, radio - 0.55 * _fuerza * (1.0 - u), radio, Color(CREMA, 0.9 * (1.0 - u)))
		_aro(piso + Vector3.UP * 0.04, radio, radio + 0.16 * _fuerza, Color(TINTA, 0.8 * (1.0 - u)))
	# la corona de arena: púas que suben y se caen
	var c := clampf(_desde_golpe / 0.42, 0.0, 1.0)
	if c < 1.0:
		for capa: Array in [[1.18, TINTA], [1.0, ARENA]]:
			for i in 14:
				var g := TAU * (i + 0.5 * _azar[i + 50]) / 14.0
				var dir := Vector3(cos(g), 0, sin(g))
				var al_lado: Vector3 = Vector3(-dir.z, 0, dir.x) * 0.5 * _fuerza * capa[0]
				var pie := _donde + dir * _fuerza * (0.7 + 1.3 * c)
				var alto: float = _fuerza * (1.5 + 1.9 * _azar[i + 64]) * sin(sqrt(c) * PI) * capa[0]
				_triangulo(pie - al_lado, pie + al_lado, pie + dir * alto * 0.55 + Vector3.UP * alto, Color(capa[1], 1.0 - c * c))
	for i in TERRONES:
		var g := TAU * _azar[i]
		var v := Vector3(cos(g) * (1.8 + 3.2 * _azar[i + 25]), 5.0 + 5.0 * _azar[i + 50], sin(g) * (1.8 + 3.2 * _azar[i + 25])) * sqrt(_fuerza)
		var p := _donde + v * _desde_golpe + Vector3.DOWN * GRAVEDAD * 0.5 * _desde_golpe * _desde_golpe
		if p.y < _donde.y:
			continue
		var r := (0.10 + 0.14 * _azar[i + 75]) * _fuerza
		_terron(p, r, ojo, _t * 9.0 + i)


func _terron(p: Vector3, r: float, ojo: Vector3, giro: float) -> void:
	var frente := (ojo - p).normalized()
	var x := frente.cross(Vector3.UP).normalized().rotated(frente, giro)
	var y := frente.cross(x)
	for capa: Array in [[1.4, TINTA, 0.0], [1.0, ARENA, 0.06]]:
		var q: Vector3 = p + frente * capa[2]
		var l: float = r * capa[0]
		_triangulo(q - x * l, q + y * l, q + x * l * 0.9, capa[1])
		_triangulo(q - x * l, q - y * l * 0.8, q + x * l * 0.9, capa[1])


## Arena que levanta la cola al barrer: una púa que sube y se deshace.
func _nubecita(p: Dictionary, cam: Camera3D) -> void:
	var s: float = p.t / 0.5
	var x := cam.global_basis.x
	var n: int = p.n
	var lado := x * (_azar[n] - 0.5) * 1.2
	var alto := (0.8 + 1.5 * _azar[n + 20]) * sin(sqrt(s) * PI)
	for capa: Array in [[1.25, TINTA], [1.0, ARENA]]:
		var ancho: float = 0.34 * (1.0 - 0.5 * s) * capa[0]
		_triangulo(p.lugar - x * ancho, p.lugar + x * ancho, p.lugar + lado + Vector3.UP * alto * capa[0], Color(capa[1], 1.0 - s * s))


# ---- dibujar

func _piso(punto: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(punto + Vector3.UP * 3.0, punto + Vector3.DOWN * 8.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position if r else punto


func _aro(centro: Vector3, adentro: float, afuera: float, color: Color) -> void:
	for i in 28:
		var a := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 28.0)
		var b := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 1) / 28.0)
		_cuadro(centro + a * adentro, centro + a * afuera, centro + b * adentro, centro + b * afuera, color)


func _cuadro(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangulo(a, b, c, color)
	_triangulo(b, d, c, color)


func _triangulo(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_puntos.append(a)
	_puntos.append(b)
	_puntos.append(c)
	for i in 3:
		_colores.append(color)
