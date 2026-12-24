class_name TelaranaArana
extends Node3D
## Las telarañas: salen hacia donde apunta el mouse y quedan pegadas donde tocan.
## "pegada" avisa dónde quedó cada una: con eso la araña se engancha (arana.gd).

signal pegada(punto: Vector3, normal: Vector3, contra: Node3D)

const VELOCIDAD := 34.0
const ESPERA := 0.35
## Cuánto se ve la tela desde que se pega. En los enemigos, casi nada: que no tape la pelea.
const DURA := 2.5
const DURA_ENEMIGO := 0.6
const SE_BORRA := 0.2      # lo último de ese tiempo, achicándose
const ANCHO := 0.022
## De dónde sale, en ejes de la araña.
const BOCA := Vector3(0, 0.95, 0.95)
const ALCANCE := 45.0

class Hilo:
	var fin: Vector3
	var normal: Vector3
	var contra: Node3D
	var avance := 0.0
	var pegado := false
	var suelto := 0.0      # de 0 a 1: se afloja y desaparece
	var origen: Vector3

var telas: Array[Node3D] = []
var _hilos: Array[Hilo] = []
var _espera := 0.0
var _enganche: Hilo        # el hilo del que está tirando la araña
var _dibujo := MeshInstance3D.new()

@onready var arana: Node3D = get_parent()

static var _blanco: StandardMaterial3D
static var _tinta: StandardMaterial3D


func _ready() -> void:
	if not _blanco:
		_tinta = _material(Color("1b1218"), 1)
		_blanco = _material(Color("fffaf0"), 2)
	_dibujo.top_level = true
	_dibujo.mesh = ImmediateMesh.new()
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dibujo.custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
	add_child(_dibujo)


## Si una telaraña tirada ahora hacia ese punto engancharía en algo (sin tirarla).
func llega(destino: Vector3) -> bool:
	var boca := _boca()
	var q := PhysicsRayQueryParameters3D.create(boca, boca + (destino - boca).normalized() * ALCANCE, 1 | 8)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Tira hacia un punto del mundo. Devuelve si salió.
func tirar(destino: Vector3) -> bool:
	if _espera > 0.0:
		return false
	var boca := _boca()
	var dir := (destino - boca).normalized()
	var q := PhysicsRayQueryParameters3D.create(boca, boca + dir * ALCANCE, 1 | 8)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r:
		return false
	var h := Hilo.new()
	h.fin = r.position
	h.normal = r.normal
	h.contra = r.collider
	h.origen = boca
	_hilos.append(h)
	_espera = ESPERA
	Sonidos.tocar(self, "tela_tira")
	return true


## Suelta el hilo: se afloja y desaparece. La tela se borra sola a su tiempo.
func soltar() -> void:
	_enganche = null


## Corta todos los hilos ya, incluso los que van volando.
func cortar() -> void:
	soltar()
	_hilos.clear()


func _boca() -> Vector3:
	return arana.global_transform * BOCA


func _physics_process(delta: float) -> void:
	_espera -= delta
	for h in _hilos:
		if not h.pegado:
			h.origen = _boca()
			h.avance += VELOCIDAD * delta
			if h.avance >= h.origen.distance_to(h.fin):
				h.pegado = true
				_enganche = h
				_dejar_tela(h)
		else:
			if h == _enganche:
				h.origen = _boca()
				continue
			h.suelto += delta / 0.55
	_hilos = _hilos.filter(func(h: Hilo) -> bool: return h.suelto < 1.0)


func _process(_delta: float) -> void:
	# también se van las que estaban en un enemigo que ya no existe
	telas.assign(telas.filter(func(t: Variant) -> bool: return is_instance_valid(t)))
	_dibujar_hilos()
	_despejar_vista()


## Las telas que quedan entre la cámara y la araña se ven casi transparentes.
func _despejar_vista() -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	for tela in telas:
		var hacia := cam.global_position - tela.global_position
		var tapa := hacia.dot(tela.global_basis.z) < 0.0 and hacia.length() < 15.0
		for m: MeshInstance3D in tela.get_children():
			m.transparency = 0.85 if tapa else 0.0


# ---- la tela que queda pegada

func _dejar_tela(h: Hilo) -> void:
	var punto := h.fin + h.normal * 0.03
	if h.contra is StaticBody3D and Terrario.es_vidrio(h.contra):
		punto = h.fin - h.normal * Terrario.HUECO_VIDRIO  # el vidrio está un poco detrás del choque
	var tela := Node3D.new()
	arana.get_parent().add_child(tela)
	var z := h.normal
	var x := (Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).cross(z).normalized()
	tela.global_transform = Transform3D(Basis(x, z.cross(x), z).rotated(z, randf() * TAU), punto)
	var trazos := _trama(randi())
	for c: Array in [[_tinta, 0.040], [_blanco, 0.018]]:
		var m := MeshInstance3D.new()
		m.mesh = _cintas(trazos, c[1])
		m.material_override = c[0]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tela.add_child(m)
	tela.scale = Vector3.ONE * 0.15
	var t := tela.create_tween()
	t.tween_property(tela, "scale", Vector3.ONE * 1.15, 0.08)
	t.tween_property(tela, "scale", Vector3.ONE, 0.10)
	t.tween_interval((DURA_ENEMIGO if _es_enemigo(h.contra) else DURA) - 0.18 - SE_BORRA)
	t.tween_property(tela, "scale", Vector3.ONE * 0.01, SE_BORRA)
	t.tween_callback(tela.queue_free)
	telas.append(tela)
	Sonidos.tocar(tela, "tela_pega")
	pegada.emit(punto, h.normal, h.contra)


## Un jefe o el muñeco: lo que se puede golpear.
func _es_enemigo(contra: Node3D) -> bool:
	return is_instance_valid(contra) and (contra is CharacterBody3D or contra.get("vida") is Vida)


## Los trazos de una telaraña despareja: rayos y vueltas hundidas hacia el centro.
func _trama(semilla: int) -> Array[PackedVector2Array]:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var n := azar.randi_range(9, 11)
	var rayos := PackedVector2Array()
	for i in n:
		rayos.append(Vector2.from_angle(TAU * (i + azar.randf_range(-0.22, 0.22)) / n) * azar.randf_range(0.62, 1.0))
	var trazos: Array[PackedVector2Array] = []
	for r in rayos:
		trazos.append(PackedVector2Array([Vector2.ZERO, r]))
	for vuelta: float in [0.2, 0.42, 0.64, 0.86]:
		for i in n:
			var a := rayos[i] * (vuelta + azar.randf_range(-0.03, 0.03))
			var b := rayos[(i + 1) % n] * (vuelta + azar.randf_range(-0.03, 0.03))
			trazos.append(PackedVector2Array([a, (a + b) * 0.43, b]))
	return trazos


func _cintas(trazos: Array[PackedVector2Array], ancho: float) -> ArrayMesh:
	var v := PackedVector3Array()
	for t in trazos:
		for i in t.size() - 1:
			var d := (t[i + 1] - t[i]).normalized()
			var l := d.orthogonal() * ancho
			var a := t[i] - d * ancho * 0.6
			var b := t[i + 1] + d * ancho * 0.6
			for p: Vector2 in [a - l, a + l, b + l, a - l, b + l, b - l]:
				v.append(Vector3(p.x, p.y, 0))
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return m


# ---- el hilo mientras vuela

func _dibujar_hilos() -> void:
	var im := _dibujo.mesh as ImmediateMesh
	im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	for h in _hilos:
		var largo := h.origen.distance_to(h.fin)
		var punta := h.origen.lerp(h.fin, clampf(h.avance / maxf(largo, 0.01), 0.0, 1.0))
		var puntos := PackedVector3Array()
		var s := h.suelto
		for i in 17:
			var u := i / 16.0
			var p := h.origen.lerp(punta, u)
			var onda := sin(u * 22.0 - h.avance * 1.5) * 0.10 * sin(u * PI) * float(not h.pegado)
			puntos.append(p + Vector3.UP * (onda - sin(u * PI) * s * largo * 0.22))
		for c: Array in [[_tinta, 1.9], [_blanco, 1.0]]:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, c[0])
			for i in puntos.size():
				var d := puntos[mini(i + 1, 16)] - puntos[maxi(i - 1, 0)]
				var l: Vector3 = d.cross(cam.global_position - puntos[i]).normalized() * ANCHO * c[1] * (1.0 - s)
				im.surface_add_vertex(puntos[i] - l)
				im.surface_add_vertex(puntos[i] + l)
			im.surface_end()


static func _material(color: Color, orden: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = orden
	return m
