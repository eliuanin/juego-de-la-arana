class_name ModeloGekko
extends Node3D
## El cuerpo que se ve de Yamori: viste gekko.glb al estilo del juego, pasa sus animaciones, y les suma encima la mirada y
## el farol. No sabe nada de pelear. El modelo y los movimientos se hacen en jefes/gekko/fuentes.

const TINTA := 2.4
## Panza arriba, a qué altura queda el origen.
const PANZA := 1.75
## Las mallas que se van con la cola, y las que se le caen a media vida.
const DE_LA_COLA := ["cola", "soga_cola", "farol", "papel"]
const DE_ENCIMA := ["armadura", "casco"]
## A oscuras la piel toma el color de la pared, y los ojos brillan más.
const PIEL_OSCURA := Color(0.46, 0.50, 0.68)
const OJOS_OSCUROS := Color(3.2, 2.35, 0.85)
const OJOS := Color(1.15, 1.0, 0.82)
## Camuflado, qué tan rápido va para que el dibujo de la pared ondule del todo con él.
const CAMUFLA_ONDULA := 7.0
## Estos tramos tienen dos vértebras (lomo y lomo2): lo que se tuerce se reparte entre las dos.
const VERTEBRAS := ["lomo", "pecho", "cuello"]
## Cuando el lomo culebrea, cuánto se quedan quietos el pecho en su lugar y la cabeza mirando derecho.
const PECHO_QUIETO := 0.8
const CABEZA_QUIETA := 0.75
## Con estos gestos las patas las lleva patas_gekko.gd: pisa y no se desliza.
const PISA := ["", "cuelga", "acecho", "apunta", "lame"]
## Hasta dónde gira la cabeza para seguirla: al costado, y para arriba y abajo. Y qué tan rápido.
const MIRA := Vector2(1.15, 0.8)
const MIRA_RAPIDEZ := 11.0
## Lo que arrastra la cola cuando camina o está parado: al girar llega tarde, al arrancar se estira y al frenar sigue de largo
## para arriba. Es un resorte: cuánto lo mueve cada cosa, dureza, freno y tope.
const ARRASTRE_GIRO := 0.075
const ARRASTRE_FRENO := 0.004
const RESORTE := 95.0
const RESORTE_FRENO := 11.0
const ARRASTRE_TOPE := Vector2(0.26, 0.14)
## La cola nunca está quieta: serpentea de la base a la punta, y cada tanto pega un latigazo nervioso. Más amplio y más rápido
## cuanto más apurado va. El lomo acompaña.
const SERPENTEA := 0.17
const SERPENTEA_RITMO := 2.6
const LATIGAZO := 0.42
const LATIGAZO_DURA := 0.55
## La cola manda y el farol la sigue: el ataque le dice con cola_a para dónde apuntar, siempre antes de mover el farol. Qué
## tan pegada sigue a ese punto, y qué tan rápido deja la animación y vuelve a ella.
const COLA_SIGUE := 30.0
const COLA_TOMA := 16.0
const COLA_SUELTA := 7.0
const CONTRAPESO := 0.16
const CONTRAPESO_LATIGO := 0.26
const CONTRAPESO_TOPE := 1.15

## La velocidad sobre la superficie donde está, en el mundo.
var velocidad := Vector3.ZERO
var rapidez := 1.0
## Hacia dónde mira, en el mundo. INF: donde diga la animación.
var mirar_a := Vector3.INF
var farol := FarolGekko.new()
## A dónde apunta la cola en este paso, en el mundo. INF: donde diga la animación. Hay que darlo en cada paso.
var cola_a := Vector3.INF
## La cola como un látigo: recibe un lugar de la cola, de 0 (la base) a 1 (la punta), y dice para dónde va ese tramo, en el
## mundo. Le gana a cola_a. También hay que darlo en cada paso.
var latigo: Callable
var temblor := 0.0
var lengua := LenguaGekko.new()
var ojos := OjosGekko.new()
## Si dice algo, solo se ven estas mallas (la cola suelta usa el mismo modelo).
var solo: Array = []
## Lo que se le suma a la pose antes de colgar el farol.
var encima: Callable
## Lo que se le suma antes de apoyar las patas: se mueve el cuerpo y ellas quedan donde pisan (muerte_gekko.gd).
var rendido: Callable
## Patas para arriba, de 0 a 1.
var panza := 0.0
## De 0 a 1: la piel toma el dibujo de la pared, y solo se le ven los ojos.
var camufla := 0.0:
	set(cuanto):
		if cuanto != camufla:
			camufla = cuanto
			_camuflar()

var _huesos: Skeleton3D
var _patas: PatasGekko
var _cuerpo := CuerpoGekko.new()
var _cadera: int
var _cadera_pose := Vector3.ZERO  # dónde la dejó la animación, sin lo que se le suma
var _pecho: int
var _animacion: AnimationPlayer
var _cabeza: int
var _gesto := ""            # la animación que manda; vacío, camina o descansa
var _vista := Vector2.ZERO
var _frente := Basis.IDENTITY
var _arrastre := Vector2.ZERO  # al costado y para arriba, en cada tramo de la cola
var _arrastre_va := Vector2.ZERO
var _iba := 0.0
var _contra := Vector2.ZERO     # el contrapeso: hacia adelante y al costado
var _contra_va := Vector2.ZERO
var _cola_va := Vector3.BACK    # para dónde apunta la cola, en sus ejes, y cuánto le gana a la animación
var _cola_peso := 0.0
var _tramos: Array[Vector3] = []  # con látigo, para dónde va cada tramo, en sus ejes, y cuánto le gana a la animación
var _tramos_peso := 0.0
var _ondula := 0.0          # camuflado, cuánto se nota que se mueve
var _vida := 0.0            # cuánto serpentea
var _onda := 0.0
var _latigazo := 2.0        # cuánto falta para el próximo; negativo, cuánto hace que arrancó
var _para_donde := 1.0
var _camuflaje: ShaderMaterial


func _ready() -> void:
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	_animacion = find_children("*", "AnimationPlayer", true, false)[0]
	_patas = PatasGekko.new(_huesos)
	_cadera = _huesos.find_bone("cadera")
	_cadera_pose = _huesos.get_bone_pose_position(_cadera)
	_pecho = _huesos.find_bone("pecho2")
	_cabeza = _huesos.find_bone("cabeza")
	for nombre: String in ["reposo", "aire", "cuelga", "mareado"]:
		_animacion.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	_animacion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL  # para sumarle la mirada y el farol
	_animacion.play("reposo")
	_animacion.advance(0.0)
	var papel: MeshInstance3D
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if malla.name == "papel":
			papel = malla
		else:
			_vestir(malla)
	esconder(["cadena"])  # la del modelo es para mirarlo en Blender; en el juego la hace cadena_gekko.gd
	if solo:
		esconder(["cuerpo", "ojos"] + DE_LA_COLA.filter(func(n: String) -> bool: return n not in solo) + DE_ENCIMA)
	add_child(farol)
	farol.armar(_huesos, papel)
	if not solo:
		add_child(ojos)
		ojos.armar(_huesos, malla("ojos"))
	lengua.modelo = self
	add_child(lengua)


func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	malla.extra_cull_margin = 4.0
	if malla.name == "ojos":
		var brillo := StandardMaterial3D.new()
		brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		brillo.albedo_texture = original.albedo_texture
		brillo.albedo_color = OJOS
		malla.material_override = brillo
	else:
		malla.material_override = EstiloComic.pintura(original.albedo_texture)
	EstiloComic.agregar_tinta_animada(malla, TINTA, 9.0)


## Hace un gesto. Al terminar se queda en la última pose, hasta que se lo suelte con descansar(). en: que dure justo eso.
func hacer(nombre: String, mezcla := 0.1, desde := 0.0, en := 0.0) -> void:
	_gesto = nombre
	_animacion.stop(true)
	_animacion.play(nombre, mezcla, dura(nombre) / en if en > 0.0 else 1.0)
	_animacion.seek(desde, false)


func descansar(mezcla := 0.2) -> void:
	if _gesto:
		_gesto = ""
		_animacion.play("reposo", mezcla)


func dura(nombre: String) -> float:
	return _animacion.get_animation(nombre).length


func haciendo() -> String:
	return _gesto


## Un paso: lo llama gekko.gd en cada cuadro de física, después de moverlo.
func pasar(delta: float) -> void:
	if delta <= 0.0:
		return
	var giro := (_frente.inverse() * global_basis).get_rotation_quaternion()
	var gira := giro.get_angle() / delta
	var dobla := giro.get_euler().y / delta if gira < 12.0 else 0.0
	_arrastrar(delta, dobla)
	_frente = global_basis
	_huesos.set_bone_pose_position(_cadera, _cadera_pose)
	_animacion.advance(delta * rapidez)
	_cadera_pose = _huesos.get_bone_pose_position(_cadera)
	position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * temblor + Vector3.UP * panza * PANZA
	rotation.z = panza * PI
	if _camuflaje and camufla > 0.0:
		_ondula = move_toward(_ondula, minf(velocidad.length() / CAMUFLA_ONDULA, 1.0), delta * 5.0)
		_camuflaje.set_shader_parameter("mueve", _ondula)
	if not solo:
		_cuerpo.pasar(delta, global_basis.inverse() * velocidad, dobla, _patas.apoyo, not _gesto and panza <= 0.0)
		_culebrear(delta)
	_doblar_cola()
	_contrapesar(delta)
	_serpentear(delta)
	_mirar(delta)
	if rendido.is_valid():
		rendido.call()
	if not solo:
		_patas.pasar(delta, _gesto in PISA and panza <= 0.0)
	if encima.is_valid():
		encima.call()
	_apuntar(delta)
	_dar_latigo(delta)
	farol.pasar(delta)
	if not solo:
		ojos.pasar(delta)


## El lomo en ese: el pecho y la cadera giran al revés con los pasos, y al doblar la cadera llega tarde. El peso del cuerpo
## va acá. El pecho no se corre de su lugar y la cabeza sigue derecha.
func _culebrear(delta: float) -> void:
	var pecho := _huesos.get_bone_global_pose(_pecho).origin
	var cabeza := _hacia(_cabeza)
	var paso := _patas.culebreo(delta)
	var cadera := paso.y + _cuerpo.giro.y
	torcer("cadera", Vector3.UP, cadera)
	torcer("cadera", Vector3.BACK, _cuerpo.giro.z)
	torcer("cadera", Vector3.RIGHT, _cuerpo.giro.x)
	torcer("lomo", Vector3.UP, -(cadera - paso.x) * 0.55)
	torcer("pecho", Vector3.UP, -(cadera - paso.x) * 0.45)
	torcer("cola0", Vector3.UP, -paso.y * 0.8)
	torcer("cuello", Vector3.UP, wrapf(cabeza - _hacia(_cabeza), -PI, PI) * CABEZA_QUIETA)
	torcer("cuello", Vector3.BACK, -_cuerpo.giro.z * CABEZA_QUIETA)
	torcer("cuello", Vector3.RIGHT, -_cuerpo.giro.x * CABEZA_QUIETA)
	var corre := _cuerpo.lugar
	corre.x += (pecho.x - _huesos.get_bone_global_pose(_pecho).origin.x) * PECHO_QUIETO
	var padre := _huesos.get_bone_global_pose(_huesos.get_bone_parent(_cadera)).basis
	_huesos.set_bone_pose_position(_cadera, _cadera_pose + padre.inverse() * corre)


## Baja el cuerpo contra lo que pisa.
func hundir(cuanto: float) -> void:
	var padre := _huesos.get_bone_global_pose(_huesos.get_bone_parent(_cadera)).basis
	_huesos.set_bone_pose_position(_cadera, _huesos.get_bone_pose_position(_cadera) + padre.inverse() * Vector3.DOWN * cuanto)


## Para qué lado mira un hueso en el piso, según cuánto giró desde que está parado.
func _hacia(h: int) -> float:
	var z := _huesos.get_bone_global_pose(h).basis * _huesos.get_bone_global_rest(h).basis.inverse() * Vector3.BACK
	return atan2(z.x, z.z)


func _arrastrar(delta: float, gira: float) -> void:
	var va := velocidad.dot(global_basis.z)
	var frena := clampf((_iba - va) / delta, -60.0, 60.0)
	_iba = va
	var meta := Vector2.ZERO
	if not _gesto:  # los gestos ya traen su propio arrastre
		meta = Vector2(-gira * ARRASTRE_GIRO, frena * ARRASTRE_FRENO).clamp(-ARRASTRE_TOPE, ARRASTRE_TOPE)
	_arrastre_va += ((meta - _arrastre) * RESORTE - _arrastre_va * RESORTE_FRENO) * delta
	_arrastre = (_arrastre + _arrastre_va * delta).clamp(-ARRASTRE_TOPE * 1.3, ARRASTRE_TOPE * 1.3)


func _doblar_cola() -> void:
	if _arrastre.length() < 0.004:
		return
	for i in range(1, 7):
		torcer("cola%d" % i, Vector3.UP, _arrastre.x)
		torcer("cola%d" % i, Vector3.RIGHT, _arrastre.y)


## Colgado, el cuerpo hace contrapeso con la cola.
func _contrapesar(delta: float) -> void:
	var meta := Vector2.ZERO
	var fuerza := lerpf(CONTRAPESO, CONTRAPESO_LATIGO, _tramos_peso)
	if _gesto == "cuelga" and latigo.is_valid():
		var va := global_basis.inverse() * (latigo.call(0.4) as Vector3)
		meta = Vector2(atan2(va.z, maxf(va.y, 0.2)), -atan2(va.x, maxf(va.y, 0.2))).limit_length(CONTRAPESO_TOPE)
	elif _gesto == "cuelga" and cola_a.is_finite():
		var d := to_local(cola_a) - to_local(hueso("cola2"))
		meta = Vector2(atan2(d.z, maxf(d.y, 1.0)), -atan2(d.x, maxf(d.y, 1.0))).limit_length(CONTRAPESO_TOPE)
	_contra_va += ((meta - _contra) * RESORTE * 1.6 - _contra_va * RESORTE_FRENO * 1.3) * delta
	_contra += _contra_va * delta
	if _contra.length() < 0.004:
		return
	for h: String in ["lomo", "pecho"]:
		torcer(h, Vector3.RIGHT, -_contra.x * fuerza)
		torcer(h, Vector3.BACK, -_contra.y * fuerza)


## Arquea la cola entera, pareja, hasta que la punta quede en la línea que va de su base a "cola_a".
func _apuntar(delta: float) -> void:
	var apunta := cola_a.is_finite()
	var base := to_local(hueso("cola2"))
	var punta := (to_local(farol.nace()) - base).normalized()
	if apunta:
		var hacia := (to_local(cola_a) - base).normalized()
		_cola_va = hacia if _cola_peso < 0.01 else _cola_va.slerp(hacia, 1.0 - exp(-COLA_SIGUE * delta)).normalized()
	_cola_peso = lerpf(_cola_peso, 1.0 if apunta else 0.0, 1.0 - exp(-(COLA_TOMA if apunta else COLA_SUELTA) * delta))
	cola_a = Vector3.INF
	if _cola_peso < 0.01:
		return
	var meta := punta.slerp(_cola_va, _cola_peso)
	for vuelta in 3:
		var falta := punta.angle_to(meta)
		var eje := punta.cross(meta)
		if falta < 0.01 or eje.length() < 0.0001:
			return
		for i in range(2, 8):
			torcer("cola%d" % i, eje.normalized(), falta * 0.28)
		punta = (to_local(farol.nace()) - base).normalized()


## Pone cada tramo de la cola para donde dice "latigo". Con la punta atrasada, la fuerza viaja de la base a la punta.
func _dar_latigo(delta: float) -> void:
	var pega := latigo.is_valid()
	if pega:
		_tramos.clear()
		for i in 6:
			_tramos.append(global_basis.inverse() * (latigo.call(i / 5.0) as Vector3))
	latigo = Callable()
	_tramos_peso = lerpf(_tramos_peso, 1.0 if pega else 0.0, 1.0 - exp(-(COLA_TOMA if pega else COLA_SUELTA) * delta))
	if _tramos_peso < 0.01:
		return
	var puntos: Array[Vector3] = []
	for i in range(2, 8):
		puntos.append(to_local(hueso("cola%d" % i)))
	puntos.append(to_local(farol.nace()))
	for i in 6:
		var nombre := "cola%d" % (i + 2)
		var va := (puntos[i + 1] - puntos[i]).normalized().slerp(_tramos[i], _tramos_peso)
		var ahora := ((to_local(hueso("cola%d" % (i + 3))) if i < 5 else to_local(farol.nace())) - to_local(hueso(nombre))).normalized()
		var eje := ahora.cross(va)
		if eje.length() > 0.0001:
			torcer(nombre, eje.normalized(), ahora.angle_to(va))


## En los golpes la cola la maneja la animación. La cola suelta tiene su propio vaivén, en cola_gekko.gd.
func _serpentear(delta: float) -> void:
	var viva := 0.0 if solo else 1.0 if not _gesto or _gesto in ["lame", "acecho"] else 0.45 if _gesto in ["cuelga", "mareado"] else 0.0
	_vida = lerpf(_vida, viva, 1.0 - exp((-5.0 if viva > _vida else -14.0) * delta))
	_onda += delta * (SERPENTEA_RITMO + minf(velocidad.length(), 9.0) * 0.45)
	_latigazo -= delta
	if _latigazo < -LATIGAZO_DURA - 0.5:
		_latigazo = randf_range(1.1, 3.2)
		_para_donde = -_para_donde if randf() < 0.7 else _para_donde
	if _vida < 0.01:
		return
	for i in range(1, 8):
		var punta := i / 7.0
		var costado := SERPENTEA * (0.45 + 0.75 * punta) * sin(_onda - i * 0.8)
		var tarda := (-_latigazo - 0.05 * i) / LATIGAZO_DURA  # el latigazo viaja de la base a la punta
		if tarda > 0.0 and tarda < 1.0:
			costado += LATIGAZO * _para_donde * punta * sin(tarda * TAU) * (1.0 - tarda)
		torcer("cola%d" % i, Vector3.UP, costado * _vida)
		torcer("cola%d" % i, Vector3.RIGHT, 0.08 * sin(_onda * 0.63 - i * 0.7) * _vida)
	torcer("lomo", Vector3.UP, 0.05 * sin(_onda + 0.9) * _vida)
	torcer("pecho", Vector3.UP, -0.07 * sin(_onda + 0.4) * _vida)
	torcer("pecho", Vector3.RIGHT, 0.035 * sin(_onda * 1.3) * _vida)  # respira
	torcer("cuello", Vector3.RIGHT, -0.05 * sin(_onda * 1.3 - 0.5) * _vida)


func _mirar(delta: float) -> void:
	var meta := Vector2.ZERO
	if mirar_a.is_finite():
		var d := to_local(mirar_a) - Vector3(0, 1.1, 2.0)
		if d.z > -absf(d.x):  # lo que tiene atrás no lo sigue
			meta = Vector2(clampf(atan2(d.x, maxf(d.z, 0.2)), -MIRA.x, MIRA.x), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -MIRA.y, MIRA.y))
	_vista = _vista.lerp(meta, 1.0 - exp(-MIRA_RAPIDEZ * delta))
	if _vista.length() < 0.01:
		return
	for h: Array in [["cuello", 0.45], ["cabeza", 0.55]]:
		torcer(h[0], Vector3.RIGHT, _vista.y * h[1])
		torcer(h[0], Vector3.UP, _vista.x * h[1])


## Se pasa la lengua por el ojo: "parte" es cuánto va, de 0 a 1.
func lamer(parte: float) -> void:
	lengua.lamer(parte)


## Un punto pegado a la cabeza, dado como está en el modelo parado y quieto (+Z el hocico), en el mundo.
func punto_cabeza(p: Vector3) -> Vector3:
	return _huesos.global_transform * (_huesos.get_bone_global_pose(_cabeza) * (_huesos.get_bone_global_rest(_cabeza).affine_inverse() * p))


## Le gira un hueso alrededor de un eje del modelo, sobre la pose que tenga.
func torcer(nombre: String, eje: Vector3, cuanto: float) -> void:
	if nombre in VERTEBRAS:
		cuanto *= 0.5
		_torcer_hueso(nombre + "2", eje, cuanto)
	_torcer_hueso(nombre, eje, cuanto)


func _torcer_hueso(nombre: String, eje: Vector3, cuanto: float) -> void:
	var h := _huesos.find_bone(nombre)
	var padre := _huesos.get_bone_global_pose(_huesos.get_bone_parent(h)).basis.orthonormalized()
	_huesos.set_bone_pose_rotation(h, (padre.inverse() * Basis(eje, cuanto) * padre).get_rotation_quaternion() * _huesos.get_bone_pose_rotation(h))


## Le saca la pose a un hueso, de a poco: con 1 queda como está el modelo parado.
func aflojar(nombre: String, cuanto: float) -> void:
	var h := _huesos.find_bone(nombre)
	_huesos.set_bone_pose_rotation(h, _huesos.get_bone_pose_rotation(h).slerp(_huesos.get_bone_rest(h).basis.get_rotation_quaternion(), cuanto))


func huesos() -> Skeleton3D:
	return _huesos


func malla(nombre: String) -> MeshInstance3D:
	return find_children(nombre, "MeshInstance3D", true, false)[0]


func esconder(nombres: Array) -> void:
	for n: String in nombres:
		for m: Node3D in find_children(n, "MeshInstance3D", true, false) + find_children(n + "_tinta", "MeshInstance3D", true, false):
			m.hide()
	if "farol" in nombres:
		farol.cadena.hide()


func _camuflar() -> void:
	var m := malla("cuerpo").material_override as ShaderMaterial
	var borde := (find_child("cuerpo_tinta", true, false) as MeshInstance3D).material_override as ShaderMaterial
	m.shader = EstiloComic.COMIC_CAMUFLA if camufla > 0.0 else EstiloComic.COMIC
	borde.shader = EstiloComic.TINTA_CAMUFLA if camufla > 0.0 else EstiloComic.TINTA
	if camufla > 0.0 and not _camuflaje:
		_camuflaje = ShaderMaterial.new()
		_camuflaje.shader = preload("res://jefes/gekko/camuflaje.gdshader")
	m.next_pass = _camuflaje if camufla > 0.0 else null
	for cual: ShaderMaterial in [m, borde, _camuflaje]:
		if cual:
			cual.set_shader_parameter("camufla", camufla)
	ojos.escondido = camufla


## La fase 2: la piel se le oscurece y se le encienden los ojos.
func a_oscuras(en: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(malla("cuerpo").material_override, "shader_parameter/color", PIEL_OSCURA, en)
	t.tween_property(malla("ojos").material_override, "albedo_color", OJOS_OSCUROS, en)


## El resplandor de los ojos: 0 es apagados, como en la fase 1.
func encender_ojos(cuanto: float, en: float) -> void:
	create_tween().tween_property(ojos, "fuerza", cuanto, en)


## Se murió: los ojos se le apagan.
func apagar_ojos(en: float) -> void:
	encender_ojos(0.0, en)
	create_tween().tween_property(malla("ojos").material_override, "albedo_color", OJOS * 0.45, en)


## Una copia suelta y dura de una malla, donde la tiene ahora ese hueso, con el origen en su medio.
func pedazo(nombre: String, hueso_suyo: String) -> MeshInstance3D:
	var de := malla(nombre)
	var m := MeshInstance3D.new()
	var medio := de.mesh.get_aabb().get_center()
	m.mesh = de.mesh
	m.position = -medio
	var suelto := MeshInstance3D.new()
	suelto.add_child(m)
	m.material_override = de.material_override
	var tinta := MeshInstance3D.new()
	tinta.mesh = de.mesh
	tinta.material_override = malla(nombre + "_tinta").material_override
	tinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(tinta)
	var h := _huesos.find_bone(hueso_suyo)
	suelto.transform = (_huesos.global_transform * _huesos.get_bone_global_pose(h) * _huesos.get_bone_global_rest(h).affine_inverse()).translated_local(medio)
	return suelto


## Se pone en la misma pose que otro, y se queda ahí.
func copiar(otro: ModeloGekko) -> void:
	_animacion.stop(true)
	for h in _huesos.get_bone_count():
		_huesos.set_bone_pose_rotation(h, otro._huesos.get_bone_pose_rotation(h))
		_huesos.set_bone_pose_position(h, otro._huesos.get_bone_pose_position(h))
	_cadera_pose = _huesos.get_bone_pose_position(_cadera)


## Dónde está un hueso, en el mundo.
func hueso(nombre: String) -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone(nombre)).origin
