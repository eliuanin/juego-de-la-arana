class_name ModeloKiyohime
extends Node3D
## Lo que se ve de Kiyohime, en sus dos fases: viste kiyohime.glb al estilo del juego, le pone el esqueleto donde dice CuerpoSerpiente, y
## le suma la respiración, la lengua, la boca, el moño, las cintas y la máscara. En la fase 2, la capucha y las puntas largas del
## obi desatado. No sabe nada de pelear.
## El modelo se hace en jefes/serpiente/fuentes.

const TINTA := 2.4
const OJOS := Color(1.15, 1.0, 0.85)
const OJOS_MUERTOS := Color(0.10, 0.09, 0.09)
const OJOS_PELIGRO := Color(2.2, 0.25, 0.15)
const CALIENTE := Color(1.0, 0.34, 0.24)
## Respira hondo y lento, y la respiración viaja por el cuerpo.
const RESPIRA := 0.022
const RESPIRA_RITMO := 1.5
## Al avanzar, los músculos empujan: una onda que va de la cabeza a la cola.
const EMPUJA := 0.030
## Hasta dónde abre la boca, en radianes.
const ABRE := 1.05
## La cabeza: cuánto se adelanta y a qué altura va, paseando y enroscada; y qué tan rápido llega.
const PASEA := Vector2(10.2, 2.9)
const VIGILA := Vector2(5.3, 3.0)
## Con la capucha abierta va alzada, como cobra: paseando, y cuánto más arriba enroscada.
const PASEA_COBRA := Vector2(4.6, 9.2)
const VIGILA_COBRA := 3.4
## Cuánto se aleja la cabeza, por lo menos, de donde se levanta el cuello: más cerca, el cuello se dobla feo.
const LEJOS := 8.6
const LEJOS_TOPE := 5.0
const VIGILA_ALTO := 8.8
const CABEZA_VA := 5.0
const CABEZA_TOPE := 9.0
const MIRA_VA := 3.2
## Lo más que gira la cabeza respecto de para dónde va el cuerpo.
const MIRA_TOPE := 1.15
## La lengua: cada cuánto la saca, cuánto dura y cuánto la guarda.
const LENGUA_CADA := Vector2(2.2, 5.0)
const LENGUA_DURA := 0.75
const LENGUA_ADENTRO := 1.4
## Las cintas cuelgan: peso, cuánto se frenan y cuánto vuelven a su forma. Las alas del moño y la máscara son resortes.
const PESO := 16.0
const FRENO := 2.6
const FORMA := 0.10
const RESORTE := 130.0
const RESORTE_FRENO := 9.0
const ALAS := 0.010
const ALAS_TOPE := 0.30
## Las puntas del obi desatado: dónde están atadas (en vértebras), en cuántos tramos se mueven, cuánto mide cada uno, y su tela.
const LAZO := 8.55
const TRAMOS := 14
const TRAMO := 1.15
const PUNTA_PESO := 20.0
const PUNTA_FRENO := 1.5
const PUNTA_RADIO := 0.16
## La tela no se pliega del todo: lo más cerca que quedan dos puntos salteados, en tramos.
const PUNTA_DURA := 1.55
## Lo que tarda en agarrarla y en soltarla un golpe (por segundo), y cuánto se encoge cada tramo si quedó estirada.
const PUNTA_AGARRA := 9.0
const PUNTA_SUELTA := 4.0
const PUNTA_ENCOGE := 7.0
## La tela apoyada: cuánto de lo que resbala le queda por cuadro (de 1/60), y por debajo de cuánto movimiento se queda quieta.
const TELA_ROZA := 0.55
const TELA_QUIETA := 0.35
## Las alas de la capucha (piezas_kiyohime.py): cuántos huesos lleva cada una, de dónde se abren, cuánto salen y cuánto caen para
## la panza. Donde el cuello dobla cerrado o está contra el piso se pliegan; JUNTAS: lo más que se arriman dos costillas.
const COSTILLAS := 10
const BISAGRA := 1.0
const SALE: Array[float] = [0.0, 2.17, 2.77, 2.9, 2.73, 2.37, 1.85, 1.23, 0.52, 0.0]
const CAE := 0.26
const JUNTAS := 0.55
## Si no entra abierta, se cierra entera y pareja, no costilla por costilla: cuánto puede plegarse una de más.
const PLIEGUE := 0.5
## Las que salen menos que esto (abajo, donde el cuello apoya y dobla) no cierran a las demás: se pliegan solas, hasta PUNTA.
const ANCHA := 2.0
const PUNTA := 0.15
## Qué parte del cuello tapa la capucha, en metros desde el hocico (CAPUCHA en piezas_kiyohime.py, sin los bordes).
const TAPA := Vector2(4.1, 11.8)
const PLIEGA := 14.0
const DESPLIEGA := 6.0
## Las mallas que se van con cada pieza.
const PIEZAS := {"mascara": ["antifaz", "cordon"], "obi": ["obi", "cordon_obi", "lazo"]}

var cuerpo := CuerpoSerpiente.new()
## A quién mira, en el mundo. INF: para adelante.
var mirar_a := Vector3.INF
## De 0 a 1.
var boca := 0.0
## De 0 a 1: quieta del todo, sin respirar ni sacar la lengua. Es la calma de antes de atacar.
var quietud := 0.0
## Peleando, la cabeza la lleva quien ataca: dónde va (en los ejes de este nodo) y hacia dónde mira. INF: se maneja sola.
var lleva := Vector3.INF
var lleva_mira := Vector3.BACK
## De 0 a 1: el cuello que tiembla de rabia, y el calor que avisa que lo que viene no se puede desviar.
var temblor := 0.0
var peligro := 0.0
## De 0 a 1: la capucha de cobra.
var capucha := 0.0
## Si tiene el obi desatado, con las dos puntas largas colgando.
var desatada := false
## En un golpe, quien ataca lleva cada punta (0, la izquierda; 1, la derecha) con una función que recibe de 0 (el nudo) a 1 (la
## punta) y devuelve el lugar en los ejes de este nodo. Sin función, cuelga. El peso, de 0 a 1, dice cuánto manda; se mueve solo.
var puntas: Array[Callable] = [Callable(), Callable()]
var puntas_peso := PackedFloat32Array([0.0, 0.0])
## Dónde quedó cada una, del nudo a la punta.
var puntas_en: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var azar := RandomNumberGenerator.new()

var _huesos: Skeleton3D
var _reposo: Array[Transform3D] = []   # cómo va cada vértebra respecto del punto del cuerpo que le toca
var _vertebra: PackedInt32Array = []
var _raiz: Transform3D
var _h := {}
var _tiempo := 0.0
var _enroscada := false
var _lengua := 1.5
var _altura := 3.0
var _cabeza_va := Vector3.ZERO
var _iba := Vector3.ZERO
var _iba_antes := Vector3.ZERO
var _cintas := []                      # de cada lado, dónde está y dónde estaba cada punto
var _ala := Vector2.ZERO
var _ala_va := Vector2.ZERO
var _recorrido := 0.0
var _guia := Vector2.ZERO
var _puntas_antes: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _puntas_mide := PackedFloat32Array([TRAMO, TRAMO])
var _punta_hueso := [PackedInt32Array(), PackedInt32Array()]
var _punta_reposo := [[], []]
var _ala_hueso := [PackedInt32Array(), PackedInt32Array()]
var _ala_reposo := [[], []]
var _ala_abre: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
var _abierta := 1.0                    # cuánto de la capucha entra con el cuello como está
var _piel: Mesh                       # la del cuerpo, y la misma sin lo que tapa la capucha
var _piel_abierta: Mesh
var _gordo := PackedFloat32Array()     # cuánto se hincha cada vértebra del cuello, respirando
var _capuchas: Array[MeshInstance3D] = []  # la malla y su tinta
var _pinturas: Array[ShaderMaterial] = []
var _brillo: StandardMaterial3D
var _caliente := -1.0


func _ready() -> void:
	_huesos = find_children("*", "Skeleton3D", true, false)[0]
	for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_vestir(malla)
	for i in _huesos.get_bone_count():
		_h[_huesos.get_bone_name(i)] = i
	_raiz = _huesos.get_bone_global_rest(_h["raiz"]).affine_inverse()
	for i in CuerpoSerpiente.CUANTAS:
		var b: int = _h["v%02d" % i]
		_vertebra.append(b)
		_reposo.append(Transform3D(Basis.IDENTITY, Vector3(0, 0, CuerpoSerpiente.VERTEBRA + i)) * _huesos.get_bone_global_rest(b))
	for k in 2:
		for i in TRAMOS:
			var b: int = _h["punta%02d_%s" % [i, "LR"[k]]]
			var reposo := _huesos.get_bone_global_rest(b)
			_punta_hueso[k].append(b)
			_punta_reposo[k].append(Transform3D(Basis.IDENTITY, -reposo.origin) * reposo)
		for i in COSTILLAS:
			var b: int = _h["capa%02d_%s" % [i, "LR"[k]]]
			_ala_hueso[k].append(b)
			_ala_reposo[k].append(Transform3D(Basis.IDENTITY, Vector3(0, 0, CuerpoSerpiente.VERTEBRA + i)) * _huesos.get_bone_global_rest(b))
			_ala_abre[k].append(1.0)
	_gordo.resize(COSTILLAS)
	_capuchas.assign([_malla("capucha"), _malla("capucha_tinta")])
	_piel = _malla("cuerpo").mesh
	_piel_abierta = _sin_cuello(_piel)
	_mostrar("capucha", false)
	_mostrar("puntas", false)
	enroscada(Vector2.ZERO)


func _malla(cual: String) -> MeshInstance3D:
	return find_child(cual, true, false)


func _mostrar(cual: String, se_ve: bool) -> void:
	_malla(cual).visible = se_ve
	_malla(cual + "_tinta").visible = se_ve


## La capucha tapa el cuello por todos lados: lo de abajo no va, porque a medio abrir asomaría por el medio.
func _sin_cuello(entera: Mesh) -> ArrayMesh:
	var datos := entera.surface_get_arrays(0)
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var van := PackedInt32Array()
	var todos: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	for t in range(0, todos.size(), 3):
		var m := -puntos[todos[t]].z
		if m < TAPA.x or m > TAPA.y:
			van.append_array(todos.slice(t, t + 3))
	datos[Mesh.ARRAY_INDEX] = van
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	malla.surface_set_material(0, entera.surface_get_material(0))
	return malla


## Se queda sin la "mascara" (con su cordón) o sin el "obi", que se desata y deja las dos puntas colgando.
func soltar(pieza: String) -> void:
	for n: String in PIEZAS[pieza]:
		_mostrar(n, false)
	if pieza == "mascara":
		cuerpo.con_mascara = false
	if pieza == "obi":
		desatada = true
		_mostrar("puntas", true)
		_descolgar_puntas()


## Una copia suelta de esa malla ("antifaz" es la máscara), centrada en su nodo, para que caiga al piso.
func pedazo(cual: String) -> Node3D:
	var de := _malla(cual)
	var suelta := Node3D.new()
	var malla := MeshInstance3D.new()
	malla.name = cual
	malla.mesh = de.mesh
	malla.material_override = de.material_override
	malla.position = -de.mesh.get_aabb().get_center()
	suelta.add_child(malla)
	EstiloComic.agregar_tinta_animada(malla, TINTA, 14.0)
	(suelta.get_child(1) as Node3D).position = malla.position
	return suelta



func _vestir(malla: MeshInstance3D) -> void:
	var original := malla.mesh.surface_get_material(0) as BaseMaterial3D
	malla.extra_cull_margin = 80.0  # la malla está estirada, y el cuerpo puede estar en cualquier lado
	if malla.name == "ojos":
		var brillo := StandardMaterial3D.new()
		brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		brillo.albedo_texture = original.albedo_texture
		brillo.albedo_color = OJOS
		malla.material_override = brillo
		_brillo = brillo
	else:
		malla.material_override = EstiloComic.pintura(original.albedo_texture)
		_pinturas.append(malla.material_override)
	if malla.name == "cara":
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED  # que no entre luz por la raya de la boca
	EstiloComic.agregar_tinta_animada(malla, TINTA, 14.0)


## La pone de golpe enroscada, mirando hacia ese ángulo.
func enroscada(centro: Vector2, frente := PI / 2) -> void:
	_enroscada = true
	cuerpo.tesoro = centro
	cuerpo.enroscada(centro, frente - 2.3)
	_acomodar_ya(Vector3(cos(frente), 0, sin(frente)))


## La pone de golpe estirada.
func estirada(donde: Vector2, hacia: Vector2) -> void:
	_enroscada = false
	cuerpo.estirar(donde, hacia)
	_acomodar_ya(Vector3(hacia.x, 0, hacia.y).normalized())


## La pone de golpe a lo largo de un camino.
func tendida(ruta: Curve2D, hasta: float) -> void:
	_enroscada = false
	cuerpo.ondula = 0.0
	cuerpo.tender(ruta, hasta)
	_acomodar_ya(Vector3(cuerpo.rumbo.x, 0, cuerpo.rumbo.y))


func _acomodar_ya(mira: Vector3) -> void:
	cuerpo.cabeza_mira = mira
	cuerpo.acomodar(0.0)
	_altura = cuerpo.vertebras[CuerpoSerpiente.AIRE].origin.y
	cuerpo.cabeza_en = _lugar_cabeza()
	_cabeza_va = Vector3.ZERO
	cuerpo.acomodar(0.0)
	_iba = Vector3.ZERO
	_iba_antes = cuerpo.vertebras[0].origin
	_cintas.clear()
	if desatada:
		_descolgar_puntas()
	_guia = cuerpo.guia
	posar(0.0)


## Se desliza hacia un punto del piso.
func deslizar(delta: float, destino: Vector2, rapidez: float) -> void:
	_enroscada = false
	cuerpo.ondula = move_toward(cuerpo.ondula, 1.0, delta * 0.35)
	cuerpo.avanzar(delta, destino, rapidez)


## Se enrosca alrededor de un punto. Devuelve si todavía le falta.
func enroscar(delta: float, centro: Vector2, rapidez: float) -> bool:
	cuerpo.tesoro = centro
	cuerpo.ondula = move_toward(cuerpo.ondula, 0.0, delta * 0.35)
	_enroscada = cuerpo.enroscado > PI * 4.0
	return cuerpo.enroscar(delta, centro, rapidez)


## Dónde quiere tener la cabeza: adelante y en alto; enroscada, asomada por encima de su tesoro.
func _lugar_cabeza() -> Vector3:
	var frente := Vector3(cuerpo.cabeza_mira.x, 0, cuerpo.cabeza_mira.z).normalized()
	if _enroscada:
		var lugar := Vector3(cuerpo.tesoro.x, maxf(_altura + VIGILA.y, VIGILA_ALTO) + VIGILA_COBRA * capucha, cuerpo.tesoro.y) + frente * (VIGILA.x - CuerpoSerpiente.CABEZA)
		var d := lugar - cuerpo.vertebras[CuerpoSerpiente.AIRE].origin
		var por := d.dot(frente)
		return lugar + frente * clampf(-por + sqrt(maxf(por * por - d.length_squared() + LEJOS * LEJOS, 0.0)), 0.0, LEJOS_TOPE)
	var va := Vector3(cuerpo.rumbo.x, 0, cuerpo.rumbo.y)
	var pasea := PASEA.lerp(PASEA_COBRA, capucha)
	return Vector3(cuerpo.guia.x, _altura - 1.0 + pasea.y, cuerpo.guia.y) + (va * 2.0 + frente).normalized() * pasea.x


func _hacia_donde() -> Vector3:
	var va := Vector3(cuerpo.rumbo.x, 0, cuerpo.rumbo.y)
	var quiere := Vector3(va.x, -0.10, va.z)
	if _enroscada:
		quiere = Vector3(cuerpo.cabeza_mira.x, -0.10, cuerpo.cabeza_mira.z)
	if mirar_a != Vector3.INF:
		quiere = (to_local(mirar_a) + Vector3.UP - cuerpo.cabeza.origin)
		if _enroscada:
			quiere = to_local(mirar_a) + Vector3.UP - Vector3(cuerpo.tesoro.x, cuerpo.cabeza.origin.y, cuerpo.tesoro.y)
	var plano := Vector3(quiere.x, 0, quiere.z)
	var baja := clampf(atan2(quiere.y, maxf(plano.length(), 0.01)), -0.55, 0.45)
	if not _enroscada:
		var a := va.signed_angle_to(plano, Vector3.UP) if plano.length() > 0.01 else 0.0
		plano = va.rotated(Vector3.UP, clampf(a, -MIRA_TOPE, MIRA_TOPE))
	return plano.normalized() * cos(baja) + Vector3.UP * sin(baja)


## Un paso entero: va después de deslizar o enroscar.
func posar(delta: float) -> void:
	_tiempo += delta
	if delta > 0.0:
		var sigue := 1.0 - exp(-MIRA_VA * delta)
		var quiere := _hacia_donde()
		if lleva.is_finite():
			quiere = cuerpo.cabeza_mira
		if cuerpo.cabeza_mira.dot(quiere) < -0.98:  # justo atrás: que elija un lado
			quiere = quiere.rotated(Vector3.UP, 0.3)
		cuerpo.cabeza_mira = cuerpo.cabeza_mira.slerp(quiere, sigue).normalized()
		_altura = lerpf(_altura, cuerpo.vertebras[CuerpoSerpiente.AIRE].origin.y, 1.0 - exp(-4.0 * delta))
		if not _enroscada:  # va con el cuerpo; lo que llega tarde es lo demás
			cuerpo.cabeza_en += Vector3(cuerpo.guia.x - _guia.x, 0, cuerpo.guia.y - _guia.y)
		_guia = cuerpo.guia
		if lleva.is_finite():
			cuerpo.cabeza_mira = lleva_mira.normalized()
			cuerpo.cabeza_en = lleva + Vector3(sin(_tiempo * 61.0), sin(_tiempo * 47.0), sin(_tiempo * 53.0)) * 0.16 * temblor
			_cabeza_va = Vector3.ZERO
	if delta > 0.0 and not lleva.is_finite():
		var falta := _lugar_cabeza() + Vector3.UP * 0.10 * sin(_tiempo * 1.1) * (1.0 - quietud) - cuerpo.cabeza_en
		_cabeza_va += (falta * CABEZA_VA * CABEZA_VA - _cabeza_va * CABEZA_VA * 2.0) * delta
		_cabeza_va = _cabeza_va.limit_length(CABEZA_TOPE)
		cuerpo.cabeza_en += _cabeza_va * delta
	cuerpo.arquea = move_toward(cuerpo.arquea, 0.45 if _enroscada else 0.1, delta * 0.2)
	cuerpo.capucha = clampf(capucha, 0.0, 1.0)
	cuerpo.mandibula = ABRE * boca
	cuerpo.acomodar(delta)
	var va := cuerpo.recorrido - _recorrido
	_recorrido = cuerpo.recorrido
	var empuja := EMPUJA * clampf(va / maxf(delta, 0.0001) / 5.0, 0.0, 1.0)
	for i in CuerpoSerpiente.CUANTAS:
		var x := cuerpo.vertebras[i]
		var gordo := 1.0 + RESPIRA * (1.0 - quietud) * sin(_tiempo * RESPIRA_RITMO - i * 0.09) * smoothstep(3.0, 14.0, i) + empuja * sin(cuerpo.recorrido * 1.4 + i * 1.1)
		x.basis = x.basis.scaled_local(Vector3(gordo, gordo, 1.0))
		if i < COSTILLAS:
			_gordo[i] = gordo
		_huesos.set_bone_pose(_vertebra[i], _raiz * x * _reposo[i])
	_huesos.set_bone_pose(_h["cabeza"], _raiz * cuerpo.cabeza * Transform3D(Basis.IDENTITY, Vector3(0, 0, CuerpoSerpiente.CABEZA)) * _huesos.get_bone_global_rest(_h["cabeza"]))
	_mover_boca(delta)
	if desatada:
		for k in 2:
			_mover_punta(k, delta)
	else:
		_colgar(delta)
	if (capucha > 0.0) != _capuchas[0].visible:
		_mostrar("capucha", capucha > 0.0)
		for n: String in ["cuerpo", "cuerpo_tinta"]:
			_malla(n).mesh = _piel_abierta if capucha > 0.0 else _piel
	if capucha > 0.0:
		_plegar_capucha(delta)
	for malla in _capuchas:
		malla.set_blend_shape_value(0, capucha * _abierta)
	if peligro != _caliente:
		_caliente = peligro
		for p in _pinturas:
			p.set_shader_parameter("color", Color.WHITE.lerp(CALIENTE, peligro))
		_brillo.albedo_color = OJOS.lerp(OJOS_PELIGRO, peligro)


## Gira un hueso en los ejes del modelo estirado, y lo corre.
func _torcer(nombre: String, gira: Quaternion, corre := Vector3.ZERO) -> void:
	var b: int = _h[nombre]
	var ejes := _huesos.get_bone_global_rest(b).basis.orthonormalized()
	var de := _huesos.get_bone_rest(b)
	var padre := _huesos.get_bone_global_rest(_huesos.get_bone_parent(b)).basis.orthonormalized()
	_huesos.set_bone_pose(b, Transform3D(de.basis * (ejes.inverse() * Basis(gira) * ejes), de.origin + padre.inverse() * corre))


func _mover_boca(delta: float) -> void:
	_lengua -= delta * (1.0 - quietud)
	if _lengua < -LENGUA_DURA:
		_lengua = azar.randf_range(LENGUA_CADA.x, LENGUA_CADA.y)
	var sale := sin(clampf(-_lengua / LENGUA_DURA, 0.0, 1.0) * PI) if _lengua < 0.0 else 0.0
	sale = smoothstep(0.0, 0.7, sale)
	sale *= smoothstep(0.2, 0.8, (cuerpo.cabeza * Vector3(0, -0.3, 4.6)).y)  # contra el piso no la saca
	var bate := sin(_tiempo * 26.0) * 0.38 * sale
	_torcer("mandibula", Quaternion(Vector3.RIGHT, ABRE * boca + 0.035 * sale))
	_torcer("lengua1", Quaternion(Vector3.RIGHT, 0.5 * boca), Vector3(0, -0.25 * boca, -LENGUA_ADENTRO * (1.0 - sale) * (1.0 - 0.15 * boca)))
	_torcer("lengua2", Quaternion(Vector3.RIGHT, bate * 0.6 - 0.35 * boca))
	_torcer("lengua3", Quaternion(Vector3.RIGHT, bate - 0.3 * boca))


## El moño, las cintas y la máscara llegan tarde a todo.
func _colgar(delta: float) -> void:
	var atada := cuerpo.vertebras[2]
	if delta > 0.0:
		var va := (atada.origin - _iba_antes) / delta
		var tiron := atada.basis.inverse() * ((va - _iba) / delta).limit_length(60.0)
		_iba = va
		_ala_va += (Vector2(-tiron.y, -tiron.z) * ALAS * RESORTE - _ala * RESORTE - _ala_va * RESORTE_FRENO) * delta
		_ala = (_ala + _ala_va * delta).limit_length(ALAS_TOPE)
	_iba_antes = atada.origin
	var late := 0.03 * sin(_tiempo * RESPIRA_RITMO) * (1.0 - quietud)
	for s: float in [1.0, -1.0]:
		var l := "L" if s > 0.0 else "R"
		var gira := Quaternion(Vector3.BACK, s * (_ala.x + late)) * Quaternion(Vector3.UP, -s * _ala.y)
		_torcer("ala1_" + l, Quaternion.IDENTITY.slerp(gira, 0.6))
		_torcer("ala2_" + l, gira)
	_torcer("mascara", Quaternion(Vector3.BACK, clampf(-_ala.x * 0.4, 0.0, 0.10)) * Quaternion(Vector3.UP, clampf(-_ala.y * 0.4, 0.0, 0.10)))
	for k in 2:
		_colgar_cinta(k, delta)


## La tela no se mete en la campana: resbala por el costado, o se apoya arriba si le queda más cerca.
func _fuera_de_la_campana(x: Vector3) -> Vector3:
	if cuerpo.tesoro == Vector2.INF:
		return x
	var d := Vector2(x.x, x.z) - cuerpo.tesoro
	var falta := CampanaKiyohime.RADIO + 0.25 - d.length()
	var sube := CampanaKiyohime.ALTO + 0.2 - x.y
	if falta <= 0.0 or sube <= 0.0:
		return x
	if sube < falta:
		return x + Vector3.UP * sube
	d = d.normalized() * falta
	return x + Vector3(d.x, 0, d.y)


func _colgar_cinta(k: int, delta: float) -> void:
	var l := "LR"[k]
	var nudo := _huesos.get_bone_global_pose(_h["nudo"]) * _huesos.get_bone_global_rest(_h["nudo"]).affine_inverse()
	var quieto: Array[Vector3] = []       # dónde estaría cada punto si la tela fuera dura
	for i in 3:
		quieto.append(nudo * _huesos.get_bone_global_rest(_h["cinta%d_%s" % [i + 1, l]]).origin)
	quieto.append(quieto[2] + (quieto[2] - quieto[1]))
	if _cintas.size() <= k:
		_cintas.append([quieto.duplicate(), quieto.duplicate()])
	var p: Array = _cintas[k][0]
	var antes: Array = _cintas[k][1]
	for i in range(1, 4):  # la forma tampoco se mete en el cuello: si no, tira para adentro y la tela tiembla
		quieto[i] = _fuera_de_todo(quieto[i], range(0, CuerpoSerpiente.AIRE + 6), 1.12, 0.28)
	p[0] = quieto[0]
	for i in range(1, 4):
		var va: Vector3 = (p[i] - antes[i]) * exp(-FRENO * delta) + Vector3.DOWN * PESO * delta * delta
		antes[i] = p[i]
		p[i] = (p[i] + va).lerp(quieto[i], 1.0 - exp(-FORMA * 60.0 * delta))
	var toca := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for vez in 4:
		for i in range(1, 4):
			var x: Vector3 = p[i - 1] + (p[i] - p[i - 1]).normalized() * quieto[i].distance_to(quieto[i - 1])
			p[i] = _fuera_de_todo(x, range(0, CuerpoSerpiente.AIRE + 6), 1.12, 0.28)
			toca[i] += p[i] - x
	for i in range(1, 4):
		antes[i] = _al_rozar(p[i], antes[i], toca[i], delta)
	var lleva := nudo.basis.orthonormalized()
	var padre := _huesos.get_bone_global_pose(_h["nudo"])
	for i in 3:
		var b: int = _h["cinta%d_%s" % [i + 1, l]]
		var reposo := _huesos.get_bone_global_rest(b)
		var hueso := Transform3D(Basis(Quaternion((lleva * reposo.basis.y).normalized(), (p[i + 1] - p[i]).normalized())) * lleva * reposo.basis, p[i])
		_huesos.set_bone_pose(b, padre.affine_inverse() * hueso)
		padre = hueso


## Afuera del cuerpo (que entre vértebra y vértebra es liso), de la campana y del piso.
func _fuera_de_todo(x: Vector3, cuales: Variant, gordo: float, aire: float, piso := 0.15) -> Vector3:
	for j: int in cuales:
		var v := cuerpo.vertebras[j]
		var d := x - v.origin
		var junto := cuerpo.radios[j] * gordo + aire
		d -= v.basis.z * clampf(d.dot(v.basis.z), -0.5, 0.5)
		if d.length_squared() < junto * junto:
			x += d.normalized() * (junto - d.length())
	x = _fuera_de_la_campana(x)
	x.y = maxf(x.y, piso)
	return x


## Dónde hacer de cuenta que estaba un punto de la tela que tocó algo: no rebota, resbala frenándose y al final se queda quieto.
func _al_rozar(x: Vector3, antes: Vector3, toca: Vector3, delta: float) -> Vector3:
	if toca.length_squared() < 0.0000001:
		return antes
	var va := x - antes
	var n := toca.normalized()
	va -= n * va.dot(n)
	va *= pow(TELA_ROZA, delta * 60.0)
	return x if va.length() < TELA_QUIETA * delta else x - va


## De dónde sale una punta: arriba del nudo, apenas al costado.
func nace_punta(k: int) -> Vector3:
	var i := int(LAZO)
	var x := cuerpo.vertebras[i].interpolate_with(cuerpo.vertebras[i + 1], LAZO - i)
	return x * Vector3(0.35 if k == 0 else -0.35, cuerpo.radios[i] + 0.10, 0.0)


func _descolgar_puntas() -> void:
	for k in 2:
		var de := nace_punta(k)
		var lado := cuerpo.vertebras[int(LAZO)].basis.x * (1.0 if k == 0 else -1.0)
		puntas_en[k].resize(TRAMOS + 1)
		for i in TRAMOS + 1:
			var x := de + (lado * i + Vector3.DOWN * maxf(i - 2.0, 0.0)) * TRAMO * 0.7
			puntas_en[k][i] = Vector3(x.x, maxf(x.y, PUNTA_RADIO), x.z)
		_puntas_antes[k] = puntas_en[k].duplicate()
		_puntas_mide[k] = TRAMO


## Cuelga como tela y se apoya en el cuerpo y en el piso, salvo lo que mande el golpe.
func _mover_punta(k: int, delta: float) -> void:
	var p := puntas_en[k]
	var antes := _puntas_antes[k]
	var manda := puntas[k].is_valid()
	puntas_peso[k] = move_toward(puntas_peso[k], 1.0 if manda else 0.0, delta * (PUNTA_AGARRA if manda else PUNTA_SUELTA))
	_puntas_mide[k] = move_toward(_puntas_mide[k], TRAMO, PUNTA_ENCOGE * delta)
	var mide := _puntas_mide[k]
	var atada := cuerpo.vertebras[int(LAZO)].basis
	var sale := (atada.x * (1.0 if k == 0 else -1.0) + atada.y * 0.5).normalized()
	p[0] = nace_punta(k)
	var frena := exp(-PUNTA_FRENO * delta)
	for i in range(1, TRAMOS + 1):
		var va := (p[i] - antes[i]).limit_length(1.2) * frena + Vector3.DOWN * PUNTA_PESO * delta * delta
		antes[i] = p[i]
		p[i] += va
	p[1] = p[1].lerp(p[0] + sale * mide, 0.5)
	var cerca := []  # de cada punto, las vértebras que puede llegar a tocar
	var toca := PackedVector3Array()
	toca.resize(TRAMOS + 1)
	for i in TRAMOS + 1:
		var suyas := PackedInt32Array()
		for j in CuerpoSerpiente.CUANTAS:
			var llega := cuerpo.radios[j] + PUNTA_RADIO + 1.2
			if p[i].distance_squared_to(cuerpo.vertebras[j].origin) < llega * llega:
				suyas.append(j)
		cerca.append(suyas)
	for vez in 5:
		for i in range(1, TRAMOS + 1):
			var d := p[i] - p[i - 1]
			var sobra := d * (1.0 - mide / maxf(d.length(), 0.001))
			if i == 1 or vez == 4:  # la última pasada va del nudo a la punta: que no se despegue
				p[i] -= sobra
			else:
				p[i] -= sobra * 0.5
				p[i - 1] += sobra * 0.5
				d = p[i] - p[i - 2]
				if d.length() < mide * PUNTA_DURA:
					p[i] += d.normalized() * (mide * PUNTA_DURA - d.length()) * 0.6
			var x := _fuera_de_todo(p[i], cerca[i], 1.0, PUNTA_RADIO + 0.12, PUNTA_RADIO)
			toca[i] += x - p[i]
			p[i] = p[i - 1] + (x - p[i - 1]).limit_length(mide * 1.06) if vez == 4 else x
	for i in range(1, TRAMOS + 1):
		antes[i] = _al_rozar(p[i], antes[i], toca[i], delta)
	if manda:
		var largo := 0.0
		for i in range(1, TRAMOS + 1):
			p[i] = p[i].lerp(puntas[k].call(float(i) / TRAMOS), puntas_peso[k])
			largo += p[i].distance_to(p[i - 1])
		_puntas_mide[k] = maxf(largo / TRAMOS, TRAMO)
	puntas_en[k] = p
	_puntas_antes[k] = antes
	_vestir_punta(k)


func _vestir_punta(k: int) -> void:
	var p := puntas_en[k]
	var lado := 1.0 if k == 0 else -1.0
	var ancho := cuerpo.vertebras[int(LAZO)].basis.z
	var venia := cuerpo.vertebras[int(LAZO)].basis.x * lado
	for i in TRAMOS:
		var va := p[i + 1] - p[i]
		var hacia := va.normalized()
		if venia.dot(hacia) > -0.999:
			ancho = Quaternion(venia, hacia) * ancho
		venia = hacia
		ancho = (ancho - hacia * ancho.dot(hacia)).normalized()
		var x := hacia * lado
		var gira := ancho.rotated(hacia, 0.35 * sin(_tiempo * 1.3 + i * 0.7) * (1.0 - quietud) * minf(i / 4.0, 1.0))
		_huesos.set_bone_pose(_punta_hueso[k][i], _raiz * Transform3D(Basis(x * va.length() / TRAMO, gira.cross(x), gira), p[i]) * _punta_reposo[k][i])


## Cada ala se cierra lo que haga falta para que sus costillas no se crucen ni se metan en el piso, y vuelve a abrirse sola.
func _plegar_capucha(delta: float) -> void:
	var cabe: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	var entera := 1.0
	for k in 2:
		var lado := 1.0 if k == 0 else -1.0
		for i in COSTILLAS:
			var x := cuerpo.vertebras[i]
			var antes := cuerpo.cabeza if i == 0 else cuerpo.vertebras[i - 1]
			var despues := cuerpo.vertebras[i + 1]
			var dobla := (antes.basis.z - despues.basis.z) / maxf(antes.origin.distance_to(despues.origin), 0.5)
			var al_lado := dobla.dot(x.basis.x) * lado
			var cae := (BISAGRA + SALE[i]) * CAE
			var entra := 1.0
			var cierra := al_lado * SALE[i] - dobla.dot(x.basis.y) * cae
			if cierra > 0.0:
				entra = minf(entra, (1.0 - JUNTAS - al_lado * BISAGRA) / cierra)
			var baja := x.basis.y.y * cae - x.basis.x.y * lado * SALE[i]
			if baja > 0.0:
				entra = minf(entra, (x.origin.y + x.basis.x.y * lado * BISAGRA - 0.12) / baja)
			cabe[k].append(clampf(entra, 0.0, 1.0))
			if SALE[i] > ANCHA:
				entera = minf(entera, cabe[k][i] / PLIEGUE)
	_abierta = lerpf(_abierta, entera, 1.0 - exp(-(PLIEGA if entera < _abierta else DESPLIEGA) * delta)) if delta > 0.0 else entera
	for k in 2:
		var lado := 1.0 if k == 0 else -1.0
		var abre := _ala_abre[k]
		for i in COSTILLAS:
			var queda := clampf(cabe[k][i] / maxf(_abierta, 0.05), PLIEGUE if SALE[i] > ANCHA else PUNTA, 1.0)
			abre[i] = lerpf(abre[i], queda, 1.0 - exp(-(PLIEGA if queda < abre[i] else DESPLIEGA) * delta)) if delta > 0.0 else queda
		for i in COSTILLAS:
			var s := lerpf(1.0, (abre[maxi(i - 1, 0)] + abre[i] * 2.0 + abre[mini(i + 1, COSTILLAS - 1)]) / 4.0, clampf(capucha, 0.0, 1.0))
			var pliega := Transform3D(Basis.from_scale(Vector3(s, s, 1.0) * Vector3(_gordo[i], _gordo[i], 1.0)), Vector3(BISAGRA * lado * (1.0 - s) * _gordo[i], 0, 0))
			_huesos.set_bone_pose(_ala_hueso[k][i], _raiz * cuerpo.vertebras[i] * pliega * _ala_reposo[k][i])
		_ala_abre[k] = abre


## Saca la lengua ahora.
func oler() -> void:
	_lengua = 0.0


## Cuánto le brillan los ojos, de 0 a 1.
func ojos(cuanto: float) -> void:
	_brillo.albedo_color = OJOS_MUERTOS.lerp(OJOS, cuanto)


## Se le apagan los ojos en este tiempo.
func apagar_ojos(dura: float) -> void:
	create_tween().tween_property(_brillo, "albedo_color", OJOS_MUERTOS, dura)
