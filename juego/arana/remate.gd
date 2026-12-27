class_name RemateArana
extends Node
## El golpe fuerte contra un jefe que perdió la postura: la araña le salta al lomo, le clava la katana, la deja clavada
## un rato, la arranca y sale con una voltereta para atrás. Saca mucho y nunca mata. Va uno por cada vez que se le rompe la postura.
##
## Sale atacando cerca, si está atrás o al costado del jefe. De frente, solo si llega con una telaraña: ahí se puede
## pedir desde que se engancha, y sale apenas llega.
##
## Un jefe se deja rematar si tiene se_remata() (está descubierto y todavía no se lo hicieron), lomo() (dónde entra
## la hoja, en el mundo), ancho_remate() (cuánto se suma a ALCANCE por su tamaño), salida_remate() (hacia dónde se
## baja ella, en radianes desde su frente) y dejarse_rematar() (se queda quieto lo que dura, TOTAL).

signal clavada(jefe: Node3D)

const Destello := preload("res://jefes/escorpion/destello.gd")

## Qué parte de la vida máxima del jefe saca, y cuánto sacude.
const PARTE := 0.20
const FUERZA := 2.8
## Los tiempos, en segundos: el salto, la hoja que baja, lo que queda clavada, lo que tarda en arrancarla y la voltereta.
const SALTA := 0.40
const CLAVA := 0.10
const QUEDA := 1.05
const SACA := 0.26
const SALE := 0.62
## En qué momento de los que queda clavada la hunde un poco más.
const HUNDE_MAS := 0.55
## Cuánto tarda el jefe en reponerse desde que ella cae, y cuánto se queda quieto en total.
const REPONE := 0.35
const TOTAL := SALTA + CLAVA + QUEDA + SACA + SALE + REPONE
## Hasta cuántos grados de su frente cuenta como estar de frente: por ahí hace falta la telaraña.
const FRENTE := 60.0
## Un toque hecho mientras viene por la telaraña espera hasta esto.
const MEMORIA := 1.2
## Desde qué distancia del lomo le llega, de costado, sin contar el tamaño del jefe.
const ALCANCE := 5.0
## Por la telaraña llega desde más lejos: de frente la frenan las pinzas o las hoces.
const ANCHO_TELA := 4.0
## Cuánto más alto que la línea recta pasa el salto.
const ARCO := 2.6
## Dónde se para respecto de donde entra la hoja: atrás, mirando para la cabeza.
const ATRAS := 0.95
const HUNDE := 0.15
## La voltereta: hasta dónde cae (más lejos de un jefe grande), cuánto sube, y a qué altura del piso tiene el medio del cuerpo.
const LEJOS := 5.0
const LEJOS_ANCHO := 0.6
const SUBE := 3.3
const MEDIO := 0.9
## Las poses de la katana (mano, hoja, filo, en los ejes de la araña): en alto y clavada hasta el mango.
const EN_ALTO := [Vector3(0.0, 1.60, 0.75), Vector3(0.0, -0.55, 0.85), Vector3(0, -0.85, -0.55)]
const HONDA := [Vector3(0.0, 0.55, 0.98), Vector3(0.0, -1.0, -0.12), Vector3(0, 0.12, -1)]
## Al arrancarla: arriba, con la punta todavía para abajo. Y en la voltereta, recogida al costado.
const AFUERA := [Vector3(0.0, 1.62, 0.92), Vector3(0.10, -0.95, 0.30), Vector3(0, 0.3, -1)]
const RECOGIDA := [Vector3(0.22, 0.80, 0.85), Vector3(0.80, 0.35, -0.45), Vector3(0.4, -0.8, 0.2)]
const COLOR := Color("ffd84a")
## La misma señal cuando está de frente: hay que ir para atrás, o llegar con una telaraña.
const COLOR_LEJOS := Color("f4efe2")
## Cada cuánto late la señal en el lomo.
const LATE := 0.45

var arana: Arana
var jefe: Node3D           # a quién se lo está haciendo, o null
var _t := 0.0
var _desde := Vector3.ZERO
var _giro_desde := 0.0
var _entro := false
var _hundio := false
var _saco := false
var _pedido := 0.0
var _cae := Vector3.ZERO      # la voltereta: de dónde sale y dónde cae
var _sale_de := Vector3.ZERO
var _senal := Destello.new()
var _reloj := 0.0


func _ready() -> void:
	arana = get_parent()
	add_child(_senal)


func activo() -> bool:
	return jefe != null


## El jefe descubierto que tiene más cerca, esté donde esté ella. null si no hay.
func descubierto() -> Node3D:
	if arana.vida.actual <= 0.0 or arana.agarrada:
		return null
	for zona: ZonaGolpeable in get_tree().get_nodes_in_group("objetivos"):
		var quien := zona.vida.get_parent() as Node3D if zona.vida else null
		if quien and quien.has_method("se_remata") and quien.se_remata():
			return quien
	return null


## Hay un jefe descubierto a tiro: el próximo ataque es el remate.
func a_tiro() -> Node3D:
	var quien := descubierto()
	if not quien or arana.aturdida():
		return null
	var d: Vector3 = quien.lomo() - arana.global_position
	if Vector2(d.x, d.z).length() > ALCANCE + maxf(quien.ancho_remate(), ANCHO_TELA if arana.por_tela() else 0.0):
		return null
	return quien if arana.por_tela() or not de_frente(quien) else null


func de_frente(quien: Node3D) -> bool:
	var d := _ejes(quien).affine_inverse() * arana.global_position
	return absf(atan2(d.x, d.z)) < deg_to_rad(FRENTE)


## Desde dónde se mide su frente: él entero, salvo que diga otra cosa con ejes_remate() (la serpiente, su cabeza).
func _ejes(quien: Node3D) -> Transform3D:
	return quien.ejes_remate() if quien.has_method("ejes_remate") else quien.global_transform


## Lo empieza si puede. Devuelve si salió, o si queda pedido para cuando llegue por la telaraña.
func probar() -> bool:
	if activo():
		return true
	var quien := a_tiro()
	if not quien:
		quien = descubierto()
		if quien and arana.viene_por_tela() and arana.velocity.dot(quien.lomo() - arana.global_position) >= 0.0:
			_pedido = MEMORIA
			return true
		return false
	_pedido = 0.0
	jefe = quien
	jefe.dejarse_rematar()
	_t = 0.0
	_entro = false
	_hundio = false
	_saco = false
	_desde = arana.global_position
	_giro_desde = arana.rotation.y
	arana.agarrar()
	Sonidos.tocar(arana, "salto", 2.0, 0.85)
	return true


## Lo pidió viniendo por la telaraña: sale apenas llega.
func esperar(delta: float) -> void:
	if _pedido <= 0.0:
		return
	_pedido -= delta
	if a_tiro():
		probar()


## La llama la araña en cada paso mientras dura.
func actualizar(delta: float) -> void:
	if not is_instance_valid(jefe):
		jefe = null
		arana.lanzar(Vector3.ZERO, null)
		return
	_t += delta
	var t := _t - SALTA - CLAVA
	if t < QUEDA + SACA:
		_encima(t)
	else:
		_voltereta(clampf((t - QUEDA - SACA) / SALE, 0.0, 1.0))


## Salta, clava, se queda y arranca la katana. "t" cuenta desde que la hoja entró entera.
func _encima(t: float) -> void:
	var frente := _ejes(jefe).basis.z.normalized()
	var lugar: Vector3 = jefe.lomo() - frente * ATRAS + Vector3.DOWN * HUNDE
	var s := clampf(_t / SALTA, 0.0, 1.0)
	arana.llevar(_desde.lerp(lugar, smoothstep(0.0, 1.0, s)) + Vector3.UP * ARCO * sin(s * PI))
	arana.rotation.y = lerp_angle(_giro_desde, atan2(frente.x, frente.z), smoothstep(0.1, 0.9, s))
	if _t < SALTA:
		_posar(EN_ALTO, 14.0)
		arana.patas.perfilar(0.0, -0.15, 0.0)
	elif t < QUEDA:  # con todo el peso encima; a la mitad empuja otra vez
		var empuja := sin(clampf((t - HUNDE_MAS) / 0.28, 0.0, 1.0) * PI)
		_posar(HONDA, 60.0, Vector3(0, -0.12 * empuja, 0))
		arana.patas.perfilar(0.07 * sin(t * 15.0), 0.38 + 0.14 * empuja, 0.22 + 0.10 * empuja)
	else:  # tira para arriba con todo el cuerpo
		_posar(AFUERA, 26.0)
		arana.patas.perfilar(0.0, -0.42, 0.0)
	if t >= 0.0 and not _entro:
		_entro = true
		_clavar()
	if t >= HUNDE_MAS and not _hundio:
		_hundio = true
		Sonidos.tocar(arana, "golpe_carne", -2.0, 0.7)
		get_tree().call_group("camara_accion", "sacudir", 0.10)
	if t >= QUEDA and not _saco:
		_saco = true
		Sonidos.tocar(arana, "corte", 2.0, 0.75)
		get_tree().call_group("camara_accion", "sacudir", 0.08)
		_elegir_caida(frente)


func _posar(pose: Array, rapidez: float, corre := Vector3.ZERO) -> void:
	arana.katana.sostener(pose[0] + corre, pose[1], pose[2], rapidez)


## Una vuelta entera para atrás, girando sobre el medio del cuerpo. Mira al jefe todo el tiempo, y cae de frente a él.
func _voltereta(s: float) -> void:
	var hacia := (_cae - _sale_de) * Vector3(1, 0, 1)
	var giro := lerp_angle(arana.rotation.y if s < 0.02 else _giro_desde, atan2(-hacia.x, -hacia.z), smoothstep(0.0, 0.5, s))
	if s < 0.02:
		_giro_desde = arana.rotation.y
	var vuelta := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, -TAU * smoothstep(0.08, 0.92, s))
	var lugar := _sale_de.lerp(_cae, s) + Vector3.UP * SUBE * 4.0 * s * (1.0 - s)
	arana.global_basis = vuelta
	arana.llevar(lugar + Vector3.UP * MEDIO - vuelta.y * MEDIO)
	_posar(RECOGIDA, 20.0)
	arana.patas.voltear()
	if s >= 1.0:
		jefe = null
		arana.rotation = Vector3(0, atan2(-hacia.x, -hacia.z), 0)
		arana.bajar(_cae)


func _clavar() -> void:
	var vida: Vida = jefe.get_node("Vida")
	var golpe := Golpe.new(vida.maxima * PARTE, FUERZA, arana)
	golpe.clava = true
	golpe.punto = jefe.lomo()
	golpe.direccion = Vector3.DOWN
	vida.recibir(golpe)
	Impacto.mostrar(arana.get_parent(), golpe)
	Sonidos.tocar(arana, "corte_cargado", 2.0, 0.8)
	arana.patas.hundir(0.25)
	clavada.emit(jefe)


## Cae para donde pide el jefe; si ahí está el vidrio, o hay algo en el medio, para el lado que tenga lugar.
func _elegir_caida(frente: Vector3) -> void:
	_sale_de = arana.global_position
	_giro_desde = arana.rotation.y
	var sale: float = jefe.salida_remate()
	var lejos: float = LEJOS + LEJOS_ANCHO * jefe.ancho_remate()
	for giro: float in [sale, -sale, PI * 0.75, -PI * 0.75, PI * 0.5, -PI * 0.5, PI * 0.25, -PI * 0.25, 0.0]:
		_cae = arana.lugar_para_caer(_sale_de + frente.rotated(Vector3.UP, giro) * lejos)
		if _cae.is_finite():
			Sonidos.tocar(arana, "salto", 1.0, 0.9)
			return
	_cae = arana.lugar_para_caer(_sale_de - frente * lejos, true)


func _process(delta: float) -> void:
	_reloj += delta
	var quien := descubierto() if arana.controlada and not activo() else null
	if not quien:
		_senal.hide()
		return
	var listo := a_tiro() != null
	_senal.mostrar(quien.lomo(), COLOR if listo else COLOR_LEJOS, 0.12 + 0.76 * fmod(_reloj, LATE) / LATE if listo else 0.2)
	_senal.scale *= 1.0 + quien.ancho_remate() / 6.0  # en un jefe grande se ve de más lejos
