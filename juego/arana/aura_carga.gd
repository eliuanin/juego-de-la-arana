class_name AuraCarga
extends MeshInstance3D
## Lo que se ve del ataque cargado: el fuego de la hoja, la fuerza que se junta, el estallido al llenarse
## y la medialuna del corte. Es solo dibujo: no cambia daños ni tiempos, y mira a katana.gd para saber
## qué pasa. Todo va en tres capas, como los estallidos de cómic: tinta, dorado y blanco.

const TINTA := Color(0.106, 0.071, 0.094)
const DORADO := Color(1.0, 0.74, 0.16)
const BLANCO := Color(1.0, 0.98, 0.88)
const VERDE := Color(0.46, 0.86, 0.12)
const VERDE_CLARO := Color(0.90, 1.0, 0.62)
## Con el tambor del sapo: el color de las ondas de su tambor.
const AGUA := Color(0.16, 0.72, 0.76)
const AGUA_CLARA := Color(0.80, 1.0, 0.96)
## Con las garras fantasma de la mantis: el violeta de sus hoces.
const VIOLETA := Color("8a3ffc")
const VIOLETA_CLARO := Color("e2c8ff")
const VIOLETA_HONDO := Color(0.20, 0.05, 0.42)
## Con el farol del gekko: el fuego de su llama.
const FUEGO := Color(1.0, 0.42, 0.10)
const FUEGO_CLARO := Color(1.0, 0.86, 0.50)
## Con el obi de Kiyohime: el jade de su tela.
const JADE := Color(0.12, 0.70, 0.60)
const JADE_CLARO := Color(0.80, 1.0, 0.92)
## Con el abanico de Kuroyama: el celeste de su viento.
const AIRE := Color(0.36, 0.68, 0.96)
const AIRE_CLARO := Color(0.90, 0.98, 1.0)
## Cuánto se ve a través de las medialunas de las hoces: son de fantasma.
const TRANSLUCIDA := 0.62
const TIERRA := Color(0.80, 0.42, 0.24)

## Cuánto duran el estallido de la carga llena, la medialuna, la marca que deja en el piso y las líneas
## de velocidad en los bordes de la pantalla.
const ESTALLIDO := 0.42
const MEDIALUNA := 0.42
const MARCA := 0.9
const LINEAS := 0.24
## Los cortes de la ráfaga de la mantis, uno por golpe: [hacia dónde barre (1 = de derecha a izquierda), cuánto se
## inclina]. El último cruza dos en X.
const CORTES := [[[-1.0, -0.75]], [[1.0, 0.10]], [[-1.0, 0.85]], [[1.0, 1.25], [-1.0, -1.25]]]
const DEL_CARGADO := [[1.0, -0.45]]
## Hasta dónde llega la medialuna. Apenas más que la hoja, para que no parezca que pega más lejos.
const RADIO := 3.2
## Qué ángulo abarca hacia cada lado del frente.
const ABERTURA := 1.75
const HILOS := 44
const PIEDRAS := 18
const LADOS := 32
## La cola del aguijón: por dónde pasa (ejes de la araña), en guardia y al clavar. Son los puntos de una curva.
const COLA := [Vector3(0, 0.9, -0.9), Vector3(0, 2.3, -2.5), Vector3(0, 4.3, -1.0), Vector3(0, 2.75, 0.75)]
const COLA_CLAVA := [Vector3(0, 0.9, -0.9), Vector3(0, 3.4, -0.6), Vector3(0, 1.25, 0.6), Vector3(0, 0.95, 3.3)]
const TRAMOS := 6
## Cuánto tarda en clavar y cuánto en deshacerse.
const CLAVA := 0.10
const COLA_DURA := 0.55

var katana: KatanaArana
var _t := 0.0
var _fuego := 0.0          # sigue a la carga; se apaga de a poco
var _desde_llena := INF
var _desde_corte := INF
var _verde := 0.0          # 0 dorado, 1 aguijón: tiñe todo
var _cola := 0.0           # cuánto creció la cola
var _clavo := false        # el último corte fue el del aguijón
var _barrio := true        # el último corte fue el cargado común o uno de la ráfaga: deja marca
var _lunas: Array[Dictionary] = []   # las medialunas que se ven: desde cuándo, dónde, para qué lado y con qué color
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
	katana.carga_envenenada.connect(_al_envenenar)
	katana.carga_retumba.connect(_al_envenenar)
	katana.carga_fantasma.connect(_al_envenenar)
	katana.carga_farol.connect(_al_envenenar)
	katana.carga_obi.connect(_al_envenenar)
	katana.obi_atado.connect(_al_envenenar)
	katana.carga_viento.connect(_al_envenenar)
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


func _al_envenenar() -> void:
	_al_llenar()  # el mismo estallido, ya verde (color agua con el tambor, violeta con las garras, fuego con el farol, jade con el obi, celeste con el abanico)
	_verde = 1.0


func _al_soltar(fuerza: float) -> void:
	_clavo = katana.golpe == KatanaArana.AGUIJON
	var cual := KatanaArana.RAFAGA.find(katana.golpe)
	_barrio = katana.golpe == KatanaArana.CARGADO or cual >= 0
	_verde = 0.0 if katana.golpe == KatanaArana.CARGADO else 1.0
	_desde_corte = 0.0
	_fuego = 0.0
	_fuerza = fuerza
	_lugar = Transform3D(katana.arana.global_basis.orthonormalized(), katana.arana.global_position)
	_alturas.clear()
	for i in LADOS + 1:
		_alturas.append(_piso(_lugar * (_en_arco(i / float(LADOS)) * RADIO * 0.9)))
	if _barrio:
		for corte: Array in (CORTES[cual] if cual >= 0 else DEL_CARGADO):
			_lunas.append({"t": 0.0, "lugar": _lugar, "fuerza": fuerza, "lado": corte[0], "cae": corte[1],
				"radio": RADIO + (KatanaArana.HOCES * 0.8 if cual >= 0 else 0.0), "color": _oro(), "claro": _blanco(),
				"borde": VIOLETA_HONDO if cual >= 0 else TINTA, "alfa": TRANSLUCIDA if cual >= 0 else 1.0})


func _process(delta: float) -> void:
	_t += delta
	_desde_llena += delta
	_desde_corte += delta
	for luna in _lunas:
		luna.t += delta
	_lunas = _lunas.filter(func(l: Dictionary) -> bool: return l.t < MEDIALUNA)
	var carga := katana.filo.carga if encendida() else 0.0
	_fuego = carga if carga > _fuego else move_toward(_fuego, carga, 6.0 * delta)
	if encendida():
		_verde = 1.0 if katana.golpe != KatanaArana.CARGADO else katana.carga_de_veneno() * 0.6
	var crece := encendida() and katana.golpe == KatanaArana.AGUIJON
	_cola = move_toward(_cola, 1.0 if crece else 0.0, delta * (5.0 if crece else 8.0))
	var tension := carga
	if _desde_corte < LINEAS:
		tension = -_fuerza
	get_tree().set_group("camara_accion", "tension", tension)
	_borde.visible = _desde_corte < LINEAS and _fuerza > 0.3
	if _borde.visible:
		_borde.queue_redraw()
	_im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if not cam or not (_fuego > 0.0 or _cola > 0.0 or _desde_llena < ESTALLIDO or _desde_corte < MARCA):
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var ojo := cam.global_position
	if _desde_corte < MARCA and _barrio:
		_dibujar_marca()
	if encendida() and katana.golpe == KatanaArana.RETUMBO:
		_dibujar_latidos()
	if _fuego > 0.0:
		if encendida():
			_dibujar_piedras(ojo)
			_dibujar_hilos(ojo)
		var abanico := katana.golpe == KatanaArana.VENDAVAL  # el abanico no se prende fuego: lo rodea el viento (trofeos/abanico.gd)
		if not abanico:
			_dibujar_fuego(ojo)
		if encendida() and carga >= 1.0 and not abanico:
			_dibujar_rayos(ojo)
	if _clavo and _desde_corte < COLA_DURA:
		_dibujar_cola(ojo, 1.0, clampf(_desde_corte / CLAVA, 0.0, 1.0), 1.0 - smoothstep(0.45, 1.0, _desde_corte / COLA_DURA))
	elif _cola > 0.0:
		_dibujar_cola(ojo, _cola, 0.0, 1.0)
	if _desde_llena < ESTALLIDO:
		_dibujar_estallido(cam)
	for luna in _lunas:
		_dibujar_medialuna(luna)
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
	for capa: Array in [[1.0, 0.05, TINTA], [1.0, 0.0, _oro()], [0.35 + 0.25 * llena, 0.0, _blanco()]]:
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
		var color := TINTA if i % 4 == 0 else _oro().lerp(_blanco(), _azar[i + 50])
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
		for capa: Array in [[0.040, TINTA], [0.020, _blanco()]]:
			for k in puntos.size() - 1:
				_linea(puntos[k], puntos[k + 1], ojo, capa[0], capa[1], 1.0)


# ---- el aguijón

## Armado el coletazo, el tambor late: tres rayas que corren por el piso hacia adelante, por donde van a ir las olas.
func _dibujar_latidos() -> void:
	var centro := katana.arana.global_position + Vector3.UP * 0.14
	var frente := katana.arana.global_basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.BACK
	var lado := frente.cross(Vector3.UP) * OndaTambor.MEDIO
	for i in OndaTambor.TICKS:
		var fase := fposmod(_t * 1.1 + i / float(OndaTambor.TICKS), 1.0)
		var lejos := lerpf(1.2, OndaTambor.ALCANCE, 1.0 - pow(1.0 - fase, 2.0))
		for capa: Array in [[0.10, TINTA], [0.055, AGUA]]:
			var ancho: float = capa[0] * (1.0 - fase * 0.5)
			var c := centro + frente * lejos
			var l := lado * lerpf(0.6, 1.0, fase)
			_cuadro(c - l - frente * ancho, c + l - frente * ancho, c - l + frente * ancho, c + l + frente * ancho,
				Color(capa[1], 0.75 * (1.0 - fase * fase)))


## Una cola de escorpión hecha de veneno, que sale de atrás de la araña y se arquea sobre ella.
## "crece" la hace salir, "clava" la lleva de la guardia al golpe y "queda" la deshace.
func _dibujar_cola(ojo: Vector3, crece: float, clava: float, queda: float) -> void:
	var lugar := Transform3D(katana.arana.global_basis.orthonormalized(), katana.arana.global_position)
	var rumbo := Vector3(0, sin(katana.inclinacion), cos(katana.inclinacion))
	var p: Array[Vector3] = []
	for i in 4:
		var fin: Vector3 = COLA_CLAVA[i]
		if i == 3:  # la punta va para donde apunta la katana
			fin = Vector3(0, 0.95, 1.0) + rumbo * 2.3
		var q: Vector3 = COLA[i].lerp(fin, clava * clava)
		if clava == 0.0:  # en guardia se mece, más cuanto más cerca de la punta
			q += Vector3(sin(_t * 3.1 + i) * 0.05, sin(_t * 4.3 + i * 0.7) * 0.05, 0.0) * i
		p.append(lugar * q)
	var alfa := 0.80 * queda
	var ancho := 0.34 * (0.4 + 0.6 * crece) * (0.5 + 0.5 * queda)
	# las cuentas de la cola, de la raíz a la punta: primero la tinta de todas, así quedan pegadas
	for capa: Array in [[1.0, 0.07, TINTA], [1.0, 0.0, VERDE], [0.45, 0.0, VERDE_CLARO]]:
		for i in TRAMOS:
			var a := _curva(p, i / float(TRAMOS) * 0.86 * crece)
			var b := _curva(p, (i + 1.12) / float(TRAMOS) * 0.86 * crece)
			var r := ancho * lerpf(1.0, 0.62, i / float(TRAMOS))
			_cuenta(a, b, ojo, r * capa[0] + capa[1], capa[1], Color(capa[2], alfa * (0.75 if capa[2] == VERDE_CLARO else 1.0)))
	# la bolsa del veneno y la púa
	var bolsa := _curva(p, 0.90 * crece)
	var hacia := (_curva(p, crece) - _curva(p, 0.88 * crece)).normalized()
	hacia = hacia.slerp((lugar.basis * rumbo).normalized(), clava)
	var abajo := (Vector3.DOWN - hacia * hacia.dot(Vector3.DOWN)).normalized()
	# al clavar, la púa se estira derecha como una lanza: su punta es hasta donde llega el golpe
	var ancho_pua := ancho * lerpf(0.62, 1.0, clava)
	var largo_pua := lerpf(ancho * 3.4, KatanaArana.LANZA, clava)
	var late := 1.0 + 0.10 * sin(_t * 14.0) * (1.0 - clava)
	for capa: Array in [[1.0, 0.07, TINTA], [1.0, 0.0, VERDE], [0.45, 0.0, VERDE_CLARO]]:
		var r: float = ancho * 1.25 * late * capa[0] + capa[1]
		var color := Color(capa[2], alfa)
		_cuenta(bolsa - hacia * ancho * 1.2, bolsa + hacia * ancho * 1.2, ojo, r, capa[1], color)
		_pua(bolsa + hacia * ancho * 0.9, hacia, abajo, ojo, ancho_pua * capa[0] + capa[1], largo_pua + capa[1] * 2.0, 1.0 - clava, color)
	if clava > 0.0:
		_dibujar_anillos(bolsa, hacia, largo_pua, queda)
	if clava == 0.0 and crece >= 1.0:  # gotea
		var punta := bolsa + hacia * ancho * 4.0 + abajo * ancho * 1.2
		for i in 3:
			var fase := fposmod(_t * 1.1 + i / 3.0, 1.0)
			var gota := punta + Vector3.DOWN * fase * fase * 1.8
			_cuenta(gota + Vector3.UP * 0.16, gota, ojo, 0.075 * (1.0 - fase), 0.0, Color(VERDE, 0.95))
	elif clava >= 1.0:  # donde clavó, salpica para todos lados
		var s := (_desde_corte - CLAVA) / (COLA_DURA - CLAVA)
		var punta := bolsa + hacia * largo_pua
		for i in 16:
			var a := TAU * i / 16.0 + _azar[i]
			var dir := lugar.basis * Vector3(cos(a), sin(a) * 0.9 + 0.35, 0.25)
			var lejos := (0.5 + 1.5 * _azar[i + 20]) * (1.0 - pow(1.0 - s, 2.0))
			var donde := punta + dir * lejos + Vector3.DOWN * s * s * 0.9
			for capa: Array in [[0.035, TINTA], [0.0, VERDE]]:
				_cuenta(donde - dir * 0.14, donde + dir * 0.10, ojo, (0.05 + 0.07 * _azar[i + 40]) * (1.0 - s) + capa[0] * (1.0 - s), 0.0, Color(capa[1], 0.95))


## Anillos de aire que deja la lanza al pasar: se abren y se afinan.
func _dibujar_anillos(desde: Vector3, hacia: Vector3, largo: float, queda: float) -> void:
	var x := hacia.cross(Vector3.UP).normalized()
	var y := x.cross(hacia)
	var s := clampf(_desde_corte / COLA_DURA, 0.0, 1.0)
	for n in 3:
		var centro := desde + hacia * largo * (0.15 + 0.3 * n)
		var radio := lerpf(0.25, 1.15 - 0.25 * n, 1.0 - pow(1.0 - s, 3.0))
		for capa: Array in [[0.09, TINTA], [0.05, VERDE]]:
			var ancho: float = capa[0] * (1.0 - s)
			for i in LADOS:
				var a := x * cos(TAU * i / LADOS) + y * sin(TAU * i / LADOS)
				var b := x * cos(TAU * (i + 1) / LADOS) + y * sin(TAU * (i + 1) / LADOS)
				_cuadro(centro + a * (radio - ancho), centro + a * (radio + ancho), centro + b * (radio - ancho), centro + b * (radio + ancho), Color(capa[1], 0.9 * queda))


func _curva(p: Array[Vector3], s: float) -> Vector3:
	return p[0].bezier_interpolate(p[1], p[2], p[3], s)


## Un óvalo de cara a la cámara, de "desde" a "hasta".
func _cuenta(desde: Vector3, hasta: Vector3, ojo: Vector3, radio: float, sobra: float, color: Color) -> void:
	var medio := (desde + hasta) * 0.5
	var mira := (ojo - medio).normalized()
	var largo := (hasta - desde) * 0.5
	largo -= mira * largo.dot(mira)
	var eje := largo.normalized() if largo.length() > 0.01 else mira.cross(Vector3.UP).normalized()
	var a := eje * maxf(largo.length() + sobra, radio)
	var b := eje.cross(mira) * radio
	const PASOS := 14
	for i in PASOS:
		var u := TAU * i / PASOS
		var v := TAU * (i + 1) / PASOS
		_triangulo(medio, medio + a * cos(u) + b * sin(u), medio + a * cos(v) + b * sin(v), color)


## La púa: sale de la bolsa y se curva para abajo según "gancho"; con 0 va derecha.
func _pua(desde: Vector3, hacia: Vector3, abajo: Vector3, ojo: Vector3, ancho: float, largo: float, gancho: float, color: Color) -> void:
	const PASOS := 7
	var previo_a := desde
	var previo_b := desde
	for i in PASOS + 1:
		var s := i / float(PASOS)
		var pie := desde + hacia * largo * lerpf(s, sin(s * 1.35), gancho) + abajo * largo * 0.55 * gancho * s * s
		var eje := hacia * cos(s * 1.35 * gancho) + abajo * 0.8 * gancho * s
		var costado := eje.cross(ojo - pie).normalized() * ancho * (1.0 - s)
		if i > 0:
			_cuadro(previo_a, previo_b, pie - costado, pie + costado, color)
		previo_a = pie - costado
		previo_b = pie + costado


func _oro() -> Color:
	return DORADO.lerp(AGUA if katana.con_tambor else (VIOLETA if katana.con_garras else (FUEGO if katana.con_farol else (JADE if katana.con_obi else (AIRE if katana.con_abanico else VERDE)))), _verde)


func _blanco() -> Color:
	return BLANCO.lerp(AGUA_CLARA if katana.con_tambor else (VIOLETA_CLARO if katana.con_garras else (FUEGO_CLARO if katana.con_farol else (JADE_CLARO if katana.con_obi else (AIRE_CLARO if katana.con_abanico else VERDE_CLARO)))), _verde)


# ---- se llenó

## Un aro que corre por el piso y un brillo de cuatro puntas en la hoja.
func _dibujar_estallido(cam: Camera3D) -> void:
	var s := _desde_llena / ESTALLIDO
	var sale := 1.0 - pow(1.0 - s, 3.0)
	var centro := katana.arana.global_position
	for capa: Array in [[0.10, TINTA], [0.05, _oro()]]:
		var medio := lerpf(0.8, 3.4, sale)
		var ancho: float = (capa[0] + 0.10) * (1.0 - s)
		_aro(centro, medio - ancho, medio + ancho, Color(capa[1], 1.0 - s * s))
	var donde := katana.filo.base().lerp(katana.filo.punta(), 0.75)
	donde += (cam.global_position - donde).normalized() * 0.25
	var tamano := 1.25 * sin(minf(s * 1.6, 1.0) * PI)
	var x := cam.global_basis.x.rotated(cam.global_basis.z, 0.5 + s * 0.9)
	var y := cam.global_basis.z.cross(x)
	for capa: Array in [[1.18, 0.15, TINTA], [1.0, 0.10, _oro()], [0.72, 0.065, _blanco()]]:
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
func _dibujar_medialuna(luna: Dictionary) -> void:
	var s: float = luna.t / MEDIALUNA
	var abierta := clampf(luna.t / 0.12, 0.0, 1.0)
	var radio: float = luna.radio * lerpf(0.86, 1.10, 1.0 - pow(1.0 - s, 2.0))
	var grosor: float = (0.50 + 1.05 * luna.fuerza) * (1.0 - s * s)
	for capa: Array in [[1.0, 0.07, luna.borde], [1.0, 0.0, luna.color], [0.55, 0.0, luna.claro]]:
		var previo_a := Vector3.ZERO
		var previo_b := Vector3.ZERO
		for i in LADOS + 1:
			var u := i / float(LADOS) * abierta
			var dir := _en_arco(u) * Vector3(luna.lado, 1.0, 1.0)
			var panza := pow(sin(u / maxf(abierta, 0.01) * PI), 0.8)
			var afuera: float = radio + capa[1] * (1.0 - s)
			var adentro: float = radio - (grosor * capa[0] + capa[1] * (1.0 - s)) * panza
			var alto: Vector3 = Vector3.UP * (1.25 + luna.cae * dir.x)
			var a: Vector3 = luna.lugar * (dir * afuera + alto)
			# el borde de adentro va más bajo: mira hacia la cámara, que está atrás y arriba
			var b: Vector3 = luna.lugar * (dir * adentro + alto - Vector3.UP * (radio - adentro) * 0.55)
			if i > 0:
				_cuadro(previo_a, previo_b, a, b, Color(capa[2], (1.0 - pow(s, 3.0)) * luna.alfa))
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
		_borde.draw_colored_polygon(puntos, Color(TINTA if i % 2 == 0 else _blanco(), 0.8 * _fuerza * (1.0 - s)))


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
