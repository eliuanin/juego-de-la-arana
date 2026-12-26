extends Node3D
## El cuerpo que se ve: viste el .glb al estilo del juego, pasa sus animaciones y les suma encima gestos
## chicos (respirar, parpadear, seguirla con la cabeza, acomodarse). No sabe nada de pelear.
## Su carácter es de templo: respira hondo y despacio, parpadea lento, sigue a la araña con la cabeza sin
## apurarse, casi no se inmuta cuando le pegan, saluda con una reverencia y, vencido, cierra los ojos.
## Las animaciones se hacen en jefes/sapo/fuentes/movimientos.py; cuándo va cada una lo decide sapo.gd.
## Para cambiar el aspecto se reemplaza sapo.glb, mientras conserve los nombres de los materiales y huesos.

const REPOSO := "reposo"
const GIRAR := "girar"
const BUCLES: Array[String] = [REPOSO, GIRAR, "lengua_tira", "mareado", "inflado"]
## Cuánto tarda en pasar de una animación a la otra, si no se pide otra cosa.
const MEZCLA := 0.15
const TINTA := {"piel": 3.2, "tambor": 2.6, "adornos": 2.0, "ojos": 2.0}
## Cuánto se agranda inflado, y de qué color se tiñe enojado.
const INFLADO := 0.20
## Los pasos para girar. Las patas quedan clavadas en el piso mientras el cuerpo gira, y se levantan de a una para
## alcanzarlo (_pisar y _poner_patas): por eso no patina, haga lo que haga con el resto del cuerpo.
## Cuánto tarda un paso (la animación "girar" son dos), cuánto levanta la pata y cuánto le sube la punta (si no, los dedos se meten en el piso).
const PASO := 13.0 / 30.0
const PASO_ALTO := 0.62
const PASO_PUNTA := 0.2
## Cuánto más allá del cuerpo apoya la pata al girar: medio paso, así el cuerpo después le pasa por encima.
const PASO_ADELANTA := 0.15
## Si quedó con las patas más torcidas que esto, las acomoda.
const PATA_TORCIDA := 0.06
## Cuánto se hamaca hacia la pata que queda apoyada, en medio de un ataque ("girar" ya lo trae).
const HAMACA := Vector3(0.16, -0.05, 0)
const HAMACA_LADEA := 0.05
## En estas no pisa, o se cae: las patas vuelven solas a su lugar.
const PATAS_SUELTAS: Array[String] = ["salto_vuelo", "vencido", "postura_rota"]
const COSTADOS: Array[String] = ["L", "R"]
const ENOJADO := Color(1.0, 0.70, 0.62)
## Una respiración entera, en segundos (enojado respira más corto), y cuánto se llena.
const RESPIRO := 4.6
const RESPIRO_ENOJADO := 3.0
const RESPIRO_PANZA := 0.035
## Cuánto puede girar la cabeza para seguirla, y qué tan rápido (lento: no se apura).
const CABEZA_GIRO := 0.6
const CABEZA_RAPIDEZ := 1.6
## Parpadeo lento: cuánto dura y cada cuánto, entre dos valores.
const PARPADEO := 0.5
const PARPADEO_CADA := Vector2(3.5, 7.5)

## Cuánto se aplasta (menor que 1) o se estira (mayor) a lo alto. El ancho compensa.
var estirado := 1.0
## De 0 a 1: la panza inflada.
var inflado := 0.0
## Para qué lado está girando: 1, -1 o 0. Lo pone sapo.gd en cada cuadro, y acá se vuelve pasos.
var gira := 0.0
## Hacia dónde mira con la cabeza, en el mundo, mientras no ataca. INF: de frente.
var mirar_a := Vector3.INF
## De 0 a 1: los ojos entrecerrados, con la mirada fija de cuando se enoja.
var entrecerrado := 0.0
## Enojado respira más corto.
var agitado := false

## De 1 a 0: cuánto le queda de vida cuando se vuelve piedra. En 0 no se mueve más.
var vivo := 1.0
## De 0 a 1: se le escapa la lengua y queda colgando. Es otra malla, porque la de la boca es dura y no se dobla.
var lengua_floja := 0.0
const FLOJA_COLOR := Color("d8345a")
## Por dónde pasa: para afuera (desde la mitad de la boca) y para abajo, en unidades del modelo.
const FLOJA_CURVA: Array[Vector2] = [Vector2(0.9, 0.0), Vector2(1.34, -0.02), Vector2(1.60, -0.16), Vector2(1.68, -0.50), Vector2(1.63, -0.95), Vector2(1.66, -1.30)]
const FLOJA_ANCHO := 0.38
## Los párpados: media bola que baja por delante del ojo. Radio, y desde qué ángulo hasta cuál.
const PARPADO_RADIO := 0.505
const PARPADO_BAJA := Vector2(-1.45, 0.50)
const PARPADO_TARDA := 1.6
const PARPADO_COLOR := Color("7d7f41")

## Mientras la lanza no se le ve también la de adentro de la boca.
var lengua_afuera := false

var animacion: AnimationPlayer
var _huesos: Skeleton3D
var _lengua := -1
var _estirado := 1.0
var _inflado := 0.0
var _temblor := 0.0
var _vueltas := 0.0
var _pieles: Array[ShaderMaterial] = []
var _cabeza := -1
var _pecho := -1
var _ojos: Array[int] = []
var _patas: Array[Dictionary] = []   # los huesos de cada una y cuánto miden
var _cadera := -1
var _apoyo: Array[float] = [0.0, 0.0]  # hacia dónde quedó mirando cada pata, en el mundo
var _antes_miraba := 0.0
var _pata := -1             # la que está en el aire; -1 = las dos apoyadas
var _otra := 0              # la que sigue
var _paso := 0.0            # cuánto va del paso, de 0 a 1
var _sale := 0.0            # desde dónde salió la pata
var _respiro := 0.0
var _giro := 0.0
var _parpado := 0.0          # cuánto lleva del parpadeo en curso; < 0 = ojos abiertos
var _proximo_parpadeo := 2.0
var _parpados: Array[Node3D] = []
var _baja_parpado := 0.0
var _floja: MeshInstance3D
var _encaje := 0.0
var _entrecerrado := 0.0
var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	_lengua = _huesos.find_bone("lengua")
	_cabeza = _huesos.find_bone("cabeza")
	_pecho = _huesos.find_bone("pecho")
	_ojos = [_huesos.find_bone("ojo_L"), _huesos.find_bone("ojo_R")]
	_cadera = _huesos.find_bone("cadera")
	for lado in COSTADOS:
		var muslo := _huesos.find_bone("muslo_" + lado)
		var pantorrilla := _huesos.find_bone("pantorrilla_" + lado)
		var pie := _huesos.find_bone("pie_" + lado)
		var rodilla := _huesos.get_bone_global_rest(pantorrilla).origin
		_patas.append({"muslo": muslo, "pantorrilla": pantorrilla, "pie": pie,
			"arriba": rodilla.distance_to(_huesos.get_bone_global_rest(muslo).origin),
			"abajo": rodilla.distance_to(_huesos.get_bone_global_rest(pie).origin)})
	_antes_miraba = global_rotation.y
	_apoyo.fill(_antes_miraba)
	_azar.randomize()
	_parpado = -1.0
	animacion = find_children("*", "AnimationPlayer", true, false)[0]
	for nombre in BUCLES:
		animacion.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	animacion.playback_default_blend_time = MEZCLA
	animacion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL  # para sumarle los gestos encima
	animacion.play(REPOSO)


func _physics_process(delta: float) -> void:
	delta *= vivo
	if vivo > 0.0:
		_pisar(delta)
		_caminar()
	_huesos.reset_bone_poses()  # los gestos se suman a la animación, no a los del cuadro anterior
	animacion.advance(_sin_pasarse(delta))
	_estirado = lerpf(_estirado, estirado, 1.0 - exp(-14.0 * delta))
	var ancho := 1.0 / sqrt(_estirado)
	_inflado = lerpf(_inflado, inflado, 1.0 - exp(-7.0 * delta))
	_temblor = maxf(_temblor - delta * 3.0, 0.0)
	_gestos(delta)
	_poner_patas()
	var lleno := 0.5 - 0.5 * cos(_respiro)
	var panza := 1.0 + INFLADO * _inflado * (1.0 + 0.03 * sin(_vueltas * 12.0)) + 0.10 * _temblor * sin(_vueltas * 50.0) \
		+ RESPIRO_PANZA * lleno - 0.03 * _encaje
	_vueltas += delta
	scale = Vector3(ancho * panza, _estirado * lerpf(1.0, panza, 0.5), ancho * panza)


## Si tiene una pata en el aire.
func pisando() -> bool:
	return _pata >= 0


## Con cuánta fuerza gira el cuerpo en este momento del paso. En un paso entero da 1 de promedio.
func empuje() -> float:
	return 0.3 + 1.4 * pow(sin(PI * _paso), 2.0) if pisando() else 0.0


## Cuánto está torcida una pata respecto del cuerpo.
func torcida(pata: int) -> float:
	return angle_difference(global_rotation.y, _apoyo[pata])


## Lleva los pasos: qué pata está en el aire y hacia dónde mira cada una.
func _pisar(delta: float) -> void:
	var mira := global_rotation.y
	var de_golpe := absf(angle_difference(_antes_miraba, mira)) > 0.3  # lo pusieron ahí: no fue girando
	_antes_miraba = mira
	if de_golpe or animacion.current_animation in PATAS_SUELTAS:
		_pata = -1
		_paso = 0.0
		for i in 2:
			_apoyo[i] = mira if de_golpe else lerp_angle(_apoyo[i], mira, 1.0 - exp(-12.0 * delta))
		return
	if not pisando():
		if gira != 0.0:
			_levantar(0 if gira > 0.0 else 1)
		else:
			var peor := 0 if absf(torcida(0)) > absf(torcida(1)) else 1
			if absf(torcida(peor)) > PATA_TORCIDA:
				_levantar(peor)
	if not pisando():
		return
	_paso += delta / PASO
	_apoyo[_pata] = lerp_angle(_sale, mira + gira * PASO_ADELANTA, smoothstep(0.0, 1.0, _paso))
	if _paso < 1.0:
		return
	Sonidos.tocar(self, "sapo_aplasta", -13.0, 1.35)
	_otra = 1 - _pata
	_pata = -1
	if gira != 0.0:  # sigue con la otra, sin cortar el ritmo
		_levantar(_otra, _paso - 1.0)
	else:
		_paso = 0.0


func _levantar(pata: int, empezado := 0.0) -> void:
	_pata = pata
	_paso = empezado
	_sale = _apoyo[pata]
	if animacion.current_animation == GIRAR:
		_al_compas()


## "girar" son dos pasos, primero la izquierda: que el cuerpo vaya con las patas.
func _al_compas() -> void:
	animacion.seek((_pata + _paso) * PASO)


## Entre quieto y dando pasos, según esté girando.
func _caminar() -> void:
	var ahora := animacion.current_animation
	if gira != 0.0 and pisando() and ahora == REPOSO:
		animacion.play(GIRAR, 0.22)
		_al_compas()
	elif not pisando() and ahora == GIRAR:
		animacion.play(REPOSO, 0.3)


## Pone cada pata donde está apoyada, o en el aire, encima de lo que haga la animación.
func _poner_patas() -> void:
	if not pisando() and absf(torcida(0)) < 0.001 and absf(torcida(1)) < 0.001:
		return
	var sube := sin(PI * clampf(_paso, 0.0, 1.0)) if pisando() else 0.0
	var pies: Array[Transform3D] = []
	for pata in _patas:
		pies.append(_huesos.get_bone_global_pose(pata.pie))
	if pisando() and animacion.current_animation != GIRAR:
		var lado := -1.0 if _pata == 0 else 1.0  # hacia la que queda apoyada
		var cadera := _huesos.get_bone_global_pose(_cadera)
		cadera.origin += HAMACA * Vector3(lado, 1, 1) * sube
		cadera.basis = Basis(Vector3.BACK, -lado * HAMACA_LADEA * sube) * cadera.basis
		_huesos.set_bone_global_pose(_cadera, cadera)
	for i in 2:
		var gira_pata := Basis(Vector3.UP, torcida(i))
		var pie := Transform3D(gira_pata, Vector3.ZERO) * pies[i]
		if i == _pata:
			pie.origin.y += PASO_ALTO * sube
			pie.basis = Basis(gira_pata.x, -PASO_PUNTA * sube) * pie.basis
		_doblar(_patas[i], pie, torcida(i))


## Dobla la rodilla para que el pie llegue a su lugar.
func _doblar(pata: Dictionary, pie: Transform3D, giro: float) -> void:
	var muslo := _huesos.get_bone_global_pose(pata.muslo)
	var rodilla := _huesos.get_bone_global_pose(pata.pantorrilla).origin.rotated(Vector3.UP, giro * 0.5)
	var arriba: float = pata.arriba
	var abajo: float = pata.abajo
	var d := pie.origin - muslo.origin
	var largo := clampf(d.length(), absf(arriba - abajo) * 1.05, (arriba + abajo) * 0.995)
	var hacia := d.normalized()
	var coseno := (arriba * arriba + largo * largo - abajo * abajo) / (2.0 * arriba * largo)
	var afuera := (rodilla - muslo.origin).slide(hacia).normalized()
	rodilla = muslo.origin + (hacia * coseno + afuera * sqrt(maxf(1.0 - coseno * coseno, 0.0))) * arriba
	pie.origin = muslo.origin + hacia * largo
	muslo.basis = _apuntado(muslo.basis, rodilla - muslo.origin)
	_huesos.set_bone_global_pose(pata.muslo, muslo)
	var pantorrilla := _huesos.get_bone_global_pose(pata.pantorrilla)
	pantorrilla.origin = rodilla
	pantorrilla.basis = _apuntado(pantorrilla.basis, pie.origin - rodilla)
	_huesos.set_bone_global_pose(pata.pantorrilla, pantorrilla)
	_huesos.set_bone_global_pose(pata.pie, pie)


## La misma base, girada lo justo para que el largo del hueso (su eje Y) apunte hacia ahí.
func _apuntado(base: Basis, hacia: Vector3) -> Basis:
	return Basis(Quaternion(base.y.normalized(), hacia.normalized())) * base


## Una animación que no tiene otra detrás se queda en su último cuadro.
func _sin_pasarse(delta: float) -> float:
	var nombre := animacion.current_animation
	if nombre in BUCLES or not animacion.get_queue().is_empty():
		return delta
	var falta := animacion.current_animation_length - animacion.current_animation_position - 0.001
	return minf(delta, maxf(falta, 0.0) / animacion.get_playing_speed())


## Respiración, cabeza y parpadeo: rotaciones encima de las que dejó la animación.
func _gestos(delta: float) -> void:
	_respiro = fmod(_respiro + delta * TAU / (RESPIRO_ENOJADO if agitado else RESPIRO), TAU)
	var lleno := 0.5 - 0.5 * cos(_respiro)
	# la cabeza la sigue despacio, y vuelve al frente cuando ataca
	var meta := 0.0
	if mirar_a.is_finite() and animacion.current_animation in [REPOSO, GIRAR]:
		var l := to_local(mirar_a)
		meta = clampf(atan2(l.x, l.z), -CABEZA_GIRO, CABEZA_GIRO)
	_giro = move_toward(_giro, meta, CABEZA_RAPIDEZ * delta * maxf(absf(meta - _giro), 0.15))
	_encaje = maxf(_encaje - delta * 1.6, 0.0)
	var pecho := Quaternion(Vector3.LEFT, 0.025 * lleno + 0.06 * _encaje)
	_huesos.set_bone_pose_rotation(_pecho, _huesos.get_bone_pose_rotation(_pecho) * pecho)
	var cabeza := Quaternion(Vector3.UP, _giro) * Quaternion(Vector3.LEFT, -0.02 * lleno)
	_huesos.set_bone_pose_rotation(_cabeza, _huesos.get_bone_pose_rotation(_cabeza) * cabeza)
	# parpadeo lento; enojado los entrecierra
	_proximo_parpadeo -= delta
	if _parpado < 0.0 and _proximo_parpadeo <= 0.0:
		_parpado = 0.0
		_proximo_parpadeo = _azar.randf_range(PARPADEO_CADA.x, PARPADEO_CADA.y)
	var cerrado := 0.0
	if _parpado >= 0.0:
		_parpado += delta
		cerrado = sin(PI * clampf(_parpado / PARPADEO, 0.0, 1.0))
		if _parpado >= PARPADEO:
			_parpado = -1.0
	_entrecerrado = move_toward(_entrecerrado, entrecerrado, delta)
	cerrado = 0.0 if _parpados else maxf(cerrado, 0.45 * _entrecerrado)
	if lengua_afuera:  # la que cuelga de la boca se guarda: la que se ve es la lanzada (lengua.gd)
		_huesos.set_bone_pose_scale(_lengua, Vector3.ONE * 0.01)
	if lengua_floja > 0.0:
		_colgar_lengua()
	if _parpados:
		_baja_parpado = minf(_baja_parpado + delta / PARPADO_TARDA, 1.0)
		for p in _parpados:
			p.rotation.x = lerpf(PARPADO_BAJA.x, PARPADO_BAJA.y, smoothstep(0.0, 1.0, _baja_parpado))
	for ojo in _ojos:
		_huesos.set_bone_pose_scale(ojo, Vector3(1.0, 1.0 - 0.88 * cerrado, 1.0))


## Pasa una animación y después sigue con "despues". Vacío: se queda en el último cuadro.
## "desde" la arranca ya empezada, en segundos de la animación.
func hacer(nombre: String, despues := REPOSO, mezcla := MEZCLA, rapidez := 1.0, desde := 0.0) -> void:
	animacion.clear_queue()
	if animacion.current_animation == nombre:
		animacion.stop(true)  # si es la misma otra vez, arranca de nuevo
	animacion.play(nombre, mezcla / rapidez, rapidez)
	if desde > 0.0:
		animacion.seek(desde)
	if despues != "":
		animacion.queue(despues)


## Le pegaron: apenas se acomoda y suelta el aire.
func encajar() -> void:
	_encaje = 1.0


## Vencido: tambalea, se sienta y baja la cabeza con los ojos cerrados, como meditando. Queda así.
func meditar() -> void:
	descansar()
	hacer("vencido", "")
	_poner_parpados()
	mirar_a = Vector3.INF


## Media bola del color de la piel en cada ojo, que gira hasta taparlo.
func _poner_parpados() -> void:
	if _parpados:
		return
	for ojo in _ojos:
		var union := BoneAttachment3D.new()
		union.bone_idx = ojo
		_huesos.add_child(union)
		var bola := SphereMesh.new()
		bola.radius = PARPADO_RADIO
		bola.height = PARPADO_RADIO
		bola.is_hemisphere = true
		bola.radial_segments = 28
		bola.rings = 12
		var m := MeshInstance3D.new()
		m.name = "Parpado"
		m.mesh = bola
		m.material_override = EstiloComic.pintura(null, PARPADO_COLOR)
		var ejes := Node3D.new()  # los del modelo: arriba es arriba y el frente es el frente
		ejes.basis = _huesos.get_bone_global_rest(ojo).basis.orthonormalized().inverse()
		union.add_child(ejes)
		ejes.add_child(m)
		EstiloComic.agregar_tinta(m, 0, 2.6, 8.0)
		m.rotation.x = PARPADO_BAJA.x
		_parpados.append(m)


## La lengua colgando: una cinta gruesa que crece por FLOJA_CURVA. Se rehace mientras cae.
func _colgar_lengua() -> void:
	if not _floja:
		_floja = MeshInstance3D.new()
		_floja.name = "LenguaFloja"
		_floja.mesh = ArrayMesh.new()
		_floja.material_override = EstiloComic.pintura(null, FLOJA_COLOR, 0.35, 0.93)
		_huesos.add_child(_floja)
	var mide := lengua_floja
	if _floja.get_meta("mide", -1.0) == mide:
		return
	_floja.set_meta("mide", mide)
	var boca := _huesos.get_bone_global_pose(_lengua).origin
	var curva := Curve2D.new()
	for i in FLOJA_CURVA.size():
		var va := (FLOJA_CURVA[mini(i + 1, FLOJA_CURVA.size() - 1)] - FLOJA_CURVA[maxi(i - 1, 0)]) / 6.0
		curva.add_point(FLOJA_CURVA[i], -va, va)
	var hasta := curva.get_baked_length() * maxf(mide, 0.05)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const FILAS := 18
	const LADOS := 14
	for i in FILAS + 1:
		var s := float(i) / FILAS
		var p := curva.sample_baked(hasta * s)
		var d := (curva.sample_baked(hasta * minf(s + 0.03, 1.0)) - curva.sample_baked(hasta * maxf(s - 0.03, 0.0))).normalized()
		var grueso := sqrt(maxf(1.0 - pow(maxf(s - 0.78, 0.0) / 0.22, 2.0), 0.0)) * lerpf(0.85, 1.1, s)
		for k in LADOS:
			var a := TAU * k / LADOS
			var lejos := Vector3(cos(a) * FLOJA_ANCHO, 0, 0) + Vector3(0, d.x, -d.y) * sin(a) * FLOJA_ANCHO * 0.32
			st.add_vertex(boca + Vector3(0, p.y, p.x) + lejos * grueso)
	for i in FILAS:
		for k in LADOS:
			var a := i * LADOS + k
			var b := i * LADOS + (k + 1) % LADOS
			for v: int in [a, a + LADOS, b, b, a + LADOS, b + LADOS]:
				st.add_index(v)
	st.generate_normals()
	(_floja.mesh as ArrayMesh).clear_surfaces()
	st.commit(_floja.mesh)
	for viejo in _floja.get_children():
		viejo.free()
	EstiloComic.agregar_tinta(_floja, 0, 2.2, 8.0)


## Un golpe suave en el tambor, sin levantar las manos: apenas se le mueve la panza.
func latir() -> void:
	_temblor = 0.45


## Suelta lo que esté haciendo y vuelve a respirar.
func descansar() -> void:
	animacion.clear_queue()
	animacion.play(REPOSO, 0.4)
	estirado = 1.0
	inflado = 0.0


## Le rebotó un corte.
func temblar() -> void:
	_temblor = 1.0


## Se pone colorado, y queda así.
func enojarse() -> void:
	agitado = true
	entrecerrado = 1.0
	for m in _pieles:
		create_tween().tween_method(func(c: Color) -> void: m.set_shader_parameter("color", c), Color.WHITE, ENOJADO, 0.6)


func duracion(nombre: String) -> float:
	return animacion.get_animation(nombre).length


## Dónde nace la lengua, en el mundo.
func lugar_boca() -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_lengua).origin + Vector3.UP * 0.45


## Arriba de la cabeza y arriba del tambor, en el mundo: donde se para la ranita (muerte_sapo.gd).
func lugar_cabeza() -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_cabeza) * Vector3(0, 1.6, 0)


func lugar_tambor() -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone("tambor_2")).origin


## Dónde está una mano ("L" o "R"), en el mundo.
func lugar_mano(lado: String) -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone("mano_" + lado)) * Vector3(0, 0.4, 0)


func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	var pintura := EstiloComic.pintura(original.albedo_texture)
	malla.material_override = pintura
	if original.resource_name == "piel":
		_pieles.append(pintura)
	EstiloComic.agregar_tinta_animada(malla, TINTA.get(original.resource_name, 2.5), 8.0)
