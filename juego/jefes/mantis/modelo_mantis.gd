class_name ModeloMantis
extends Node3D
## El cuerpo que se ve: viste mantis.glb al estilo del juego, pasa el reposo y le suma encima la mirada, los
## pasos, las reverencias y el sacudón cuando le pegan. Los pies quedan clavados en el piso y dan un paso cuando el
## cuerpo se les va, así camina para cualquier lado y gira sin patinar. También arma la fase 2: se le caen los brazos,
## los ojos se ponen rojos, crece y de la espalda le salen las hoces fantasma. No sabe nada de pelear.
## Los modelos se hacen en jefes/mantis/fuentes.

const HOCES := preload("res://jefes/mantis/hoces.glb")
const FANTASMA := preload("res://jefes/mantis/hoz_fantasma.gdshader")
const HALO := preload("res://jefes/mantis/hoz_halo.gdshader")
const TINTA := 2.4
## El largo de la hoja de cada brazo.
const LARGO_HOJA := 0.9
## Lo mismo para la mitad de adelante de cada hoz.
const LARGO_HOZ := 2.1
const TAMANO_FASE2 := 1.5
const OJOS_ROJOS := Color(1.0, 0.07, 0.05)
const OJOS_CREMA := Color("fff3cf")
const VIOLETA := Color("8a3ffc")
const PALIDA := Color("a9b3a4")
## Las capas del resplandor, de adentro para afuera: grosor, fuerza y color. La primera hace de contorno.
const CAPAS := [[0.022, 1.0, Color("d8b4ff")], [0.06, 0.34, Color("6a2be0")], [0.13, 0.17, Color("6a2be0")], [0.23, 0.09, Color("6a2be0")]]
const LUZ := 0.9
## Cuánto se levantan los codos vacíos para que las mangas cuelguen.
const MANGAS := 0.75
## Hasta dónde gira la cabeza para seguirla, y qué tan rápido.
const CABEZA_GIRO := 0.8
const CABEZA_RAPIDEZ := 3.0
## Las patas, de a dos cruzadas: nunca se levantan las cuatro juntas. Al final, en qué parte de la vuelta le toca a cada
## una cuando camina: primero la de atrás y enseguida la de adelante del otro lado.
const PATAS := [["M_L", 0, 0.62], ["T_R", 0, 0.5], ["M_R", 1, 0.12], ["T_L", 1, 0.0]]
## Caminando: cuánto recorre cada pie apoyado (de costado, menos), qué parte de la vuelta está apoyado, despacio y
## rápido, y cuánto levanta el pie. Entre estas velocidades camina; más rápido es una embestida y da pasos sueltos.
const ZANCADA := 1.25
const ZANCADA_COSTADO := 0.95
const APOYADO := Vector2(0.68, 0.56)
const LEVANTA := 0.36
const CAMINA := Vector2(0.25, 8.0)
## Cuánto acompaña el cuerpo: baja al andar, sube y baja con cada paso, se hamaca y se tira hacia donde va.
const ANDAR_BAJA := 0.10
const ANDAR_SUBE := 0.045
const ANDAR_HAMACA := 0.07
const ANDAR_TIRA := 0.10
## Quieta, un pie que quedó corrido más que esto vuelve a su lugar.
const ACOMODA := 0.12
## Cuánto se le puede ir el cuerpo a un pie antes de dar el paso, cuánto dura y cuánto lo levanta. Un pie que
## quedó más lejos que ARRASTRA va a la rastra: pasa cuando se lanza.
const PASO_LARGO := 0.38
const PASO_DURA := 0.17
const PASO_ALTO := 0.30
const ARRASTRA := 0.95
## Agazapada, cuánto baja; y lanzada, cuánto se tira para adelante.
const AGACHA := 0.32
const INCLINA := 0.5
## La reverencia entera: cuánto baja el pecho y la cabeza.
const REVERENCIA := Vector2(0.75, 0.55)
## Cuánto se dobla para atrás cuando le pegan.
const ENCAJE := 0.14

## A dónde va, en el mundo: los pasos caen un poco más adelante.
var velocidad := Vector3.ZERO
## A cuántas veces su tiempo van las animaciones y los gestos.
var rapidez := 1.0
## De 0 a 1: agazapada, a punto de saltar. De -1 a 1: tirada para atrás o para adelante.
var agazapada := 0.0
var inclinada := 0.0
## Durante el cambio de fase: de 0 a 1 se vence para adelante (negativo, se yergue), y cuánto tiembla.
var vencido := 0.0
var temblor := 0.0
## Las hoces: 1 bien abiertas a los costados, -1 cruzadas adelante. 0 es su lugar.
var hoces_abiertas := 0.0
## Al morir: cuánto queda de cada hoz, de 0 a 1, y cuánto apoya la izquierda en ese lugar del mundo (muerte_mantis.gd).
var hoz_mide := {"L": 1.0, "R": 1.0}
var apoya_hoz := 0.0
var apoya_en := Vector3.ZERO
## Apoyándola, cuánto se puede encoger o estirar para llegar justo.
const APOYA_MIDE := Vector2(0.45, 1.25)
## Al morir: giros que se suman a cada hueso (cabeceo, vuelta y ladeo, en radianes), cuánto se hunde la cadera, y cuánto
## se le resbalan las patas para afuera, de 0 a 1.
var encima := {}
var hunde := 0.0
var resbala := 0.0
const RESBALA_A := 0.3
## Hacia dónde mira, en el mundo. INF: de frente.
var mirar_a := Vector3.INF

## Una pata de andar: sus huesos, dónde va el pie respecto del cuerpo y dónde está en el piso.
class Pie:
	var muslo: int
	var canilla: int
	var pie: int
	var par: int
	var casa: Vector3       # en los ejes del modelo
	var lugar: Vector3      # en el mundo
	var sale: Vector3
	var paso := -1.0        # de 0 a 1 mientras está en el aire
	var turno := 0.0        # cuándo le toca, en la vuelta

var _huesos: Skeleton3D
var _animacion: AnimationPlayer
var _ojos: MeshInstance3D
var _tinta_ojos: MeshInstance3D
var _pinta_ojos: Texture2D
var _brazos: Array[MeshInstance3D] = []
var _hoces: Node3D
var _vuelan: AnimationPlayer
var _huesos_hoces: Skeleton3D
var _luces: Array[OmniLight3D] = []
var _hueso := {}
var _giro := 0.0
var _pies: Array[Pie] = []
var _baja := 0.0
var _cuelga := 0.0
var _reverencia := 0.0
var _encaje := 0.0
var _sin_brazos := false
var _centro_ojos: Array[Vector3] = []
var _vencida := 0.0
var _vuelta := 0.0          # la vuelta de las cuatro patas, de 0 a 1
var _anda := 0.0            # de 0 a 1, cuánto está caminando
var _rumbo := Vector3.ZERO  # la velocidad, en sus ejes y suavizada
var _gira := 0.0            # cuánto gira por segundo
var _frente := INF


func _ready() -> void:
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	_animacion = find_children("*", "AnimationPlayer", true, false)[0]
	for nombre: String in ["pecho", "cabeza", "coxa_L", "coxa_R", "cadera", "abdomen_1", "cola1", "cola2", "falda1", "bufanda1", "bufanda2", "cuello", "abdomen_2", "antena1_L", "antena1_R"]:
		_hueso[nombre] = _huesos.find_bone(nombre)
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	_correr(_animacion, "reposo")
	_armar_hoces()
	for pata: Array in PATAS:
		var p := Pie.new()
		p.muslo = _huesos.find_bone("muslo" + pata[0])
		p.canilla = _huesos.find_bone("canilla" + pata[0])
		p.pie = _huesos.find_bone("pie" + pata[0])
		p.par = pata[1]
		p.turno = pata[2]
		p.casa = _al_modelo() * _huesos.get_bone_global_pose(p.pie).origin
		p.lugar = global_transform * p.casa
		_pies.append(p)


## Del esqueleto a los ejes de este nodo.
func _al_modelo() -> Transform3D:
	return global_transform.affine_inverse() * _huesos.global_transform


## Mientras ataca se mueve en los pasos de la física: si no, con pocos cuadros por segundo la hoja saltaba de un lado al otro
## y a veces no tocaba a la araña. Lo prende combate_mantis.gd.
var con_la_fisica := false


func _process(delta: float) -> void:
	if not con_la_fisica:
		_mover(delta)


func _physics_process(delta: float) -> void:
	if con_la_fisica:
		_mover(delta)


func _mover(delta: float) -> void:
	_medir(delta)
	_huesos.reset_bone_poses()  # los gestos se suman a la animación, no a los del cuadro anterior
	_animacion.advance(delta * rapidez)
	_gestos(delta * rapidez)
	_caminar(delta)
	if _hoces.visible:
		_huesos_hoces.reset_bone_poses()
		_vuelan.advance(delta * rapidez)
		_abrir_brazos_de_hoces()
		_poner_hoces()
		_apoyar_hoces()


## Hace un ataque una vez y vuelve sola al reposo. Los nombres, en ataques_mantis.gd.
func atacar(nombre: String, mezcla := 0.08, desde := 0.0) -> void:
	_animacion.play(nombre, mezcla)
	_animacion.seek(desde)
	_animacion.clear_queue()
	if nombre != "reposo":
		_animacion.queue("reposo")
	if _hoces.visible:
		_vuelan.play(nombre if _vuelan.has_animation(nombre) else "flotar", mezcla)
		_vuelan.seek(desde)
		_vuelan.clear_queue()
		if nombre != "reposo":
			_vuelan.queue("flotar")


## Pone la animación justo en ese momento, después de un cambio de rapidez.
func ajustar(momento: float) -> void:
	_animacion.seek(momento)
	if _hoces.visible:
		_vuelan.seek(momento)


func dura(nombre: String) -> float:
	return _animacion.get_animation(nombre).length


## Las dos puntas de la hoja de ese lado ("L" o "R"), en el mundo: la del brazo o, en la fase 2, la mitad de adelante
## de la hoz. "entera": todo lo que corta, desde el codo del brazo o desde donde nace la hoz.
func hoja(lado: String, entera := false) -> Array[Vector3]:
	if _hoces.visible:
		var h := _huesos_hoces.global_transform * _huesos_hoces.get_bone_global_pose(_huesos_hoces.find_bone("hoz4_" + lado))
		var nace := h.origin
		if entera:
			nace = _huesos_hoces.global_transform * _huesos_hoces.get_bone_global_pose(_huesos_hoces.find_bone("hoz3_" + lado)).origin
		return [nace, h.origin + h.basis.y.normalized() * LARGO_HOZ * scale.x * _abierto]
	var t := _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone("hoja_" + lado))
	var codo := t.origin
	if entera:
		codo = _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone("femur_" + lado)).origin
	return [codo, t.origin + t.basis.y.normalized() * LARGO_HOJA * scale.x]


## Lo que queda de los brazos cae al piso, uno para cada lado, y se deshace.
func soltar_brazos() -> void:
	if _sin_brazos:
		return
	_sin_brazos = true
	for lado: float in [1.0, -1.0]:
		_tirar_brazo(lado)
	for m in _brazos:
		m.hide()


## Las hoces crecen desde la espalda mientras ella se agranda y se le encienden los ojos.
func sacar_hoces(tarda := 0.45) -> void:
	_hoces.show()
	(_ojos.material_override as StandardMaterial3D).albedo_color = OJOS_ROJOS
	var t := create_tween().set_parallel()
	t.tween_property(self, "scale", Vector3.ONE * TAMANO_FASE2, tarda)
	t.tween_method(_abrir, 0.02, 1.0, tarda).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Los ojos pasan de crema a rojo.
func enrojecer(cuanto: float) -> void:
	(_ojos.material_override as StandardMaterial3D).albedo_color = Color.WHITE.lerp(OJOS_ROJOS, cuanto)


## Abre las hoces a los costados, o las cruza adelante con un tajo.
func _abrir_brazos_de_hoces() -> void:
	if is_zero_approx(hoces_abiertas):
		return
	var cruza := maxf(-hoces_abiertas, 0.0)
	for lado: Array in [["_L", 1.0], ["_R", -1.0]]:
		for h: Array in [["hoz1", 0.55, 0.30], ["hoz2", 0.20, 0.35], ["hoz3", 0.10, 0.30]]:
			var b := _huesos_hoces.find_bone(h[0] + lado[0])
			var giro := Quaternion(Vector3.BACK, -lado[1] * h[1] * hoces_abiertas) * Quaternion(Vector3.RIGHT, h[2] * cruza)
			var g := _huesos_hoces.get_bone_global_rest(b).basis.get_rotation_quaternion()
			_huesos_hoces.set_bone_pose_rotation(b, _huesos_hoces.get_bone_pose_rotation(b) * (g.inverse() * giro * g))


## La fase 2 ya puesta, sin la transformación.
func en_fase2() -> void:
	_sin_brazos = true
	for m in _brazos:
		m.hide()
	_hoces.show()
	(_ojos.material_override as StandardMaterial3D).albedo_color = OJOS_ROJOS
	scale = Vector3.ONE * TAMANO_FASE2
	_abrir(1.0)


func encajar(fuerza := 1.0) -> void:
	_encaje = minf(fuerza, 1.5)


## Vencida: se le apagan las hoces y los ojos, y baja la cabeza.
func caer() -> void:
	mirar_a = Vector3.INF
	velocidad = Vector3.ZERO
	agazapada = 0.0
	inclinada = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(self, "_vencida", 1.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_ojos.material_override, "albedo_color", Color(0.12, 0.10, 0.12), 1.0)
	t.tween_method(_abrir, 1.0, 0.02, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(_hoces.hide)


func pintar_ojos(color: Color) -> void:
	(_ojos.material_override as StandardMaterial3D).albedo_color = color


## De 0 a 1: se le va el color.
func palidecer(cuanto: float) -> void:
	for malla: MeshInstance3D in _huesos.find_children("*", "MeshInstance3D", true, false):
		var m := malla.material_override as ShaderMaterial
		if m and m.shader == EstiloComic.COMIC:
			m.set_shader_parameter("color_palido", PALIDA)
			m.set_shader_parameter("palidez", cuanto)


func con_hoces() -> bool:
	return _hoces.visible


func apagar_hoces() -> void:
	_abrir(0.02)
	_hoces.hide()


## Achica cada hoz desde donde nace, y lleva la punta de la izquierda hasta "apoya_en".
func _apoyar_hoces() -> void:
	for lado: String in ["L", "R"]:
		var b := _huesos_hoces.find_bone("hoz1_" + lado)
		if lado == "L" and apoya_hoz > 0.0:
			var g := _huesos_hoces.get_bone_global_pose(b)
			var al_hueso := _huesos_hoces.global_transform.affine_inverse()
			var punta := al_hueso * hoja("L")[1] - g.origin
			var meta := al_hueso * apoya_en - g.origin
			var giro := Quaternion.IDENTITY.slerp(Quaternion(punta.normalized(), meta.normalized()), apoya_hoz)
			var mide := lerpf(1.0, clampf(meta.length() / punta.length(), APOYA_MIDE.x, APOYA_MIDE.y), apoya_hoz)
			_huesos_hoces.set_bone_global_pose(b, Transform3D(Basis(giro).scaled(Vector3.ONE * mide) * g.basis, g.origin))
		if hoz_mide[lado] < 1.0:
			_huesos_hoces.set_bone_pose_scale(b, _huesos_hoces.get_bone_pose_scale(b) * maxf(hoz_mide[lado], 0.001))


## Se inclina y vuelve. "hondo" 1 es la reverencia del saludo; menos, un gesto con la cabeza.
func reverencia(hondo: float, tarda: float) -> void:
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(self, "_reverencia", hondo, tarda * 0.35).set_ease(Tween.EASE_OUT)
	t.tween_interval(tarda * 0.3)
	t.tween_property(self, "_reverencia", 0.0, tarda * 0.35).set_ease(Tween.EASE_IN_OUT)


## Adentro de la neblina los ojos se dibujan por encima de ella, lisos y encendidos enteros. Fuera, como siempre.
func ojos_en_neblina(si: bool) -> void:
	var m := _ojos.material_override as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if si else BaseMaterial3D.TRANSPARENCY_DISABLED
	m.render_priority = 5 if si else 0
	m.disable_fog = si
	m.albedo_texture = null if si else _pinta_ojos
	m.albedo_color = Color.WHITE
	_tinta_ojos.visible = not si


## De 0 a 1: cuánto se le ven los ojos en la neblina.
func abrir_ojos(cuanto: float) -> void:
	if _ojos.material_override.albedo_texture == null:
		_ojos.material_override.albedo_color = Color(OJOS_CREMA, clampf(cuanto * 1.6, 0.0, 1.0))


## El centro de cada ojo, en el mundo.
func lugar_ojo(cual: int) -> Vector3:
	var b: int = _hueso["cabeza"]
	if _centro_ojos.is_empty():
		var suma := [Vector3.ZERO, Vector3.ZERO]
		var son := [0, 0]
		for p: Vector3 in _ojos.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var lado := int(p.x < 0.0)
			suma[lado] += p
			son[lado] += 1
		var de_la_malla := _huesos.get_bone_global_rest(b).affine_inverse()
		for lado in 2:
			_centro_ojos.append(de_la_malla * (suma[lado] / son[lado]))
	return _huesos.global_transform * _huesos.get_bone_global_pose(b) * _centro_ojos[cual]


## Lleva los pies a donde está ahora el cuerpo. Después de cambiarla de lugar de golpe.
func plantar() -> void:
	for p in _pies:
		p.lugar = global_transform * p.casa
		p.paso = -1.0


func _gestos(delta: float) -> void:
	var meta := 0.0
	if mirar_a.is_finite():
		var l := to_local(mirar_a)
		meta = clampf(atan2(l.x, l.z), -CABEZA_GIRO, CABEZA_GIRO)
	_giro = move_toward(_giro, meta, CABEZA_RAPIDEZ * delta * maxf(absf(meta - _giro), 0.15))
	_encaje = move_toward(_encaje, 0.0, delta * 4.0)
	_baja = lerpf(_baja, agazapada, 1.0 - exp(-12.0 * delta))
	_cuelga = lerpf(_cuelga, inclinada, 1.0 - exp(-16.0 * delta))
	var cae := INCLINA * _cuelga + 0.18 * _baja
	_girar("pecho", Quaternion(Vector3.RIGHT, cae + REVERENCIA.x * _reverencia + 0.45 * _vencida + 0.6 * vencido - ENCAJE * _encaje + 0.05 * temblor * sin(Time.get_ticks_msec() * 0.06)))
	# la cabeza la sigue mirando aunque el pecho se incline, salvo en la reverencia
	_girar("cabeza", Quaternion(Vector3.UP, _giro) * Quaternion(Vector3.RIGHT, 0.7 * _vencida + 0.45 * vencido + REVERENCIA.y * _reverencia - 0.8 * cae))
	var cadera: int = _hueso["cadera"]
	var abajo := _huesos.get_bone_global_pose(_huesos.get_bone_parent(cadera)).basis.inverse() * (_al_modelo().basis.inverse() * Vector3.DOWN)
	var sube := ANDAR_SUBE * cos(TAU * 2.0 * _vuelta) - ANDAR_BAJA
	_huesos.set_bone_pose_position(cadera, _huesos.get_bone_pose_position(cadera) + abajo * (AGACHA * _baja + hunde - sube * _anda))
	_acompanar()
	for hueso: String in encima:
		_girar(hueso, Quaternion.from_euler(encima[hueso]))
	if _sin_brazos:
		for lado: String in ["coxa_L", "coxa_R"]:
			_girar(lado, Quaternion(Vector3.RIGHT, MANGAS))


## Cuánto camina y cuánto gira.
func _medir(delta: float) -> void:
	var suave := 1.0 - exp(-10.0 * delta)
	var frente := global_rotation.y
	var gira := 0.0 if _frente == INF or delta <= 0.0 else angle_difference(_frente, frente) / delta
	_frente = frente
	_gira = lerpf(_gira, clampf(gira, -6.0, 6.0), suave)
	_rumbo = _rumbo.lerp((global_basis.inverse() * velocidad * scale.x).limit_length(CAMINA.y), suave)
	var rapido := velocidad.length()
	_anda = lerpf(_anda, smoothstep(CAMINA.x, 1.8, rapido) * (1.0 - smoothstep(CAMINA.y * 0.8, CAMINA.y, rapido)), suave)


## El cuerpo y el kimono siguen el paso: la cadera gira con la pata que avanza, el pecho compensa y se tira hacia
## donde va, y la tela y el abdomen llegan un poco después.
func _acompanar() -> void:
	var vaiven := sin(TAU * _vuelta) * _anda
	var tarde := sin(TAU * (_vuelta - 0.14)) * _anda
	var tira := _rumbo / 4.0 * ANDAR_TIRA
	_girar("cadera", Quaternion(Vector3.UP, ANDAR_HAMACA * vaiven) * Quaternion(Vector3.BACK, 0.5 * ANDAR_HAMACA * vaiven))
	_girar("pecho", Quaternion(Vector3.UP, -1.3 * ANDAR_HAMACA * vaiven) * Quaternion(Vector3.BACK, -0.6 * ANDAR_HAMACA * vaiven - tira.x) * Quaternion(Vector3.RIGHT, tira.z))
	_girar("cabeza", Quaternion(Vector3.UP, 0.3 * ANDAR_HAMACA * vaiven) * Quaternion(Vector3.BACK, 0.1 * ANDAR_HAMACA * vaiven + tira.x) * Quaternion(Vector3.RIGHT, -tira.z))
	_girar("abdomen_1", Quaternion(Vector3.UP, -1.6 * ANDAR_HAMACA * tarde + 0.5 * tira.x) * Quaternion(Vector3.RIGHT, 0.05 * _anda * cos(TAU * (2.0 * _vuelta - 0.2))))
	for tela: String in ["cola1", "cola2", "falda1"]:
		_girar(tela, Quaternion(Vector3.UP, -1.2 * ANDAR_HAMACA * tarde) * Quaternion(Vector3.BACK, 1.5 * tira.x) * Quaternion(Vector3.RIGHT, 0.08 * _anda * sin(TAU * (2.0 * _vuelta - 0.3)) + 0.8 * tira.z))
	for tela: String in ["bufanda1", "bufanda2"]:
		_girar(tela, Quaternion(Vector3.UP, 1.6 * tira.x - 1.4 * ANDAR_HAMACA * tarde) * Quaternion(Vector3.RIGHT, 0.10 * _anda * sin(TAU * (2.0 * _vuelta - 0.35))))


## Cada pie se queda donde pisó hasta que le toca dar el paso; después se dobla la pata para que llegue. Caminando o
## girando van por turno; en una embestida, de a dos cuando el cuerpo se les fue; y quieta, vuelven a su lugar.
func _caminar(delta: float) -> void:
	var rapido := velocidad.length()
	var brazo := Vector2(_pies[0].casa.x, _pies[0].casa.z).length() * scale.x
	var del_pie := rapido + absf(_gira) * brazo  # girando, los pies andan aunque el cuerpo no
	var tarda := PASO_DURA / clampf(rapido / 3.0, 1.0, 3.0)
	var apoyo := 0.0  # cuánto va a estar apoyado después de este paso
	if del_pie > CAMINA.x and rapido < CAMINA.y:
		var parte := lerpf(APOYADO.x, APOYADO.y, smoothstep(1.5, 5.0, del_pie))
		var de_costado := absf(_rumbo.x) / maxf(_rumbo.length(), 0.01) if rapido > CAMINA.x else 1.0
		var zancada := lerpf(ZANCADA, ZANCADA_COSTADO, de_costado) * scale.x * lerpf(0.55, 1.0, smoothstep(0.5, 3.0, del_pie))
		var una := zancada / parte / del_pie  # cuánto dura la vuelta
		_vuelta = fposmod(_vuelta + delta / una, 1.0)
		tarda = (1.0 - parte) * una
		apoyo = parte * una
		for p in _pies:
			var va := fposmod(_vuelta - p.turno, 1.0)  # el paso es lo primero de su turno
			if p.paso < 0.0 and va < (1.0 - parte) * 0.5:
				_levantar(p)
	elif resbala <= 0.0:
		var hasta := PASO_LARGO if rapido > CAMINA.x else ACOMODA
		for par in 2:
			var libre := _pies.all(func(p: Pie) -> bool: return p.par == par or p.paso < 0.0)
			var falta := 0.0
			for p in _pies:
				if p.par == par and p.paso < 0.0:
					falta = maxf(falta, p.lugar.distance_to(global_transform * p.casa))
			if libre and falta > hasta * scale.x:
				for p in _pies:
					if p.par == par:
						_levantar(p)
	var al_hueso := _huesos.global_transform.affine_inverse()
	for p in _pies:
		var casa := global_transform * p.casa
		if p.paso >= 0.0:
			p.paso = minf(p.paso + delta / tarda, 1.0)
			# cae adelante: cuando el cuerpo termine de pasarle por arriba, el pie quedó igual de atrás
			var va := velocidad + Vector3.UP.cross(casa - global_position) * _gira
			var cae := casa + va * ((1.0 - p.paso) * tarda + apoyo * 0.5 if apoyo > 0.0 else tarda if rapido > CAMINA.x else 0.0)
			var alto := (LEVANTA if apoyo > 0.0 else PASO_ALTO) * minf(p.sale.distance_to(cae) / 0.5, 1.0)
			p.lugar = p.sale.lerp(cae, smoothstep(0.0, 1.0, p.paso)) + Vector3.UP * alto * scale.x * sin(PI * pow(p.paso, 0.8))
			if p.paso >= 1.0:
				p.paso = -1.0
		elif resbala > 0.0:
			var afuera := global_transform * (p.casa * Vector3(1.0 + RESBALA_A * resbala, 1.0, 1.0 + RESBALA_A * resbala))
			p.lugar = p.lugar.lerp(afuera, 1.0 - exp(-5.0 * delta))
		p.lugar = casa + (p.lugar - casa).limit_length(ARRASTRA * scale.x)
		p.lugar = _huesos.global_transform * _pisar(p, al_hueso * p.lugar)


func _levantar(p: Pie) -> void:
	p.sale = p.lugar
	p.paso = 0.0


## Dobla el muslo y la canilla para que el pie llegue a ese lugar, en los ejes del esqueleto. Devuelve hasta dónde llegó.
func _pisar(p: Pie, meta: Vector3) -> Vector3:
	var gm := _huesos.get_bone_global_pose(p.muslo)
	var gc := _huesos.get_bone_global_pose(p.canilla)
	var gp := _huesos.get_bone_global_pose(p.pie)
	var a := gm.origin
	var largo_m := a.distance_to(gc.origin)
	var largo_c := gc.origin.distance_to(gp.origin)
	var hasta := (meta - a).limit_length((largo_m + largo_c) * 0.999)
	var d := maxf(hasta.length(), absf(largo_m - largo_c) * 1.001)
	var hacia := hasta.normalized()
	var x := clampf((largo_m * largo_m + d * d - largo_c * largo_c) / (2.0 * largo_m * d), -1.0, 1.0)
	var arriba := _huesos.global_basis.inverse() * Vector3.UP
	var codo := ((gc.origin - a).normalized() + arriba.normalized() * 0.3).slide(hacia).normalized()
	var rodilla := a + (hacia * x + codo * sqrt(1.0 - x * x)) * largo_m
	var pie := a + hacia * d
	var giro_m := Quaternion((gc.origin - a).normalized(), (rodilla - a).normalized())
	var giro_c := Quaternion((gp.origin - gc.origin).normalized(), (pie - rodilla).normalized())
	_huesos.set_bone_global_pose(p.muslo, Transform3D(Basis(giro_m) * gm.basis, a))
	_huesos.set_bone_global_pose(p.canilla, Transform3D(Basis(giro_c) * gc.basis, rodilla))
	# en el aire la punta cuelga, y al caer se levanta para apoyar
	var punta := 0.0 if p.paso < 0.0 else 0.7 * sin(TAU * p.paso) * (1.0 - 0.4 * p.paso)
	var eje := (_huesos.global_basis.inverse() * global_basis.x).normalized()
	_huesos.set_bone_global_pose(p.pie, Transform3D(Basis(eje, punta) * gp.basis, pie))
	return pie


## Suma un giro, en los ejes del modelo, al que dejó la animación.
func _girar(nombre: String, giro: Quaternion) -> void:
	var b: int = _hueso[nombre]
	var g := _huesos.get_bone_global_rest(b).basis.get_rotation_quaternion()
	_huesos.set_bone_pose_rotation(b, _huesos.get_bone_pose_rotation(b) * (g.inverse() * giro * g))


func _correr(anima: AnimationPlayer, nombre: String) -> void:
	anima.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	anima.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL  # para sumarle los gestos
	anima.play(nombre)
	anima.advance(0.0)


func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	if original.resource_name == "ojos":  # brillan solos
		_ojos = malla
		var brillo := StandardMaterial3D.new()
		brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		brillo.albedo_texture = original.albedo_texture
		malla.material_override = brillo
	else:
		malla.material_override = EstiloComic.pintura(original.albedo_texture)
	EstiloComic.agregar_tinta_animada(malla, TINTA, 9.0)
	if original.resource_name == "ojos":
		_pinta_ojos = original.albedo_texture
		_tinta_ojos = malla.get_parent().get_node(NodePath(malla.name + "_tinta"))
	if original.resource_name == "patas":
		_brazos = [malla, malla.get_parent().get_node(NodePath(malla.name + "_tinta"))]


## El fuego violeta y su resplandor.
static func vestir_fantasma(malla: MeshInstance3D) -> void:
	var cuerpo := ShaderMaterial.new()
	cuerpo.shader = FANTASMA
	malla.material_override = cuerpo
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for capa: Array in CAPAS:
		var halo := MeshInstance3D.new()
		halo.mesh = malla.mesh
		halo.skin = malla.skin
		var h := ShaderMaterial.new()
		h.shader = HALO
		h.set_shader_parameter("grosor", capa[0])
		h.set_shader_parameter("fuerza", capa[1])
		h.set_shader_parameter("color", capa[2])
		h.render_priority = -1
		halo.material_override = h
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if malla.skin:
			malla.get_parent().add_child(halo)
			halo.skeleton = malla.skeleton
		else:
			malla.add_child(halo)


func _armar_hoces() -> void:
	_hoces = HOCES.instantiate()
	_huesos.add_child(_hoces)
	var malla: MeshInstance3D = _hoces.find_children("*", "MeshInstance3D", true, false)[0]
	vestir_fantasma(malla)
	for lado: float in [1.0, -1.0]:
		var luz := OmniLight3D.new()
		luz.light_color = VIOLETA
		luz.omni_range = 9.0
		luz.position = Vector3(1.3 * lado, 3.5, -1.1)
		add_child(luz)
		_luces.append(luz)
	_huesos_hoces = _hoces.find_children("*", "Skeleton3D", true, false)[0]
	_vuelan = _hoces.find_children("*", "AnimationPlayer", true, false)[0]
	_correr(_vuelan, "flotar")
	_abrir(0.02)
	_hoces.hide()


var _abierto := 0.02


## De casi 0 a 1: cuánto salieron las hoces. Crecen desde donde nacen, en la espalda.
func _abrir(cuanto: float) -> void:
	_abierto = maxf(cuanto, 0.02)
	for luz in _luces:
		luz.light_energy = LUZ * clampf((_abierto - 0.02) / 0.98, 0.0, 1.0)
		luz.visible = _abierto > 0.03
	_poner_hoces()


func _poner_hoces() -> void:
	var b: int = _hueso["pecho"]
	var reposo := _huesos.get_bone_global_rest(b)
	var nace := reposo.origin
	_hoces.transform = _huesos.get_bone_global_pose(b) * reposo.affine_inverse() \
		* Transform3D(Basis.from_scale(Vector3.ONE * _abierto), nace * (1.0 - _abierto))


## Corta de la malla el brazo de ese lado, tal como está ahora, y lo deja caer.
func _tirar_brazo(lado: float) -> void:
	var datos := _brazos[0].mesh.surface_get_arrays(0)
	_congelar(datos)
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var tris: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	var suyos := PackedInt32Array()
	var medio := Vector3.ZERO
	for i in range(0, tris.size(), 3):
		if puntos[tris[i]].x * lado > 0.0:
			suyos.append_array([tris[i], tris[i + 1], tris[i + 2]])
			medio += puntos[tris[i]]
	if suyos.is_empty():
		return
	medio /= suyos.size() / 3.0
	for i in puntos.size():
		puntos[i] -= medio
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_INDEX] = suyos
	datos[Mesh.ARRAY_BONES] = null
	datos[Mesh.ARRAY_WEIGHTS] = null
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var brazo := MeshInstance3D.new()
	brazo.mesh = malla
	brazo.material_override = _brazos[0].material_override
	brazo.top_level = true
	add_child(brazo)
	brazo.global_transform = _huesos.global_transform * Transform3D(Basis.IDENTITY, medio)
	EstiloComic.agregar_tinta(brazo, 0, TINTA, 9.0)
	var piso := global_position.y + 0.16
	var cae := brazo.global_position + global_basis.orthonormalized() * Vector3(0.45 * lado, 0, 0.55)
	var t := brazo.create_tween()
	t.set_parallel()
	t.tween_property(brazo, "global_position:x", cae.x, 0.5)
	t.tween_property(brazo, "global_position:z", cae.z, 0.5)
	t.tween_property(brazo, "global_position:y", piso, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(brazo, "rotation", brazo.rotation + Vector3(1.35, 0.5 * lado, 0.3 * lado), 0.5)
	t.chain().tween_callback(Sonidos.tocar.bind(self, "golpe_caparazon"))
	t.chain().tween_interval(3.0)
	t.chain().tween_property(brazo, "scale", Vector3.ONE * 0.01, 0.6)
	t.chain().tween_callback(brazo.queue_free)


## Deja la malla de los brazos quieta en la pose de ahora, en los ejes del esqueleto.
func _congelar(datos: Array) -> void:
	var piel := _brazos[0].skin
	var mueve: Array[Transform3D] = []
	for i in piel.get_bind_count():
		var b := piel.get_bind_bone(i)
		if b < 0:
			b = _huesos.find_bone(piel.get_bind_name(i))
		mueve.append(_huesos.get_bone_global_pose(b) * piel.get_bind_pose(i))
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = datos[Mesh.ARRAY_NORMAL]
	var huesos: PackedInt32Array = datos[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = datos[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var por_punto := huesos.size() / puntos.size()
	for i in puntos.size():
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		for k in range(i * por_punto, (i + 1) * por_punto):
			if pesos[k] > 0.0:
				p += mueve[huesos[k]] * puntos[i] * pesos[k]
				n += mueve[huesos[k]].basis * normales[i] * pesos[k]
		puntos[i] = p
		normales[i] = n.normalized()
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_NORMAL] = normales
