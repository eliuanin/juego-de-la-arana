class_name RemateArana
extends Node
## El golpe fuerte contra un jefe que perdió la postura: al atacar cerca, la araña le salta al lomo, le clava la
## katana y sale despedida para atrás. Saca mucho y nunca mata. Va uno por cada vez que se le rompe la postura.
##
## Un jefe se deja rematar si tiene se_remata() (está descubierto y todavía no se lo hicieron), lomo() (dónde entra
## la hoja, en el mundo), ancho_remate() (cuánto se suma a ALCANCE por su tamaño), salida_remate() (hacia dónde se
## baja ella, en radianes desde su frente) y dejarse_rematar() (se queda quieto lo que dura).

signal clavada(jefe: Node3D)

const Destello := preload("res://jefes/escorpion/destello.gd")

## Qué parte de la vida máxima del jefe saca, y cuánto sacude.
const PARTE := 0.20
const FUERZA := 2.8
## Los tiempos, en segundos: el salto, la hoja que baja, lo que se queda arriba con la katana clavada.
const SALTA := 0.40
const CLAVA := 0.10
const QUEDA := 0.42
const DURA := SALTA + CLAVA + QUEDA
## Cuánto tarda el jefe en reponerse desde que ella se le baja.
const REPONE := 0.7
## Desde qué distancia del lomo le llega, de costado, sin contar el tamaño del jefe.
const ALCANCE := 5.0
## Cuánto más alto que la línea recta pasa el salto.
const ARCO := 2.6
## Dónde se para respecto de donde entra la hoja: atrás, mirando para la cabeza.
const ATRAS := 0.95
const HUNDE := 0.15
## Al bajarse: para el costado y para arriba.
const SALE := Vector2(7.0, 9.5)
## Qué lugar libre del vidrio tiene que haber para salir para ese lado.
const LUGAR := 7.0
## Las poses de la katana (mano, hoja, filo, en los ejes de la araña): en alto y clavada hasta el mango.
const EN_ALTO := [Vector3(0.0, 1.60, 0.75), Vector3(0.0, -0.55, 0.85), Vector3(0, -0.85, -0.55)]
const HONDA := [Vector3(0.0, 0.55, 0.98), Vector3(0.0, -1.0, -0.12), Vector3(0, 0.12, -1)]
const COLOR := Color("ffd84a")
## Cada cuánto late la señal en el lomo.
const LATE := 0.45

var arana: Arana
var jefe: Node3D           # a quién se lo está haciendo, o null
var _t := 0.0
var _desde := Vector3.ZERO
var _giro_desde := 0.0
var _entro := false
var _senal := Destello.new()
var _reloj := 0.0


func _ready() -> void:
	arana = get_parent()
	add_child(_senal)


func activo() -> bool:
	return jefe != null


## Hay un jefe descubierto a tiro: el próximo ataque es el remate.
func a_tiro() -> Node3D:
	if arana.vida.actual <= 0.0 or arana.agarrada or arana.aturdida():
		return null
	for zona: ZonaGolpeable in get_tree().get_nodes_in_group("objetivos"):
		var quien := zona.vida.get_parent() as Node3D if zona.vida else null
		if not quien or not quien.has_method("se_remata") or not quien.se_remata():
			continue
		var d: Vector3 = quien.lomo() - arana.global_position
		if Vector2(d.x, d.z).length() < ALCANCE + quien.ancho_remate():
			return quien
	return null


## Lo empieza si puede. Devuelve si salió.
func probar() -> bool:
	if activo():
		return true
	var quien := a_tiro()
	if not quien:
		return false
	jefe = quien
	jefe.dejarse_rematar()
	_t = 0.0
	_entro = false
	_desde = arana.global_position
	_giro_desde = arana.rotation.y
	arana.agarrar()
	Sonidos.tocar(arana, "salto", 2.0, 0.85)
	return true


## La llama la araña en cada paso mientras dura.
func actualizar(delta: float) -> void:
	if not is_instance_valid(jefe):
		jefe = null
		arana.lanzar(Vector3.ZERO, null)
		return
	_t += delta
	var frente := jefe.global_basis.z.normalized()
	var lugar: Vector3 = jefe.lomo() - frente * ATRAS + Vector3.DOWN * HUNDE
	var s := clampf(_t / SALTA, 0.0, 1.0)
	arana.llevar(_desde.lerp(lugar, smoothstep(0.0, 1.0, s)) + Vector3.UP * ARCO * sin(s * PI))
	arana.rotation.y = lerp_angle(_giro_desde, atan2(frente.x, frente.z), smoothstep(0.1, 0.9, s))
	var pose := EN_ALTO if _t < SALTA else HONDA
	arana.katana.sostener(pose[0], pose[1], pose[2], 14.0 if _t < SALTA else 60.0)
	arana.patas.perfilar(0.0, -0.15 if _t < SALTA else 0.38, 0.0 if _t < SALTA else 0.22)  # se tira con todo el peso
	if _t >= SALTA + CLAVA and not _entro:
		_entro = true
		_clavar()
	if _t >= DURA:
		_bajarse(frente)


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


## Sale para donde pide el jefe; si ahí está el vidrio, para el lado que tenga lugar.
func _bajarse(frente: Vector3) -> void:
	var sale: float = jefe.salida_remate()
	var hacia := frente.rotated(Vector3.UP, sale)
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	if terrario:
		for giro: float in [sale, -sale, PI * 0.75, -PI * 0.75, PI * 0.5, -PI * 0.5, 0.0]:
			var lado := frente.rotated(Vector3.UP, giro)
			var p := terrario.to_local(arana.global_position + lado * LUGAR)
			if Terrario.INTERIOR.grow(-Arana.RADIO).has_point(Vector3(p.x, Terrario.INTERIOR.get_center().y, p.z)):
				hacia = lado
				break
	var de := jefe as CharacterBody3D
	jefe = null
	Sonidos.tocar(arana, "salto")
	arana.lanzar(hacia * SALE.x + Vector3.UP * SALE.y, de)


func _process(delta: float) -> void:
	_reloj += delta
	var quien := a_tiro() if arana.controlada and not activo() else null
	_senal.mostrar(quien.lomo() if quien else Vector3.ZERO, COLOR, 0.12 + 0.76 * fmod(_reloj, LATE) / LATE if quien else 0.0)
	if quien:
		_senal.scale *= 1.0 + quien.ancho_remate() / 6.0  # en un jefe grande se ve de más lejos
