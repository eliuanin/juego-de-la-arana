class_name AuraCarga
extends MeshInstance3D
## Lo que se ve del ataque cargado: el fuego de la hoja, la fuerza que se junta, el estallido al llenarse
## y la medialuna del corte. Es solo dibujo: no cambia daños ni tiempos, y mira a katana.gd para saber
## qué pasa. Todo va en tres capas, como los estallidos de cómic: tinta, dorado y blanco.

const TINTA := Color(0.106, 0.071, 0.094)
const DORADO := Color(1.0, 0.74, 0.16)
const BLANCO := Color(1.0, 0.98, 0.88)
const TIERRA := Color(0.80, 0.42, 0.24)

## Cuánto duran el estallido de la carga llena, la medialuna, la marca que deja en el piso y las líneas
## de velocidad en los bordes de la pantalla.
const ESTALLIDO := 0.42
const MEDIALUNA := 0.42
const MARCA := 0.9
const LINEAS := 0.24
## Hasta dónde llega la medialuna. Apenas más que la hoja, para que no parezca que pega más lejos.
const RADIO := 3.2
## Qué ángulo abarca hacia cada lado del frente.
const ABERTURA := 1.75
const HILOS := 44
const PIEDRAS := 18
const LADOS := 32

var katana: KatanaArana
var _t := 0.0
var _fuego := 0.0          # sigue a la carga; se apaga de a poco
var _desde_llena := INF
var _desde_corte := INF
var _fuerza := 0.0         # con cuánta carga salió el corte
var _lugar := Transform3D.IDENTITY   # dónde estaba la araña al cortar
var _alturas := PackedFloat32Array() # el piso debajo de la marca
var _azar := PackedFloat32Array()
var _im := ImmediateMesh.new()
var _borde := Control.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _im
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
	azar.seed = 11
	for i in 160:
		_azar.append(azar.randf())
	katana.carga_llena.connect(_al_llenar)
	katana.carga_soltada.connect(_al_soltar)
	var capa := CanvasLayer.new()
	_borde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_borde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_borde.draw.connect(_dibujar_lineas)
	capa.add_child(_borde)
	add_child(capa)


func encendida() -> bool:
	return katana.cargando and katana.filo.carga > 0.0


func _al_llenar() -> void:
	_desde_llena = 0.0
	get_tree().call_group("camara_accion", "sacudir", 0.10)


func _al_soltar(fuerza: float) -> void:
	_desde_corte = 0.0
	_fuego = 0.0
	_fuerza = fuerza
	_lugar = Transform3D(katana.arana.global_basis.orthonormalized(), katana.arana.global_position)
	_alturas.clear()
	for i in LADOS + 1:
		_alturas.append(_piso(_lugar * (_en_arco(i / float(LADOS)) * RADIO * 0.9)))


func _process(delta: float) -> void:
	_t += delta
	_desde_llena += delta
	_desde_corte += delta
	var carga := katana.filo.carga if encendida() else 0.0
	_fuego = carga if carga > _fuego else move_toward(_fuego, carga, 6.0 * delta)
	var tension := carga
	if _desde_corte < LINEAS:
		tension = -_fuerza
	get_tree().set_group("camara_accion", "tension", tension)
	_borde.visible = _desde_corte < LINEAS and _fuerza > 0.3
	if _borde.visible:
		_borde.queue_redraw()
	_im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if not cam or not (_fuego > 0.0 or _desde_llena < ESTALLIDO or _desde_corte < MARCA):
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var ojo := cam.global_position
	if _desde_corte < MARCA:
		_dibujar_marca()
	if _fuego > 0.0:
		if encendida():
			_dibujar_piedras(ojo)
			_dibujar_hilos(ojo)
		_dibujar_fuego(ojo)
		if encendida() and carga >= 1.0:
			_dibujar_rayos(ojo)
	if _desde_llena < ESTALLIDO:
		_dibujar_estallido(cam)
	if _desde_corte < MEDIALUNA:
		_dibujar_medialuna()
	# siempre hay algo: una superficie vacía da error
	_triangulo(ojo, ojo, ojo, Color(0, 0, 0, 0))
	_im.surface_end()


# ---- mientras carga

## Una llama de tinta y oro que envuelve la hoja y tira para arriba. Llena, crece y se pone casi blanca.
func _dibujar_fuego(ojo: Vector3) -> void:
	var base := katana.filo.base()
	var punta := katana.filo.punta()
	var llena := 1.0 if _fuego >= 1.0 else 0.0
	var grande := (0.35 + 0.65 * _fuego) * (1.0 + 0.25 * llena * (1.0 + sin(_t * 16.0)))
	var eje := (punta - base).normalized()
	var costado := eje.cross(ojo - base).normalized()
	var tira := (Vector3.UP - eje * eje.y) * 0.35
	const PASOS := 14
	for capa: Array in [[1.0, 0.05, TINTA], [1.0, 0.0, DORADO], [0.35 + 0.25 * llena, 0.0, BLANCO]]:
		var previo_a := base
		var previo_b := base
		for i in PASOS + 1:
			var s := i / float(PASOS)
			var forma := sin(pow(s, 0.8) * PI) * 0.8 + 0.2 * (1.0 - s)
			var pie := base.lerp(punta + eje * 0.55 * grande, s) + tira * s * s * grande
			var pico := 1.0 if i % 2 == 0 else 0.45
			var a: float = (0.30 * forma * grande * capa[0]) * (pico + 0.35 * sin(_t * 23.0 + i * 1.9)) + capa[1] * sin(s * PI)
			var b: float = (0.30 * forma * grande * capa[0]) * (1.45 - pico + 0.35 * sin(_t * 27.0 + i * 2.3)) + capa[1] * sin(s * PI)
			if i == PASOS:
				a = 0.0
				b = 0.0
				pie += eje * float(capa[1])
			var este_a := pie + costado * maxf(a, 0.0)
			var este_b := pie - costado * maxf(b, 0.0)
			_cuadro(previo_a, previo_b, este_a, este_b, Color(capa[2], 0.92))
			previo_a = este_a
			previo_b = este_b


## Hilos de fuerza que vienen de todos lados y se meten en la hoja.
func _dibujar_hilos(ojo: Vector3) -> void:
	var medio := katana.filo.base().lerp(katana.filo.punta(), 0.6)
	for i in HILOS:
		var fase := fposmod(_t * (1.3 + 0.9 * _fuego) + _azar[i], 1.0)
		var giro := _azar[i + 30] * TAU + floorf(_t * 1.3 + _azar[i]) * 2.4
		var sube := lerpf(-0.25, 0.9, _azar[i + 60])
		var dir := Vector3(cos(giro) * cos(sube), sin(sube), sin(giro) * cos(sube))
		var lejos := lerpf(2.3, 0.12, fase)
		var largo := (0.30 + 0.45 * _azar[i + 90]) * minf(lejos, 1.0)
		var a := sqrt(sin(fase * PI)) * (0.4 + 0.6 * _fuego)
		var color := TINTA if i % 4 == 0 else DORADO.lerp(BLANCO, _azar[i + 50])
		_linea(medio + dir * lejos, medio + dir * (lejos + largo), ojo, 0.034, Color(color, a), 0.0)


## Piedritas que se despegan del piso alrededor de la araña.
func _dibujar_piedras(ojo: Vector3) -> void:
	var centro := katana.arana.global_position
	for i in PIEDRAS:
		var fase := fposmod(_t * 0.7 + _azar[i + 70], 1.0)
		var giro := TAU * i / PIEDRAS + _azar[i + 100]
		var lejos := 1.5 + 0.9 * _azar[i + 120]
		var donde := centro + Vector3(cos(giro) * lejos, 0.05 + fase * (0.4 + 0.9 * _fuego), sin(giro) * lejos)
		var tamano := (0.06 + 0.07 * _azar[i + 40]) * sin(fase * PI) * _fuego
		var x := Vector3.UP.cross(ojo - donde).normalized().rotated((ojo - donde).normalized(), _t * 3.0 + i)
		var y := (ojo - donde).normalized().cross(x)
		for capa: Array in [[1.6, TINTA], [1.0, TIERRA]]:
			var r: float = tamano * capa[0]
			_triangulo(donde - x * r, donde + y * r, donde + x * r, capa[1])
			_triangulo(donde - x * r, donde - y * r * 0.8, donde + x * r, capa[1])


## Llena: chispazos quebrados de la hoja al piso, que cambian de lugar todo el tiempo.
func _dibujar_rayos(ojo: Vector3) -> void:
	var cuadro := int(_t * 18.0)
	for i in 2:
		var n := (cuadro * 7 + i * 31) % 100
		if _azar[n] < 0.35:
			continue
		var desde := katana.filo.base().lerp(katana.filo.punta(), _azar[n + 1])
		var giro := _azar[n + 2] * TAU
		var hasta := katana.arana.global_position + Vector3(cos(giro), 0.03, sin(giro)) * 1.9
		var puntos: Array[Vector3] = [desde]
		for k in range(1, 6):
			var j := Vector3(_azar[n + 3 + k], _azar[n + 9 + k], _azar[n + 15 + k]) - Vector3.ONE * 0.5
			puntos.append(desde.lerp(hasta, k / 6.0) + j * 0.55)
		puntos.append(hasta)
		for capa: Array in [[0.040, TINTA], [0.020, BLANCO]]:
			for k in puntos.size() - 1:
				_linea(puntos[k], puntos[k + 1], ojo, capa[0], capa[1], 1.0)


# ---- se llenó

## Un aro que corre por el piso y un brillo de cuatro puntas en la hoja.
func _dibujar_estallido(cam: Camera3D) -> void:
	var s := _desde_llena / ESTALLIDO
	var sale := 1.0 - pow(1.0 - s, 3.0)
	var centro := katana.arana.global_position
	for capa: Array in [[0.10, TINTA], [0.05, DORADO]]:
		var medio := lerpf(0.8, 3.4, sale)
		var ancho: float = (capa[0] + 0.10) * (1.0 - s)
		_aro(centro, medio - ancho, medio + ancho, Color(capa[1], 1.0 - s * s))
	var donde := katana.filo.base().lerp(katana.filo.punta(), 0.75)
	donde += (cam.global_position - donde).normalized() * 0.25
	var tamano := 1.25 * sin(minf(s * 1.6, 1.0) * PI)
	var x := cam.global_basis.x.rotated(cam.global_basis.z, 0.5 + s * 0.9)
	var y := cam.global_basis.z.cross(x)
	for capa: Array in [[1.18, 0.15, TINTA], [1.0, 0.10, DORADO], [0.72, 0.065, BLANCO]]:
		for eje: Array in [[x, y, 1.0], [y, x, 0.62]]:
			var largo: Vector3 = eje[0] * tamano * capa[0] * eje[2]
			var fino: Vector3 = eje[1] * tamano * capa[1]
			_triangulo(donde - fino, donde + fino, donde + largo, capa[2])
			_triangulo(donde - fino, donde + fino, donde - largo, capa[2])


# ---- el corte

## De la derecha (0) a la izquierda (1) de la araña, pasando por el frente.
func _en_arco(s: float) -> Vector3:
	var a := lerpf(-ABERTURA, ABERTURA, s)
	return Vector3(sin(a), 0.0, cos(a))


## Se abre siguiendo a la hoja, crece un poco y se afina hasta desaparecer.
func _dibujar_medialuna() -> void:
	var s := _desde_corte / MEDIALUNA
	var abierta := clampf(_desde_corte / 0.12, 0.0, 1.0)
	var radio := RADIO * lerpf(0.86, 1.10, 1.0 - pow(1.0 - s, 2.0))
	var grosor := (0.50 + 1.05 * _fuerza) * (1.0 - s * s)
	for capa: Array in [[1.0, 0.07, TINTA], [1.0, 0.0, DORADO], [0.55, 0.0, BLANCO]]:
		var previo_a := Vector3.ZERO
		var previo_b := Vector3.ZERO
		for i in LADOS + 1:
			var u := i / float(LADOS) * abierta
			var dir := _en_arco(u)
			var panza := pow(sin(u / maxf(abierta, 0.01) * PI), 0.8)
			var afuera: float = radio + capa[1] * (1.0 - s)
			var adentro: float = radio - (grosor * capa[0] + capa[1] * (1.0 - s)) * panza
			var alto := Vector3.UP * (1.25 - 0.45 * dir.x)
			var a := _lugar * (dir * afuera + alto)
			# el borde de adentro va más bajo: mira hacia la cámara, que está atrás y arriba
			var b := _lugar * (dir * adentro + alto - Vector3.UP * (radio - adentro) * 0.55)
			if i > 0:
				_cuadro(previo_a, previo_b, a, b, Color(capa[2], 1.0 - pow(s, 3.0)))
			previo_a = a
			previo_b = b


## El tajo que queda en el piso, y tierra que salta para afuera.
func _dibujar_marca() -> void:
	var s := _desde_corte / MARCA
	var abierta := clampf(_desde_corte / 0.12, 0.0, 1.0)
	var previo_a := Vector3.ZERO
	var previo_b := Vector3.ZERO
	for i in LADOS + 1:
		var u := i / float(LADOS)
		if u > abierta:
			break
		var dir := _en_arco(u)
		var ancho := (0.04 + 0.09 * _fuerza) * sin(u * PI) * (0.7 + 0.5 * _azar[i])
		var a := _lugar * (dir * (RADIO * 0.9 + ancho))
		var b := _lugar * (dir * (RADIO * 0.9 - ancho))
		a.y = _alturas[i] + 0.05
		b.y = _alturas[i] + 0.05
		if i > 0:
			_cuadro(previo_a, previo_b, a, b, Color(TINTA, 0.85 * (1.0 - s * s)))
		previo_a = a
		previo_b = b
		var vuelo := _desde_corte - u * 0.12
		if i % 2 == 0 and vuelo > 0.0 and vuelo < 0.5:
			var sube := (2.4 + 2.2 * _azar[i + 30]) * _fuerza
			var tierra := _lugar * (dir * (RADIO * 0.9 + vuelo * 3.0 * _fuerza))
			tierra.y = _alturas[i] + maxf(vuelo * sube - 6.0 * vuelo * vuelo, 0.0)
			var r := (0.05 + 0.06 * _azar[i + 60]) * (1.0 - vuelo * 2.0)
			var x := _lugar.basis.x.rotated(Vector3.UP, i + vuelo * 9.0) * r
			for capa: Array in [[1.5, TINTA], [1.0, TIERRA]]:
				_triangulo(tierra - x * capa[0], tierra + x * capa[0], tierra + Vector3.UP * r * 1.7 * capa[0], capa[1])


## Líneas de velocidad de historieta en los bordes de la pantalla.
func _dibujar_lineas() -> void:
	var pantalla := _borde.size
	var centro := pantalla * 0.5
	var s := _desde_corte / LINEAS
	var lejos := pantalla.length() * 0.55
	for i in 40:
		var a := TAU * (i + _azar[i]) / 40.0
		var dir := Vector2(cos(a), sin(a))
		var adentro := lejos * lerpf(0.50, 0.80, _azar[i + 40]) * (1.0 + 0.25 * s)
		var fino := dir.orthogonal() * lejos * (0.012 + 0.022 * _azar[i + 80])
		var puntos := PackedVector2Array([centro + dir * adentro, centro + dir * lejos * 1.3 + fino, centro + dir * lejos * 1.3 - fino])
		_borde.draw_colored_polygon(puntos, Color(TINTA if i % 2 == 0 else BLANCO, 0.8 * _fuerza * (1.0 - s)))


# ---- dibujar

func _piso(punto: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(punto + Vector3.UP * 1.5, punto + Vector3.DOWN * 3.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else punto.y


func _aro(centro: Vector3, adentro: float, afuera: float, color: Color) -> void:
	for i in LADOS:
		var a := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / LADOS)
		var b := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 1) / LADOS)
		var c := centro + Vector3.UP * 0.14
		_cuadro(c + a * adentro, c + a * afuera, c + b * adentro, c + b * afuera, color)


## Una línea de cara a la cámara. "cola" es qué parte del ancho conserva al final.
func _linea(desde: Vector3, hasta: Vector3, ojo: Vector3, ancho: float, color: Color, cola: float) -> void:
	var costado := (hasta - desde).cross(ojo - desde).normalized() * maxf(ancho, 0.004)
	_cuadro(desde - costado, desde + costado, hasta - costado * cola, hasta + costado * cola, color)


func _cuadro(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_triangulo(a, b, c, color)
	_triangulo(b, d, c, color)


func _triangulo(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for v: Vector3 in [a, b, c]:
		_im.surface_set_color(color)
		_im.surface_add_vertex(v)
