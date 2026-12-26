class_name MuerteMantis
extends Node3D
## Cómo muere la mantis: con honor, pero se muere. El último golpe la dobla y cae sobre las patas de adelante. Prueba
## levantarse, no puede, y se le rompe una de las hoces. La araña se le acerca. Ella levanta la cabeza, le hace la
## reverencia que le sale, le apoya la otra hoz en el hombro y la hoz se deshace en luz, que se le mete a la araña. Con la
## hoz se le van los ojos, y después el cuerpo: se desploma de costado, pierde el color y le caen hojas de bambú encima.
## Sin hoces (murió en la primera fase) pasa de la reverencia a desplomarse.
##
## El cuerpo no sigue una animación grabada: cada momento dice cómo tendría que estar (POSES) y un resorte lo lleva hasta
## ahí con su peso, así cae rápido, rebota y se levanta despacio.

## Los primeros momentos, en segundos desde el golpe. Después espera a la araña, a lo sumo hasta LLEGA_MAX.
const CAE := 0.32
const PRUEBA := 2.0
const NO_PUEDE := 3.5
const LLEGA := 4.9
const LLEGA_MAX := 8.0
## Los que siguen, desde que la tiene enfrente.
const SALUDA := 1.2
const APOYA := Vector2(2.7, 3.9)
const DESHACE := Vector2(4.1, 5.8)
const SE_APAGA := 4.9
const DESPLOMA := 6.5
const HOJAS := 6.0
const PALIDECE := Vector2(6.8, 9.2)
const LISTA := 9.4
## Sin hoces, de la reverencia pasa derecho a apagarse: todo eso se adelanta.
const SIN_HOCES := 2.1

## Cómo está el cuerpo en cada momento: cuánto se hunde la cadera y cuánto se dobla cada parte (cabeceo, vuelta, ladeo).
## "fuerza" es qué tan rápido va hasta ahí, y "frena" cuánto rebota: 1 nada, menos rebota más.
const POSES := {
	"golpe": {"fuerza": 17.0, "frena": 0.7, "hunde": -0.06, "cadera": Vector3(-0.12, 0, 0), "pecho": Vector3(-0.5, 0, 0.12), "cabeza": Vector3(-0.55, 0, 0.2)},
	"cae": {"fuerza": 8.5, "frena": 0.42, "hunde": 0.56, "cadera": Vector3(0.12, 0, -0.08), "pecho": Vector3(0.62, 0, -0.12), "cuello": Vector3(0.25, 0, 0), "cabeza": Vector3(0.45, 0, -0.12), "abdomen_1": Vector3(0.25, 0, 0)},
	"prueba": {"fuerza": 2.6, "frena": 0.9, "hunde": 0.20, "cadera": Vector3(0.05, 0, 0.10), "pecho": Vector3(0.30, 0, 0.16), "cuello": Vector3(0.05, 0, 0), "cabeza": Vector3(0.0, 0, 0.1), "abdomen_1": Vector3(0.1, 0, 0)},
	"no_puede": {"fuerza": 9.5, "frena": 0.42, "hunde": 0.66, "cadera": Vector3(0.15, 0, -0.16), "pecho": Vector3(0.68, 0, -0.18), "cuello": Vector3(0.3, 0, 0), "cabeza": Vector3(0.55, 0, -0.2), "abdomen_1": Vector3(0.38, 0, 0)},
	"mira": {"fuerza": 2.4, "frena": 0.9, "hunde": 0.60, "cadera": Vector3(0.05, 0, -0.10), "pecho": Vector3(0.22, 0, -0.10), "cuello": Vector3(-0.05, 0, 0), "cabeza": Vector3(-0.15, 0, -0.08), "abdomen_1": Vector3(0.38, 0, 0)},
	"saluda": {"fuerza": 3.0, "frena": 0.85, "hunde": 0.64, "cadera": Vector3(0.12, 0, -0.10), "pecho": Vector3(0.72, 0, -0.08), "cuello": Vector3(0.25, 0, 0), "cabeza": Vector3(0.5, 0, 0), "abdomen_1": Vector3(0.38, 0, 0)},
	"apoya": {"fuerza": 2.3, "frena": 0.9, "hunde": 0.62, "cadera": Vector3(0.05, 0, -0.12), "pecho": Vector3(0.34, 0, -0.14), "cuello": Vector3(0.05, 0, 0), "cabeza": Vector3(0.0, 0, -0.12), "abdomen_1": Vector3(0.38, 0, 0)},
	"se_apaga": {"fuerza": 1.7, "frena": 1.0, "hunde": 0.70, "cadera": Vector3(0.1, 0, -0.18), "pecho": Vector3(0.55, 0, -0.28), "cuello": Vector3(0.25, 0, -0.1), "cabeza": Vector3(0.55, 0, -0.3), "abdomen_1": Vector3(0.4, 0, 0), "antena1_L": Vector3(0.5, 0, 0), "antena1_R": Vector3(0.5, 0, 0)},
	"desploma": {"fuerza": 5.0, "frena": 0.5, "hunde": 0.84, "cadera": Vector3(0.1, 0, -0.45), "pecho": Vector3(0.5, 0, -0.5), "cuello": Vector3(0.1, 0, -0.2), "cabeza": Vector3(0.1, 0, -0.4), "abdomen_1": Vector3(0.3, 0, 0.2), "antena1_L": Vector3(0.3, 0, 0), "antena1_R": Vector3(0.3, 0, 0), "bufanda1": Vector3(-0.9, 0, 0), "cola1": Vector3(-1.0, 0, 0)},
}
const PARTES: Array[String] = ["cadera", "pecho", "cuello", "cabeza", "abdomen_1", "antena1_L", "antena1_R", "bufanda1", "cola1"]

## A qué distancia para la araña, y desde qué distancia viene corriendo.
const FRENTE_A := 5.2
const CORRE_DESDE := 9.0
const GIRA := 1.6
const ALTO := 1.5
const LEJOS := 9.5
## El hombro de la araña, respecto de ella y mirándola de frente.
const HOMBRO := Vector3(0.55, 1.35, 0.0)
const CHISPA := Color("c79bff")
const OJOS_APAGADOS := Color(0.10, 0.09, 0.10)
const HOJA := Color("6fae52")
const CUANTAS_HOJAS := 22

var jefe: Mantis
var arana: Arana
var lista := false
var t := 0.0
var _llego := -1.0            # cuándo la tuvo enfrente
var _reloj := 0.0             # desde que la tiene enfrente
var _hecho := {}
var _con_hoces := false
var _cerca := true            # la araña está al alcance de la hoz
var _pose: Dictionary = POSES["golpe"]
var _va := {}                 # dónde está y a qué velocidad va cada parte: [lugar, velocidad]
var _luz := OmniLight3D.new()
var _astillas: Array[MeshInstance3D] = []
var _hojas: Array[MeshInstance3D] = []
var _azar := RandomNumberGenerator.new()
var _estrellas: EstrellasTecho


func empezar(de: Mantis) -> void:
	jefe = de
	top_level = true
	_azar.seed = 3
	arana = get_tree().get_first_node_in_group("aranas") as Arana
	var m := jefe.modelo
	_con_hoces = m.con_hoces()
	m.agazapada = 0.0
	m.inclinada = 0.0
	m.hoces_abiertas = 0.0
	m.temblor = 0.0
	m.vencido = 0.0
	m.velocidad = Vector3.ZERO
	m.atacar("reposo", 0.25)
	_va["hunde"] = [0.0, 0.0]
	for parte in PARTES:
		_va[parte] = [Vector3.ZERO, Vector3.ZERO]
	_luz.light_color = ModeloMantis.VIOLETA
	_luz.omni_range = 7.0
	_luz.light_energy = 0.0
	add_child(_luz)
	_estrellas = EstrellasTecho.new()
	add_child(_estrellas)
	var arena := get_tree().get_first_node_in_group("terrario") as Node3D
	_estrellas.global_transform = arena.global_transform if arena else Transform3D.IDENTITY
	Sonidos.tocar(jefe, "golpe_caparazon", 2.0, 0.7)
	get_tree().call_group("camara_accion", "sacudir", 0.12)


func mira() -> Vector3:
	var alto := lerpf(2.4, 1.5, smoothstep(0.0, 1.2, t))
	var suyo := jefe.global_position + Vector3.UP * alto
	var medio := (jefe.global_position + arana.global_position) * 0.5 + Vector3.UP * alto
	# con la araña lejos la mira a ella sola, y cuando se muere también
	var con_ella := 1.0 - smoothstep(FRENTE_A, FRENTE_A + 5.0, jefe.global_position.distance_to(arana.global_position))
	return suyo.lerp(medio, con_ella * (1.0 - 0.55 * smoothstep(DESPLOMA - 1.0, DESPLOMA + 0.5, _reloj)))


## De costado, para que se vean las dos.
func frente() -> Vector3:
	var d := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
	if d.length() < 0.1:
		return jefe.global_basis.x
	return d.normalized().cross(Vector3.UP)


func desde_afuera() -> void:
	_estrellas.prender()


## Un paso. La llama la mantis, en vez de pelear.
func pasar(delta: float) -> void:
	t += delta
	jefe.velocity = Vector3.ZERO
	var m := jefe.modelo
	var lejos := _acercar_arana()
	if _llego < 0.0:
		_primero(m)
		if t > LLEGA and lejos < FRENTE_A + 0.4 or t > LLEGA_MAX:
			_llego = t
			_cerca = lejos < FRENTE_A + 2.5
			arana_quieta()
	else:
		_reloj = t - _llego
		if not _con_hoces and _reloj > APOYA.x:
			_reloj += SIN_HOCES
		_despedirse(m)
	_girar(delta)
	_llevar(delta, m)
	_mover_astillas()
	_mover_hojas()
	lista = _llego >= 0.0 and _reloj > LISTA


## La araña camina hasta ella mientras no la maneje el jugador. Devuelve a qué distancia está.
func _acercar_arana() -> float:
	var d := (jefe.global_position - arana.global_position) * Vector3(1, 0, 1)
	if arana.controlada or _llego >= 0.0:
		return d.length()
	var falta := d.length() - FRENTE_A
	var va := d.normalized() * clampf(falta / 1.2, -0.6, 1.0) if absf(falta) > 0.15 and t > 0.6 else Vector3.ZERO
	arana.direccion = Vector2(va.x, va.z)
	arana.corriendo = d.length() > CORRE_DESDE
	return d.length()


func arana_quieta() -> void:
	if not arana.controlada:
		arana.direccion = Vector2.ZERO
		arana.corriendo = false


## Desde el golpe hasta que la araña llega: se dobla, prueba levantarse y no puede.
func _primero(m: ModeloMantis) -> void:
	if t > CAE and _una("cae"):
		_pose = POSES["cae"]
		_golpe_al_piso(0.10)
	if t > PRUEBA and _una("prueba"):
		_pose = POSES["prueba"]
		Sonidos.tocar(jefe, "madera_cruje", 2.0, 0.9)
	if t > NO_PUEDE and _una("no_puede"):
		_pose = POSES["no_puede"]
		_golpe_al_piso(0.07)
		if _con_hoces:
			Sonidos.tocar(jefe, "chispazo", 6.0, 0.6)
			_romper_hoz(m, "R", NO_PUEDE, 0.9, false)
	# hace fuerza y tiembla, cada vez más, hasta que se le van las patas
	m.temblor = 0.5 * (1.0 - smoothstep(0.0, 1.0, t)) + 0.7 * smoothstep(PRUEBA, NO_PUEDE, t) * float(t < NO_PUEDE) + 0.12
	m.hoz_mide["R"] = 1.0 - smoothstep(NO_PUEDE, NO_PUEDE + 0.9, t)
	m.mirar_a = Vector3.INF
	if jefe.fase == 2:  # los ojos titilan y dejan de estar rojos
		var titila := 0.5 + 0.5 * sin(t * 31.0) * sin(t * 13.0)
		m.enrojecer((1.0 - smoothstep(CAE, PRUEBA + 0.8, t)) * lerpf(1.0, titila, smoothstep(CAE, CAE + 0.4, t)))


func _golpe_al_piso(sacude: float) -> void:
	Sonidos.tocar(jefe, "golpe_caparazon", -2.0, 0.6)
	get_tree().call_group("camara_accion", "sacudir", sacude)


func _despedirse(m: ModeloMantis) -> void:
	if _una("mira"):
		_pose = POSES["mira"]
		m.mirar_a = arana.global_position
	if _reloj > SALUDA and _una("saluda"):
		_pose = POSES["saluda"]
		m.mirar_a = Vector3.INF
		Sonidos.tocar(jefe, "bambu", 4.0, 0.8)
	if _con_hoces:
		_entregar(m)
	if _reloj > SE_APAGA and _una("se_apaga"):
		_pose = POSES["se_apaga"]
	var apagada := smoothstep(SE_APAGA, DESPLOMA + 0.2, _reloj)
	m.pintar_ojos(Color.WHITE.lerp(OJOS_APAGADOS, apagada))
	m.temblor = 0.12 * (1.0 - apagada)
	m.rapidez = 1.0 - 0.98 * apagada  # deja de respirar
	if _reloj > DESPLOMA and _una("desploma"):
		_pose = POSES["desploma"]
		m.resbala = 1.0
		Sonidos.tocar(jefe, "madera_cruje", 2.0, 0.8)
	if _reloj > DESPLOMA + 0.4 and _una("piso"):
		_golpe_al_piso(0.05)
	if _reloj > HOJAS and _una("hojas"):
		_soltar_hojas()
	if _reloj > PALIDECE.x and _reloj < PALIDECE.y + 0.2:
		m.palidecer(0.45 * smoothstep(PALIDECE.x, PALIDECE.y, _reloj))


## La hoz que queda va hasta el hombro de la araña y se deshace. Si la araña está lejos, se deshace donde está.
func _entregar(m: ModeloMantis) -> void:
	var hombro := arana.global_position + Basis(Vector3.UP, jefe.rotation.y + PI) * HOMBRO
	if _reloj > APOYA.x and _una("apoya"):
		_pose = POSES["apoya"]
		m.mirar_a = arana.global_position
	if _cerca:
		m.apoya_en = hombro
		m.apoya_hoz = smoothstep(APOYA.x, APOYA.y, _reloj) * (1.0 - smoothstep(DESHACE.y, DESHACE.y + 0.3, _reloj))
		if _reloj > APOYA.y - 0.1 and _una("toca"):
			Sonidos.tocar(jefe, "chispazo", 8.0, 0.8)
		_luz.global_position = hombro + Vector3.UP * 0.3
		_luz.light_energy = 3.2 * sin(PI * clampf((_reloj - DESHACE.x + 0.4) / (DESHACE.y - DESHACE.x + 1.2), 0.0, 1.0))
	_luz.visible = _luz.light_energy > 0.01
	if _reloj > DESHACE.x and _una("deshace"):
		Sonidos.tocar(jefe, "cargada", 1.0, 0.75)
		_romper_hoz(m, "L", t, DESHACE.y - DESHACE.x, _cerca)
	m.hoz_mide["L"] = 1.0 - smoothstep(DESHACE.x, DESHACE.y, _reloj)
	if _reloj > DESHACE.y + 0.2:
		m.apagar_hoces()


# ---- el cuerpo

## De a poco y solo mientras puede: caída no gira.
func _girar(delta: float) -> void:
	var d := (arana.global_position - jefe.global_position) * Vector3(1, 0, 1)
	if d.length() > 0.2 and (_llego < 0.0 or _reloj < SALUDA):
		jefe.rotate_y(clampf(angle_difference(jefe.rotation.y, atan2(d.x, d.z)), -GIRA * delta, GIRA * delta))


## Un resorte por parte, hacia la pose de este momento. La cabeza y el abdomen llegan después que el pecho.
func _llevar(delta: float, m: ModeloMantis) -> void:
	var fuerza: float = _pose["fuerza"]
	var frena: float = _pose["frena"]
	_resorte("hunde", _pose["hunde"], fuerza, frena, delta)
	# respira con esfuerzo, hasta que se apaga
	var aire := sin(t * 5.2) * (1.0 - smoothstep(SE_APAGA - 1.0, DESPLOMA, _reloj)) * smoothstep(0.8, 1.6, t)
	m.hunde = _va["hunde"][0] - 0.018 * aire
	for parte in PARTES:
		var tarda := 0.72 if parte in ["cuello", "cabeza", "abdomen_1"] else 0.6 if parte[0] in ["a", "b"] or parte == "cola1" else 1.0
		_resorte(parte, _pose.get(parte, Vector3.ZERO), fuerza * tarda, frena, delta)
		m.encima[parte] = _va[parte][0]
	m.encima["pecho"] += Vector3(-0.045 * aire, 0, 0)
	m.encima["cabeza"] += Vector3(0.03 * aire, 0, 0)


func _resorte(parte: String, meta: Variant, fuerza: float, frena: float, delta: float) -> void:
	var va: Array = _va[parte]
	va[1] += ((meta - va[0]) * fuerza * fuerza - va[1] * 2.0 * frena * fuerza) * delta
	va[0] += va[1] * delta


# ---- las hoces que se deshacen

## La hoz de ese lado se vuelve astillas de luz: van a la araña, o caen al piso.
func _romper_hoz(m: ModeloMantis, lado: String, desde: float, dura: float, a_ella: bool) -> void:
	var astilla := BoxMesh.new()
	astilla.size = Vector3(0.05, 0.05, 0.36)
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = CHISPA
	astilla.material = luz
	for i in 54:
		var a := MeshInstance3D.new()
		a.mesh = astilla
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.set_meta("lado", lado)
		a.set_meta("sale", desde + _azar.randf() * dura)
		a.set_meta("de", _azar.randf())                # de qué parte de la hoz
		a.set_meta("a_ella", a_ella)
		a.set_meta("curva", Vector3(_azar.randf_range(-1.4, 1.4), _azar.randf_range(0.5, 2.4), _azar.randf_range(-1.4, 1.4)))
		a.hide()
		add_child(a)
		_astillas.append(a)


## Cada astilla se desprende de la hoz, hace una curva y llega.
func _mover_astillas() -> void:
	for m in _astillas:
		var a_ella: bool = m.get_meta("a_ella")
		var s: float = (t - m.get_meta("sale")) / (0.75 if a_ella else 1.1)
		if s < 0.0 or s > 1.0:
			m.hide()
			continue
		var curva: Vector3 = m.get_meta("curva")
		if not m.visible:
			m.show()
			var filo := jefe.modelo.hoja(m.get_meta("lado"), true)
			var de := filo[0].lerp(filo[1], m.get_meta("de"))
			m.set_meta("nace", de)
			m.set_meta("cae", Vector3(de.x + curva.x, jefe.global_position.y + 0.05, de.z + curva.z))
		var nace: Vector3 = m.get_meta("nace")
		var meta: Vector3 = arana.global_position + Vector3.UP * 0.9 if a_ella else m.get_meta("cae")
		var medio := nace.lerp(meta, 0.45) + curva * (1.0 if a_ella else 0.6)
		var a := nace.lerp(medio, s).lerp(medio.lerp(meta, s), s)
		var b := nace.lerp(medio, s + 0.05).lerp(medio.lerp(meta, s + 0.05), s + 0.05)
		if a.distance_to(b) > 0.001:
			m.look_at_from_position(a, b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
		m.scale = Vector3.ONE * sin(PI * clampf(s, 0.02, 0.98)) * 1.2


# ---- las hojas de bambú

## Se sueltan de arriba y bajan hamacándose, alrededor de ella y encima.
func _soltar_hojas() -> void:
	Sonidos.tocar(jefe, "rafaga", -4.0, 0.9)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [Vector3(0, 0, -0.34), Vector3(0.07, 0.03, -0.05), Vector3(0, 0, 0.30), Vector3(-0.07, 0.03, -0.05)]
	for v: int in [0, 1, 2, 0, 2, 3, 2, 1, 0, 3, 2, 0]:
		st.add_vertex(p[v])
	var forma := st.commit()
	for i in CUANTAS_HOJAS:
		var h := MeshInstance3D.new()
		h.mesh = forma
		var color := StandardMaterial3D.new()
		color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		color.albedo_color = HOJA.lightened(0.25 * _azar.randf())
		h.material_override = color
		var a := _azar.randf() * TAU
		var r := sqrt(_azar.randf()) * 4.2
		h.set_meta("cae", jefe.global_position + Vector3(cos(a) * r, 0.06, sin(a) * r))
		h.set_meta("sale", t + _azar.randf() * 3.0)
		h.set_meta("dura", _azar.randf_range(3.2, 4.6))
		h.set_meta("fase", _azar.randf() * TAU)
		h.hide()
		add_child(h)
		_hojas.append(h)


func _mover_hojas() -> void:
	for h in _hojas:
		var s: float = (t - h.get_meta("sale")) / h.get_meta("dura")
		if s < 0.0:
			continue
		s = minf(s, 1.0)
		h.show()
		var fase: float = h.get_meta("fase")
		var vaiven := (1.0 - s * s) * sin(s * 15.0 + fase)
		h.global_position = h.get_meta("cae") + Vector3(cos(fase) * vaiven * 0.7, (1.0 - s) * 8.0 + absf(vaiven) * 0.25, sin(fase) * vaiven * 0.7)
		h.rotation = Vector3(vaiven * 0.7, fase + s * 4.0, vaiven * 0.6)


func _una(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true
