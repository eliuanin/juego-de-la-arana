extends Node3D
## Tercera fase: se le partió la cola y del muñón le salieron dos colas finas, largas y con aguijón,
## que pegan como látigos, una atrás de la otra. Se arman con cilindros; las mueve el escorpión.

const SEGMENTOS := 12
const TAMANO: float = preload("res://jefes/escorpion/ataques_escorpion.gd").TAMANO
## Cortas a propósito: más largas se salían de la pantalla y no se veía cuándo iban a pegar. Al pegar sí se estiran.
const LARGO := 4.6 * TAMANO
## Al latigazo se estiran hasta esto, como un látigo de verdad.
const LARGO_MAX := 8.6 * TAMANO
const GROSOR := Vector2(0.27, 0.08) * TAMANO    # en la base y en la punta
const LARGO_AGUIJON := 0.7 * TAMANO

## El latigazo al ras: a qué altura del piso va, y cuántos radianes barre para cada lado de la araña.
const RAS_ALTO := 0.55
const RAS_ABRE := 1.5
const RAS_DURA := 0.34

enum Modo { QUIETA, ALZADA, LATIGO, VUELVE, TENDIDA, RAS }

class Latigo:
	var lado := 1.0
	var punta := Vector3.ZERO
	var modo := Modo.QUIETA
	var t := 0.0
	var desde := Vector3.ZERO      # punta al empezar el latigazo
	var hacia := Vector3.ZERO      # donde termina el latigazo
	var mallas: Array[MeshInstance3D] = []
	var aguijon: MeshInstance3D
	var filo: Filo
	var puntos: PackedVector3Array

var latigos: Array[Latigo] = []
var crecida := 0.0               # 0 recién brotada, 1 entera
var enterrada := 0.0
## De 0 a 1: sin fuerza, tiradas en el piso detrás de él (muerte_escorpion.gd).
var caidas := 0.0
## De 0 a 1: una de cada lado, por encima del lomo, tapando a las crías.
var abriga := 0.0
var _tiempo := 0.0
var _base := Transform3D.IDENTITY


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var quitina := StandardMaterial3D.new()
	quitina.albedo_color = Color("3f7f8f")  # el azul del caparazón
	quitina.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	quitina.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var amarillo := StandardMaterial3D.new()
	amarillo.albedo_color = Color("b8c23a")
	amarillo.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	for lado: float in [-1.0, 1.0]:
		var l := Latigo.new()
		l.lado = lado
		for i in SEGMENTOS:
			var c := CylinderMesh.new()
			var s := float(i) / SEGMENTOS
			c.bottom_radius = lerpf(GROSOR.x, GROSOR.y, s)
			c.top_radius = lerpf(GROSOR.x, GROSOR.y, s + 1.0 / SEGMENTOS)
			c.height = 1.0
			c.radial_segments = 7
			c.rings = 1
			c.material = quitina
			var m := MeshInstance3D.new()
			m.mesh = c
			add_child(m)
			EstiloComic.agregar_tinta(m, 0, 2.2, 5.6)
			l.mallas.append(m)
		var cono := CylinderMesh.new()
		cono.top_radius = 0.0
		cono.bottom_radius = 0.17 * TAMANO
		cono.height = LARGO_AGUIJON
		cono.radial_segments = 8
		cono.material = amarillo
		l.aguijon = MeshInstance3D.new()
		l.aguijon.mesh = cono
		add_child(l.aguijon)
		EstiloComic.agregar_tinta(l.aguijon, 0, 2.4, 5.6)
		l.filo = Filo.new()
		l.filo.no_toca = &"crias_escorpion"
		add_child(l.filo)
		latigos.append(l)


## Dónde nacen: la punta del último pedazo de cola que le quedó. Se llama en cada paso.
func actualizar(delta: float, base: Transform3D, objetivo: Vector3) -> void:
	_tiempo += delta
	_base = base
	crecida = minf(crecida + delta / 0.8, 1.0)
	for l in latigos:
		var meta := _quieta(l)
		match l.modo:
			Modo.QUIETA:
				l.punta = meta + (l.punta - meta) * exp(-7.0 * delta)
			Modo.ALZADA:
				var alto := _alzada(l, objetivo)
				l.punta = alto + (l.punta - alto) * exp(-12.0 * delta)
			Modo.LATIGO:
				l.t += delta
				var s := clampf(l.t / 0.16, 0.0, 1.0)
				# baja en arco: primero sube un poco y después cae de golpe
				l.punta = l.desde.lerp(l.hacia, smoothstep(0.0, 1.0, s)) + Vector3.UP * sin(s * PI) * 1.2 * TAMANO
				if s >= 1.0:
					l.filo.terminar()
					PisoRoto.golpear(get_parent().get_parent(), l.punta, 1.5)
					l.modo = Modo.VUELVE
					l.t = 0.0
			Modo.TENDIDA:
				var baja := _al_ras(l, -1.0)
				l.punta = baja + (l.punta - baja) * exp(-10.0 * delta)
			Modo.RAS:
				l.t += delta
				var s := clampf(l.t / RAS_DURA, 0.0, 1.0)
				l.punta = _al_ras(l, lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, s)))
				if s >= 1.0:
					l.filo.terminar()
					l.modo = Modo.VUELVE
					l.t = 0.0
			Modo.VUELVE:
				l.t += delta
				l.punta = meta + (l.punta - meta) * exp(-4.0 * delta)
				if l.t > 0.45:
					l.modo = Modo.QUIETA
		if l.punta == Vector3.ZERO:
			l.punta = meta
		_armar(l)


## Descansando: arriba y un poco abiertas, meciéndose como dos colas de escorpión nerviosas.
func _quieta(l: Latigo) -> Vector3:
	var arriba := Vector3.UP
	var atras := -_cuerpo_adelante()
	var lado := arriba.cross(atras).normalized() * l.lado
	var meceo := sin(_tiempo * 2.3 + l.lado) * 0.35
	# como una cola de escorpión: arriba y con la punta curvada hacia adelante
	var p := _base.origin + (arriba * (1.05 + meceo * 0.4) - atras * 1.7 + lado * (1.0 + meceo)) * TAMANO
	if enterrada > 0.0:
		var piso := _base.origin + (atras * 1.5 + lado * 0.8) * TAMANO
		piso.y = _base.origin.y - 5.0 * TAMANO
		p = p.lerp(piso, enterrada)
	if caidas > 0.0:
		var tirada := _base.origin + (atras * 2.6 + lado * 1.1) * TAMANO
		tirada.y = (get_parent() as Node3D).global_position.y + 0.25
		p = p.lerp(tirada, smoothstep(0.0, 1.0, caidas))
	if abriga > 0.0:
		var encima := (get_parent() as Node3D).global_transform * (Vector3(l.lado * 0.75, 1.25, 0.5) * TAMANO)
		p = p.lerp(encima, abriga)
	return _base.origin.lerp(p, crecida)


## Tensa, bien arriba y echada para atrás: el aviso del latigazo.
func _alzada(l: Latigo, objetivo: Vector3) -> Vector3:
	var atras := -_cuerpo_adelante()
	var lado := Vector3.UP.cross(atras).normalized() * l.lado
	var hacia := objetivo - _base.origin
	hacia.y = 0.0
	return _base.origin + (Vector3.UP * 2.2 + atras * 0.5 + lado * 0.9 - hacia.normalized() * 0.2) * TAMANO


func _cuerpo_adelante() -> Vector3:
	var p := get_parent() as Node3D
	var z := p.global_basis.z if p else Vector3.FORWARD
	return Vector3(z.x, 0, z.z).normalized()


## Una curva de la base a la punta: sale para donde apunta el muñón y se dobla hacia la punta.
func _armar(l: Latigo) -> void:
	var p0 := _base.origin
	var lejos := l.punta - p0
	var largo := LARGO_MAX if l.modo in [Modo.LATIGO, Modo.RAS] else LARGO
	if lejos.length() > largo:
		l.punta = p0 + lejos.limit_length(largo)
	var p2 := l.punta
	# el medio sube por encima de los dos extremos: queda en gancho, como la cola de verdad
	var plano := Vector3(lejos.x, 0, lejos.z)
	var p1 := p0 + Vector3.UP * (maxf(lejos.y, 0.0) + 1.6 * TAMANO) + plano * 0.25
	if l.modo in [Modo.TENDIDA, Modo.RAS]:  # baja enseguida y va tendida: es el tramo que corta
		p1 = p0.lerp(p2, 0.45)
		p1.y = p2.y + 0.25
	l.puntos = PackedVector3Array()
	for i in SEGMENTOS + 1:
		var s := float(i) / SEGMENTOS
		l.puntos.append(p0.lerp(p1, s).lerp(p1.lerp(p2, s), s))
	for i in SEGMENTOS:
		_estirar(l.mallas[i], l.puntos[i], l.puntos[i + 1])
	var ultimo := (l.puntos[SEGMENTOS] - l.puntos[SEGMENTOS - 1]).normalized()
	_estirar(l.aguijon, l.puntos[SEGMENTOS], l.puntos[SEGMENTOS] + ultimo * LARGO_AGUIJON * maxf(crecida, 0.05))
	var visible_ := crecida > 0.02
	for m in l.mallas:
		m.visible = visible_
	l.aguijon.visible = visible_


## Pone un cilindro de alto 1 entre dos puntos.
func _estirar(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var largo := maxf(d.length(), 0.001)
	var y := d / largo
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	m.global_transform = Transform3D(Basis(x, y * largo, z), (a + b) * 0.5)


## Lo que corta de cada látigo: el último tramo y el aguijón.
func mover_filos() -> void:
	for l in latigos:
		if l.puntos.size() > SEGMENTOS:
			var ultimo := (l.puntos[SEGMENTOS] - l.puntos[SEGMENTOS - 1]).normalized()
			l.filo.mover(l.puntos[SEGMENTOS - 3], l.puntos[SEGMENTOS] + ultimo * LARGO_AGUIJON)


func punta(i: int) -> Vector3:
	var l := latigos[i]
	if l.puntos.size() > SEGMENTOS:
		return l.puntos[SEGMENTOS] + (l.puntos[SEGMENTOS] - l.puntos[SEGMENTOS - 1]).normalized() * LARGO_AGUIJON
	return l.punta


func alzar(i: int) -> void:
	latigos[i].modo = Modo.ALZADA


## Suelta el latigazo hacia ese punto del piso, y lo pasa de largo un poco.
func latigazo(i: int, hacia: Vector3, golpe: Golpe) -> void:
	var l := latigos[i]
	l.desde = l.punta
	var pasa := hacia - _base.origin
	pasa.y = 0.0
	l.hacia = hacia + pasa.normalized() * 1.2
	l.modo = Modo.LATIGO
	l.t = 0.0
	l.filo.empezar(golpe)


## Dónde va la punta en el latigazo al ras: de -1 (tendida a su costado, el aviso) a 1 (del otro lado).
func _al_ras(l: Latigo, va: float) -> Vector3:
	var p := l.hacia.rotated(Vector3.UP, RAS_ABRE * va * -l.lado) + _centro()
	p.y = _centro().y + RAS_ALTO
	return p


func _centro() -> Vector3:
	return (get_parent() as Node3D).global_position


## Se tiende en el piso a un costado: el aviso de que la que viene se salta.
func tender(i: int, hacia: Vector3) -> void:
	var l := latigos[i]
	l.modo = Modo.TENDIDA
	apuntar_ras(i, hacia)


func apuntar_ras(i: int, hacia: Vector3) -> void:
	var d := (hacia - _centro()) * Vector3(1, 0, 1)
	latigos[i].hacia = d.normalized() * clampf(d.length() + 1.0, 4.5, LARGO_MAX)


func al_ras(i: int, golpe: Golpe) -> void:
	var l := latigos[i]
	l.modo = Modo.RAS
	l.t = 0.0
	l.filo.empezar(golpe)


func soltar_todo() -> void:
	for l in latigos:
		l.filo.terminar()
		if l.modo != Modo.QUIETA:
			l.modo = Modo.VUELVE
			l.t = 0.0
