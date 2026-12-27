class_name ModeloKiyohime
extends Node3D
## Lo que se ve de Kiyohime, fase 1: viste kiyohime.glb al estilo del juego, le pone el esqueleto donde dice CuerpoSerpiente, y
## le suma la respiración, la lengua, la boca, el moño, las cintas y la máscara. No sabe nada de pelear.
## El modelo se hace en jefes/serpiente/fuentes.

const TINTA := 2.4
const OJOS := Color(1.15, 1.0, 0.85)
const OJOS_PELIGRO := Color(2.2, 0.25, 0.15)
const CALIENTE := Color(1.0, 0.34, 0.24)
## Respira hondo y lento, y la respiración viaja por el cuerpo.
const RESPIRA := 0.022
const RESPIRA_RITMO := 1.5
## Al avanzar, los músculos empujan: una onda que va de la cabeza a la cola.
const EMPUJA := 0.030
const CAPUCHA := 1.9
## Hasta dónde abre la boca, en radianes.
const ABRE := 1.05
## La cabeza: cuánto se adelanta y a qué altura va, paseando y enroscada; y qué tan rápido llega.
const PASEA := Vector2(10.2, 2.9)
const VIGILA := Vector2(5.3, 3.0)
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
## De 0 a 1: la capucha de cobra, que es el cuello ensanchado. Hasta que tenga la suya en el modelo.
var capucha := 0.0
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
	enroscada(Vector2.ZERO)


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
		var lugar := Vector3(cuerpo.tesoro.x, maxf(_altura + VIGILA.y, VIGILA_ALTO), cuerpo.tesoro.y) + frente * (VIGILA.x - CuerpoSerpiente.CABEZA)
		var d := lugar - cuerpo.vertebras[CuerpoSerpiente.AIRE].origin
		var por := d.dot(frente)
		return lugar + frente * clampf(-por + sqrt(maxf(por * por - d.length_squared() + LEJOS * LEJOS, 0.0)), 0.0, LEJOS_TOPE)
	var va := Vector3(cuerpo.rumbo.x, 0, cuerpo.rumbo.y)
	return Vector3(cuerpo.guia.x, _altura - 1.0 + PASEA.y, cuerpo.guia.y) + (va * 2.0 + frente).normalized() * PASEA.x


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
	cuerpo.acomodar(delta)
	var va := cuerpo.recorrido - _recorrido
	_recorrido = cuerpo.recorrido
	var empuja := EMPUJA * clampf(va / maxf(delta, 0.0001) / 5.0, 0.0, 1.0)
	for i in CuerpoSerpiente.CUANTAS:
		var x := cuerpo.vertebras[i]
		var gordo := 1.0 + RESPIRA * (1.0 - quietud) * sin(_tiempo * RESPIRA_RITMO - i * 0.09) * smoothstep(3.0, 14.0, i) + empuja * sin(cuerpo.recorrido * 1.4 + i * 1.1)
		var abre := capucha * smoothstep(0.0, 2.5, i) * smoothstep(9.0, 5.0, i)
		x.basis = x.basis.scaled_local(Vector3(gordo * (1.0 + CAPUCHA * abre), gordo * (1.0 - 0.30 * abre), 1.0))
		_huesos.set_bone_pose(_vertebra[i], _raiz * x * _reposo[i])
	_huesos.set_bone_pose(_h["cabeza"], _raiz * cuerpo.cabeza * Transform3D(Basis.IDENTITY, Vector3(0, 0, CuerpoSerpiente.CABEZA)) * _huesos.get_bone_global_rest(_h["cabeza"]))
	_mover_boca(delta)
	_colgar(delta)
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
	p[0] = quieto[0]
	for i in range(1, 4):
		var va: Vector3 = (p[i] - antes[i]) * exp(-FRENO * delta) + Vector3.DOWN * PESO * delta * delta
		antes[i] = p[i]
		p[i] = (p[i] + va).lerp(quieto[i], 1.0 - exp(-FORMA * 60.0 * delta))
	for vez in 4:
		for i in range(1, 4):
			for j in range(0, CuerpoSerpiente.AIRE + 6):  # no se mete en el cuello
				var x := cuerpo.vertebras[j]
				var d: Vector3 = p[i] - x.origin
				d -= x.basis.z * clampf(d.dot(x.basis.z), -0.5, 0.5)
				var junto := cuerpo.radios[j] * 1.12 + 0.28
				if d.length() < junto:
					p[i] += d.normalized() * (junto - d.length())
			p[i] = _fuera_de_la_campana(p[i])
			p[i].y = maxf(p[i].y, 0.15)
			p[i] = p[i - 1] + (p[i] - p[i - 1]).normalized() * quieto[i].distance_to(quieto[i - 1])
	var lleva := nudo.basis.orthonormalized()
	var padre := _huesos.get_bone_global_pose(_h["nudo"])
	for i in 3:
		var b: int = _h["cinta%d_%s" % [i + 1, l]]
		var reposo := _huesos.get_bone_global_rest(b)
		var hueso := Transform3D(Basis(Quaternion((lleva * reposo.basis.y).normalized(), (p[i + 1] - p[i]).normalized())) * lleva * reposo.basis, p[i])
		_huesos.set_bone_pose(b, padre.affine_inverse() * hueso)
		padre = hueso


## Se le apagan los ojos en este tiempo.
func apagar_ojos(dura: float) -> void:
	create_tween().tween_property(_brillo, "albedo_color", Color(0.10, 0.09, 0.09), dura)


## Deja de mostrar esas mallas (antifaz, cordon, obi).
func esconder(cuales: Array) -> void:
	for n: String in cuales:
		(find_child(n, true, false) as Node3D).hide()


## La misma pieza, suelta y centrada en su nodo, para que caiga.
func pedazo(cual: String) -> MeshInstance3D:
	var de := find_child(cual, true, false) as MeshInstance3D
	var suelta := MeshInstance3D.new()
	var malla := MeshInstance3D.new()
	malla.mesh = de.mesh
	malla.material_override = de.material_override
	malla.position = -de.mesh.get_aabb().get_center()
	suelta.add_child(malla)
	return suelta
