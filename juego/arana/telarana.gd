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
## Los colores de la seda: hueso, su lado en sombra y la tinta del contorno.
const SEDA := Color("e6dac8")
const SEDA_SOMBRA := Color("9a8794")
const TINTA := Color("1b1218")
const CONTORNO := 0.017
## En un enemigo la mancha es más chica.
const TAMANO_ENEMIGO := 0.75
## De dónde sale, en ejes de la araña.
const BOCA := Vector3(0, 0.95, 0.95)
const ALCANCE := 45.0
## A qué se puede pegar: a todo, o solo al escenario (los enemigos del medio no la frenan).
const A_TODO := 1 | 8
const AL_ESCENARIO := 1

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
var por_la_cola := false   # el hilo le sale de la cola: está bajando del techo
var _enganche: Hilo        # el hilo del que está tirando la araña
var _dibujo := MeshInstance3D.new()

@onready var arana: Node3D = get_parent()

static var _blanco: StandardMaterial3D
static var _tinta: StandardMaterial3D
static var _seda: ShaderMaterial


func _ready() -> void:
	if not _blanco:
		_tinta = _material(TINTA, 1)
		_blanco = _material(SEDA, 2)
		_seda = ShaderMaterial.new()
		_seda.shader = preload("res://arana/tela.gdshader")
		_seda.render_priority = 1
	_dibujo.top_level = true
	_dibujo.mesh = ImmediateMesh.new()
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dibujo.custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
	add_child(_dibujo)


## Si una telaraña tirada ahora hacia ese punto engancharía en algo (sin tirarla).
func llega(destino: Vector3, capas := A_TODO) -> bool:
	return not _hasta(destino, capas).is_empty()


## Contra qué da, saliendo de la boca hacia ese punto.
func _hasta(destino: Vector3, capas: int) -> Dictionary:
	var boca := _boca()
	var dir := (destino - boca).normalized()
	var espacio := get_world_3d().direct_space_state
	if capas & 8:  # muy pegada a un jefe grande, la boca puede quedar adentro de él: se le pega ahí mismo
		var q := PhysicsRayQueryParameters3D.create(boca, destino, 8)
		q.hit_from_inside = true
		var adentro := espacio.intersect_ray(q)
		if adentro and adentro.normal == Vector3.ZERO and Terrario.es_enemigo(adentro.collider):
			adentro.normal = -dir
			return adentro
	return espacio.intersect_ray(PhysicsRayQueryParameters3D.create(boca, boca + dir * ALCANCE, capas))


## Tira hacia un punto del mundo. Devuelve si salió.
func tirar(destino: Vector3, capas := A_TODO) -> bool:
	if _espera > 0.0:
		return false
	var r := _hasta(destino, capas)
	if not r:
		return false
	var h := Hilo.new()
	h.fin = r.position
	h.normal = r.normal
	h.contra = r.collider
	h.origen = _boca()
	_hilos.append(h)
	_espera = ESPERA
	Sonidos.tocar(self, "tela_tira")
	return true


## Hay un hilo volando que todavía no llegó.
func tirando() -> bool:
	return _hilos.any(func(h: Hilo) -> bool: return not h.pegado)


## Baja colgando de un hilo que ya está pegado ahí arriba (arana/bajada.gd). Le sale de la cola, no de la boca. No la engancha.
func colgar(punto: Vector3, normal: Vector3, contra: Node3D, dura: float) -> void:
	por_la_cola = true
	var h := Hilo.new()
	h.fin = punto
	h.normal = normal
	h.contra = contra
	h.origen = _boca()
	h.avance = INF
	h.pegado = true
	_hilos.append(h)
	_enganche = h
	_dejar_tela(h, dura)


## Suelta el hilo: se afloja y desaparece. La tela se borra sola a su tiempo.
func soltar() -> void:
	_enganche = null
	por_la_cola = false


## Corta todos los hilos ya, incluso los que van volando.
func cortar() -> void:
	soltar()
	_hilos.clear()


func _boca() -> Vector3:
	return arana.patas.punta_cola() if por_la_cola else arana.global_transform * BOCA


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

## "dura": cuánto queda; 0, lo de siempre. Con otro tiempo es la del techo, y no avisa que se pegó.
func _dejar_tela(h: Hilo, dura := 0.0) -> void:
	var punto := h.fin + h.normal * 0.03
	if h.contra is StaticBody3D and Terrario.es_vidrio(h.contra):
		punto = h.fin - h.normal * Terrario.HUECO_VIDRIO  # el vidrio está un poco detrás del choque
	var tela := Node3D.new()
	arana.get_parent().add_child(tela)
	var enemigo := _es_enemigo(h.contra)
	var z := h.normal
	# "y" es para donde venía el tiro: la seda se estira más para ese lado
	var y := (h.fin - h.origen).slide(z)
	if y.length() < 0.1 * h.origen.distance_to(h.fin):
		y = z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT)
	y = y.normalized()
	tela.global_transform = Transform3D(Basis(y.cross(z), y, z), punto)
	var m := MeshInstance3D.new()
	m.mesh = _mancha(tela.global_transform, not enemigo, TAMANO_ENEMIGO if enemigo else 1.0)
	m.material_override = _seda
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tela.add_child(m)
	tela.scale = Vector3.ONE * 0.15
	var t := tela.create_tween()
	t.tween_property(tela, "scale", Vector3.ONE * 1.15, 0.08)
	t.tween_property(tela, "scale", Vector3.ONE, 0.10)
	t.tween_interval((dura if dura > 0.0 else DURA_ENEMIGO if enemigo else DURA) - 0.18 - SE_BORRA)
	t.tween_property(tela, "scale", Vector3.ONE * 0.01, SE_BORRA)
	t.tween_callback(tela.queue_free)
	telas.append(tela)
	Sonidos.tocar(tela, "tela_pega")
	if dura <= 0.0:
		pegada.emit(punto, h.normal, h.contra)


## Un jefe o el muñeco: lo que se puede golpear.
func _es_enemigo(contra: Node3D) -> bool:
	return is_instance_valid(contra) and (contra is CharacterBody3D or contra.get("vida") is Vida)


## La mancha de seda: un nudo aplastado en el medio, hebras que se afinan, cada una de su largo, y unas pocas
## comidas entre hebras vecinas. Todo en una malla, de abajo para arriba: primero la tinta, después la seda.
## "apoya": las hebras siguen la superficie y se cortan en el borde, para no quedar flotando.
func _mancha(lugar: Transform3D, apoya: bool, tamano: float) -> ArrayMesh:
	var hebras: Array[PackedVector3Array] = []
	var n := randi_range(9, 12)
	for i in n:
		var a := TAU * (i + randf_range(-0.36, 0.36)) / n
		var largo := (randf_range(0.42, 0.72) if i % 2 else randf_range(0.75, 1.12)) * (1.0 + 0.35 * maxf(sin(a), 0.0))
		hebras.append(_hebra(a, largo * tamano, lugar, apoya))

	var trazos := []   # [puntos, ancho al empezar, ancho al terminar]
	for h in hebras:
		trazos.append([h, randf_range(0.045, 0.075) * tamano, 0.0])
	for i in n:
		var una := hebras[i]
		var otra := hebras[(i + 1) % n]
		for parte: float in [0.42, 0.72]:
			if randf() < (0.75 if parte < 0.5 else 0.4):
				trazos.append([_puente(_en(una, parte + randf_range(-0.08, 0.08)), _en(otra, parte + randf_range(-0.08, 0.08))), 0.017, 0.017])

	var v := PackedVector3Array()
	var c := PackedColorArray()
	var nudo := _contorno_nudo(hebras, tamano)
	for t: Array in trazos:
		_cinta(v, c, t[0], t[1] + CONTORNO, t[2] + CONTORNO * 0.8, TINTA)
	for h in hebras:  # la tinta se cierra en punta, como un pincelazo
		_cinta(v, c, [h[-1], h[-1] + (h[-1] - h[-2]).normalized() * 0.07], CONTORNO * 0.8, 0.0, TINTA)
	_relleno(v, c, nudo, 1.0, Vector2.ZERO, CONTORNO * 1.3, TINTA)
	var gotas := PackedVector3Array()  # gotitas de seda, solo en algunas hebras y a distinta altura
	for i in range(0, n, 3):
		gotas.append(_en(hebras[i], randf_range(0.62, 0.9)))
	for g in gotas:
		_gota(v, c, g, 0.026 + CONTORNO, TINTA)
	for t: Array in trazos:
		_cinta(v, c, t[0], t[1], t[2], SEDA)
	for g in gotas:
		_gota(v, c, g, 0.026, SEDA)
	_relleno(v, c, nudo, 1.0, Vector2.ZERO, 0.0, SEDA)
	var bulto := PackedVector2Array()
	var vuelta := randf() * TAU
	for k in 24:
		var a := TAU * k / 24.0
		bulto.append(Vector2.from_angle(a) * 0.128 * tamano * (1.0 + 0.10 * sin(3.0 * a + vuelta) + 0.06 * sin(5.0 * a)))
	_relleno(v, c, bulto, 1.0, Vector2(0.010, -0.014) * tamano, 0.0, SEDA_SOMBRA)
	_relleno(v, c, bulto, 0.86, Vector2(-0.010, 0.016) * tamano, 0.0, SEDA)
	for i in 3:  # las vueltas del hilo en el nudo, a pincel
		var desde := randf() * TAU
		var arco := PackedVector3Array()
		for k in 6:
			var p := Vector2.from_angle(desde + k * 0.24) * (0.045 + 0.026 * i) * tamano
			arco.append(Vector3(p.x, p.y, 0.0))
		_cinta(v, c, arco, 0.010, 0.002, TINTA)

	var normales := PackedVector3Array()
	normales.resize(v.size())
	normales.fill(Vector3.BACK)
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = v
	datos[Mesh.ARRAY_NORMAL] = normales
	datos[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return m


## Una hebra desde el centro, apenas torcida. Si la superficie se termina, llega hasta el borde.
func _hebra(angulo: float, largo: float, lugar: Transform3D, apoya: bool) -> PackedVector3Array:
	var tuerce := randf_range(-0.16, 0.16)
	var puntos := PackedVector3Array([Vector3.ZERO])
	var espacio := get_world_3d().direct_space_state
	for k in range(1, 7):
		var u := k / 6.0
		var p := Vector2.from_angle(angulo + tuerce * u * u) * largo * u
		var alto := 0.0
		if apoya:
			var arriba := lugar * Vector3(p.x, p.y, 0.4)
			var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(arriba, lugar * Vector3(p.x, p.y, -0.5), 1))
			if r:
				alto = (lugar.affine_inverse() * (r.position as Vector3)).z + 0.03
			if r.is_empty() or absf(alto - puntos[-1].z) > 0.22:
				break
		puntos.append(Vector3(p.x, p.y, alto))
	if puntos.size() == 1:  # pegó justo en el filo
		var corta := Vector2.from_angle(angulo) * 0.16
		puntos.append(Vector3(corta.x, corta.y, 0.0))
	return puntos


## El punto de una hebra a esa parte de su largo.
func _en(hebra: PackedVector3Array, parte: float) -> Vector3:
	var lugar := clampf(parte, 0.0, 1.0) * (hebra.size() - 1)
	var i := mini(int(lugar), hebra.size() - 2)
	return hebra[i].lerp(hebra[i + 1], lugar - i)


## El hilo entre dos hebras, comido hacia el centro.
func _puente(a: Vector3, b: Vector3) -> PackedVector3Array:
	var medio := (a + b) * 0.5
	var hundido := Vector3(medio.x * 0.72, medio.y * 0.72, medio.z)
	var puntos := PackedVector3Array()
	for k in 7:
		puntos.append(a.bezier_interpolate(a.lerp(hundido, 0.8), b.lerp(hundido, 0.8), b, k / 6.0))
	return puntos


## El borde del nudo: sale un poco hacia cada hebra, como seda estirada.
func _contorno_nudo(hebras: Array[PackedVector3Array], tamano: float) -> PackedVector2Array:
	var borde := PackedVector2Array()
	for k in 48:
		var d := Vector2.from_angle(TAU * k / 48.0)
		var radio := 0.135
		for h in hebras:
			var cerca := maxf(d.dot(Vector2(h[1].x, h[1].y).normalized()), 0.0)
			radio += 0.105 * pow(cerca, 70.0)
		borde.append(d * radio * tamano)
	return borde


func _relleno(v: PackedVector3Array, c: PackedColorArray, borde: PackedVector2Array, escala: float, corre: Vector2, mas: float, color: Color) -> void:
	for i in borde.size():
		var a := borde[i]
		var b := borde[(i + 1) % borde.size()]
		a = a * escala + a.normalized() * mas + corre
		b = b * escala + b.normalized() * mas + corre
		_triangulo(v, c, Vector3(corre.x, corre.y, 0), Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), color)


func _gota(v: PackedVector3Array, c: PackedColorArray, centro: Vector3, radio: float, color: Color) -> void:
	for i in 16:
		var a := Vector2.from_angle(TAU * i / 16.0) * radio
		var b := Vector2.from_angle(TAU * (i + 1) / 16.0) * radio
		_triangulo(v, c, centro, centro + Vector3(a.x, a.y, 0), centro + Vector3(b.x, b.y, 0), color)


## Una línea que cambia de ancho, sin cortes en las vueltas.
func _cinta(v: PackedVector3Array, c: PackedColorArray, puntos: PackedVector3Array, ancho_a: float, ancho_b: float, color: Color) -> void:
	var ultimo := puntos.size() - 1
	var izq := Vector3.ZERO
	var der := Vector3.ZERO
	for i in puntos.size():
		var d := puntos[mini(i + 1, ultimo)] - puntos[maxi(i - 1, 0)]
		var costado := Vector2(d.x, d.y).normalized().orthogonal() * lerpf(ancho_a, ancho_b, sqrt(float(i) / ultimo))
		var a := puntos[i] - Vector3(costado.x, costado.y, 0)
		var b := puntos[i] + Vector3(costado.x, costado.y, 0)
		if i > 0:
			_triangulo(v, c, izq, der, b, color)
			_triangulo(v, c, izq, b, a, color)
		izq = a
		der = b


func _triangulo(v: PackedVector3Array, c: PackedColorArray, x: Vector3, y: Vector3, z: Vector3, color: Color) -> void:
	var lineal := color.srgb_to_linear()
	for p: Vector3 in [x, z, y]:  # Godot mira el frente en el sentido del reloj
		v.append(p)
		c.append(lineal)


# ---- el hilo mientras vuela

func _dibujar_hilos() -> void:
	var im := _dibujo.mesh as ImmediateMesh
	im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	for h in _hilos:
		if h == _enganche and por_la_cola:  # la mueve la escena, después que a este nodo
			h.origen = _boca()
		var largo := h.origen.distance_to(h.fin)
		var punta := h.origen.lerp(h.fin, 1.0 if h.pegado else clampf(h.avance / maxf(largo, 0.01), 0.0, 1.0))
		var puntos := PackedVector3Array()
		var s := h.suelto
		for i in 17:
			var u := i / 16.0
			var p := h.origen.lerp(punta, u)
			var onda := 0.0 if h.pegado else sin(u * 22.0 - h.avance * 1.5) * 0.10 * sin(u * PI)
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
