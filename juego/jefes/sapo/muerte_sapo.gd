class_name MuerteSapo
extends Node3D
## Cómo muere el sapo: sereno, como un monje. Se sienta a meditar, para la lluvia, suena un último golpe de tambor y se
## vuelve piedra desde abajo. Se le escapa la lengua, que es lo único que no se vuelve piedra. Una ranita se le sube a la
## cabeza, como a cualquier estatua de jardín, y se larga a llover solo. Los momentos, en segundos:

const SILENCIO := 3.6
const PIEDRA := Vector2(4.4, 7.6)
const LENGUA := 6.0
const RANA := 8.3
const LLUEVE := 9.6
const LISTA := 10.6

const LEJOS := 19.0
const ALTO := 1.6
## De qué altura a qué altura va la piedra, desde el piso.
const SUBE := Vector2(-0.4, 10.5)
## Los saltos de la ranita: de dónde sale, respecto del sapo, dónde apoya en el camino, y cuánto dura y sube cada uno.
const SALE := Vector3(-6.0, 0.0, 6.5)
const SALTA := 0.42
const ENTRE := 0.22
const ALTO_SALTO := 1.7

var sapo: Node3D
var lista := false
var t := 0.0
var _hecho := {}
var _piedra: Array[ShaderMaterial] = []
var _rana: Node3D
var _apoyos: Array[Vector3] = []


func empezar(de: Node3D) -> void:
	sapo = de
	top_level = true
	global_position = sapo.global_position
	for malla: MeshInstance3D in sapo.modelo.find_children("*", "MeshInstance3D", true, false):
		var m := malla.material_override as ShaderMaterial
		if m and m.shader == EstiloComic.COMIC:
			m.shader = EstiloComic.COMIC_PIEDRA
			m.set_shader_parameter("piedra_y", -1000.0)
			_piedra.append(m)


func mira() -> Vector3:
	return global_position + Vector3.UP * lerpf(3.6, 4.4, smoothstep(PIEDRA.x, PIEDRA.y, t))


func frente() -> Vector3:
	return (sapo.global_basis.z * Vector3(1, 0, 1)).normalized()


func _physics_process(delta: float) -> void:
	t += delta
	if t > SILENCIO and _una("golpe"):
		Sonidos.tocar(self, "sapo_tambor", -3.0, 0.72)
		get_tree().call_group("camara_accion", "sacudir", 0.05)
		sapo.modelo.latir()
	if t > PIEDRA.x and t < PIEDRA.y + 0.5:
		if _una("cruje"):
			Sonidos.tocar(self, "sapo_aplasta", -9.0, 0.6)
		var va := (t - PIEDRA.x) / (PIEDRA.y - PIEDRA.x)
		for m in _piedra:
			m.set_shader_parameter("piedra_y", global_position.y + lerpf(SUBE.x, SUBE.y, clampf(va, 0.0, 1.0)))
		# los de abajo primero: cuando la piedra llega al pecho ya no respira
		sapo.modelo.vivo = 1.0 - smoothstep(0.0, 0.45, va)
	if t > LENGUA:
		if _una("lengua"):
			Sonidos.tocar(self, "sapo_lengua", -10.0, 0.7)
		sapo.modelo.lengua_floja = _rebote((t - LENGUA) / 0.9)
	if t > RANA - 0.05:
		_subir_rana()
	if t > LLUEVE and _una("llueve"):
		sapo.lluvia.empezar_mansa(sapo)
	lista = t > LISTA
	if t > LISTA + 1.0:
		set_physics_process(false)


func _una(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true


## Cae y rebota un poco antes de quedarse.
func _rebote(s: float) -> float:
	s = clampf(s, 0.0, 1.0)
	return 1.0 - exp(-5.0 * s) * cos(s * 14.0) * (1.0 - s)


# ---- la ranita

func _subir_rana() -> void:
	if not _rana:
		_rana = _hacer_rana()
		add_child(_rana)
		var ejes := Basis(Vector3.UP, sapo.global_rotation.y)
		var cima: Vector3 = sapo.modelo.lugar_cabeza()
		var base := global_position + ejes * SALE
		var tambor: Vector3 = sapo.modelo.lugar_tambor()
		_apoyos = [base, base.lerp(tambor, 0.5) * Vector3(1, 0, 1) + Vector3.UP * global_position.y, tambor, cima]
	var va := t - RANA
	var cual := clampi(int(va / (SALTA + ENTRE)), 0, _apoyos.size() - 2)
	var s := clampf((va - cual * (SALTA + ENTRE)) / SALTA, 0.0, 1.0)
	var a := _apoyos[cual]
	var b := _apoyos[cual + 1]
	var alto := ALTO_SALTO + maxf(b.y - a.y, 0.0) * 0.35
	_rana.global_position = a.lerp(b, s) + Vector3.UP * alto * 4.0 * s * (1.0 - s)
	if s > 0.0 and _una("salta%d" % cual):
		Sonidos.tocar(self, "sapo_croa" if cual == _apoyos.size() - 2 else "sapo_rebota", -15.0, 2.1)
	var d := b - a
	var mirando := atan2(d.x, d.z) if s < 1.0 or cual < _apoyos.size() - 2 else sapo.global_rotation.y
	_rana.global_rotation.y = lerp_angle(_rana.global_rotation.y, mirando, 0.12)
	# se estira al saltar y se aplasta al caer
	var estira := 1.0 + 0.35 * sin(PI * s) if s < 1.0 else 1.0 - 0.25 * exp(-8.0 * maxf(va - cual * (SALTA + ENTRE) - SALTA, 0.0))
	_rana.scale = Vector3(1.0 / sqrt(estira), estira, 1.0 / sqrt(estira))


static func _hacer_rana() -> Node3D:
	var r := Node3D.new()
	r.name = "Ranita"
	var verde := Color("7fc23c")
	_bola(r, Vector3(0, 0.38, 0), Vector3(0.95, 0.72, 1.05), verde)
	_bola(r, Vector3(0, 0.62, 0.36), Vector3(0.82, 0.52, 0.66), verde)
	_bola(r, Vector3(0, 0.34, 0.34), Vector3(0.70, 0.44, 0.60), Color("f2e8b8"))
	for lado: float in [-1.0, 1.0]:
		_bola(r, Vector3(0.24 * lado, 0.88, 0.40), Vector3(0.30, 0.32, 0.30), Color("fff6dc"))
		_bola(r, Vector3(0.27 * lado, 0.90, 0.51), Vector3(0.13, 0.20, 0.12), Color("1b1218"), false)
		_bola(r, Vector3(0.46 * lado, 0.24, -0.12), Vector3(0.38, 0.46, 0.76), Color("69a832"))
		_bola(r, Vector3(0.40 * lado, 0.07, 0.42), Vector3(0.24, 0.12, 0.34), Color("69a832"))
	return r


static func _bola(en: Node3D, lugar: Vector3, medida: Vector3, color: Color, con_tinta := true) -> void:
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 20
	esfera.rings = 10
	var m := MeshInstance3D.new()
	m.mesh = esfera
	m.position = lugar
	m.scale = medida
	m.material_override = EstiloComic.pintura(null, color)
	en.add_child(m)
	if con_tinta:
		EstiloComic.agregar_tinta(m, 0, 2.2, 9.0)
