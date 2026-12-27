class_name OndaTambor
extends Node3D
## La onda que sale cuando la araña pega con la cola en el piso, llevando el tambor del sapo. Son tres olas
## rectas que salen una atrás de la otra por la misma línea, hacia adelante: pum, pum, pum. Cada ola le pega
## una vez a cada enemigo que alcanza, con un tercio del daño. Van por el piso: al que está bien en el aire
## no lo tocan. Si se chocan con algo (una piedra, una pared) terminan ahí, y lo que está atrás queda a cubierto.
## Las olas y la salpicadura están modeladas en Blender (terrario/fuentes/trofeos/ola.py): acá se llevan de una forma
## a otra (nace, entera, rompe). Es solo dibujo, no cambia a quién le pega.

## Cuántas olas salen y cuánto tiempo hay entre una y la siguiente.
const TICKS := 3
const SEPARA := 0.15
## Desde dónde salen y hasta dónde llegan, en metros desde la araña, y cuánto tarda cada una.
const DESDE := 1.2
const ALCANCE := 14.0
const DURA := 0.5
## Medio ancho de cada ola.
const MEDIO := 1.4
## Cuánto más ancha pega que lo que se ve: el cuerpo del que recibe.
const SOBRA := 0.5
## Qué tan gruesa es la franja que pega, detrás del frente de la ola.
const GRUESO := 2.0
## Después de llegar, cada ola se deshace en el lugar.
const SE_DESHACE := 0.26
## Cada ola es un poco más alta que la anterior.
const ALTOS := [0.85, 1.0, 1.18]
## El rulo va adelante del centro del modelo: así la espuma llega justo hasta donde pega.
const ATRASO := 0.35
## La corona de agua que salta donde pega la cola: dónde (hacia atrás de la araña), cuánto dura y su tamaño por golpe.
const CORONA_ATRAS := 1.5
const CORONA_DURA := 0.42
const CORONAS := [1.15, 0.80, 0.95]
## Qué franja de altura alcanza, desde los pies de la araña.
const ABAJO := 0.8
const ARRIBA := 1.7
## Lo que la corta: el terrario, los estorbos y lo que hay para trepar. A esta altura del piso, así pasa las lomitas.
const CAPAS_TAPAN := 1 | 8 | 16
const ALTURA_MIRA := 0.9
## Un escalón más hondo que esto la corta.
const ESCALON := 1.2

## El daño de las tres juntas: cada una pega un tercio.
var dano := 75.0
var fuerza := 2.4
var autor: Node3D
## Hacia dónde mira la araña al soltarla (en el plano).
var frente := Vector3.BACK
## Cuántas olas salieron ya.
var salidas := 0

var _t := 0.0
var _tocados: Array = []               # por cada ola, a quién ya le pegó
var _de_paso: Array[RID] = []          # los cuerpos de los enemigos: no tapan
var _hasta := INF                      # hasta dónde llegan antes de chocar
var _mirado := false
var _olas: Array[Dictionary] = []      # lo que se ve de cada una


static func soltar(arana: Node3D, dano_: float, fuerza_: float) -> OndaTambor:
	var o := OndaTambor.new()
	o.autor = arana
	o.dano = dano_
	o.fuerza = fuerza_
	var f := arana.global_basis.z
	f.y = 0.0
	if f.length() > 0.01:
		o.frente = f.normalized()
	arana.get_parent().add_child(o)
	o.global_transform = Transform3D(Basis.IDENTITY, arana.global_position)
	return o


func _ready() -> void:
	for i in TICKS:
		_tocados.append([])
		_olas.append(_armar(i))


func _physics_process(delta: float) -> void:
	if not _mirado:
		_mirar_adelante()
	_t += delta
	var antes := salidas
	salidas = mini(TICKS, int(_t / SEPARA) + 1)
	for i in range(antes, salidas):
		_salir(i)
		if i > 0:  # la primera ya sonó con el coletazo
			Sonidos.tocar(autor if is_instance_valid(autor) else self, "tambor", -4.0, 1.0 + 0.08 * i)
	for i in salidas:
		if _edad(i) <= DURA + delta:
			_buscar(i)
	_dibujar()
	if _edad(TICKS - 1) > DURA + SE_DESHACE:
		queue_free()


## Cuánto hace que salió esa ola.
func _edad(i: int) -> float:
	return _t - i * SEPARA


## Hasta dónde llegó esa ola, desde la araña.
func lejos(i: int) -> float:
	var s := clampf(_edad(i) / DURA, 0.0, 1.0)
	return lerpf(DESDE, ALCANCE, 1.0 - pow(1.0 - s, 1.6))


## A qué distancia hay algo que las corta.
func _mirar_adelante() -> void:
	_mirado = true
	for zona: Node in get_tree().get_nodes_in_group("objetivos"):
		var n := zona
		while n:
			if n is CollisionObject3D:
				_de_paso.append((n as CollisionObject3D).get_rid())
			n = n.get_parent()
	var choque := _choque(frente * (ALCANCE + 1.0))
	_hasta = choque.length() if choque != Vector3.INF else INF


## Dónde se corta yendo hacia ahí (desde el centro), o INF si llega.
func _choque(hacia: Vector3) -> Vector3:
	var desde := global_position + Vector3.UP * ALTURA_MIRA
	var q := PhysicsRayQueryParameters3D.create(desde, desde + hacia, CAPAS_TAPAN, _de_paso)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or (r.normal as Vector3).y > 0.6:  # una lomita no la corta
		return Vector3.INF
	return (r.position as Vector3) - desde


## Si la ola i está pasando por ese lugar (hacia, desde la araña y en el plano).
func _toca(i: int, hacia: Vector3) -> bool:
	var adelante := hacia.dot(frente)
	var costado := absf(hacia.dot(frente.cross(Vector3.UP)))
	var d := lejos(i)
	return costado <= MEDIO + SOBRA and adelante > d - GRUESO and adelante <= minf(d, _hasta) + SOBRA


func _buscar(i: int) -> void:
	var disco := CylinderShape3D.new()
	disco.radius = lejos(i) + MEDIO + SOBRA
	disco.height = ABAJO + ARRIBA
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = disco
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (ARRIBA - ABAJO) / 2.0)
	q.collision_mask = 4
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var tocados: Array = _tocados[i]
	for r in get_world_3d().direct_space_state.intersect_shape(q, 64):
		var zona := r.collider as ZonaGolpeable
		if not zona or not zona.vida or zona.vida in tocados or zona.vida.actual <= 0.0:
			continue
		if is_instance_valid(autor) and autor.is_ancestor_of(zona):
			continue
		var hacia := zona.global_position - global_position
		hacia.y = 0.0
		if not _toca(i, hacia):
			continue
		if hacia.length() > 0.1 and _choque(hacia) != Vector3.INF:
			continue
		tocados.append(zona.vida)
		var golpe := Golpe.new(dano / TICKS, fuerza, autor if is_instance_valid(autor) else null)
		golpe.corta = true
		golpe.de_lejos = true  # no es la katana: la piedra del sapo no la frena
		golpe.direccion = frente
		golpe.punto = global_position + hacia + Vector3.UP * ALTURA_MIRA
		zona.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)


# ---- dibujo

func _armar(i: int) -> Dictionary:
	var giro := Basis(Vector3.UP, atan2(frente.x, frente.z))
	var ola := AguaTambor.pieza("ola")
	var rastro := AguaTambor.pieza("rastro")
	var corona := AguaTambor.pieza("corona")
	var gotas := AguaTambor.gotas()
	ola.basis = giro
	rastro.basis = giro
	corona.basis = Basis(Vector3.UP, i * 2.1)
	for n: Node3D in [ola, rastro, corona]:
		n.hide()
		add_child(n)
	ola.add_child(gotas)
	return {"ola": ola, "rastro": rastro, "corona": corona, "gotas": gotas}


## Pega la cola: salta la corona, y el tambor y el cuerpo acompañan el golpe.
func _salir(i: int) -> void:
	_olas[i].ola.show()
	_olas[i].rastro.show()
	_olas[i].corona.show()
	_olas[i].gotas.emitting = true
	var arana := autor as Arana
	if not is_instance_valid(arana):
		return
	if arana.tambor:
		arana.tambor.golpear(i)
	if i > 0:
		arana.patas.hundir(0.14)
		get_tree().call_group("camara_accion", "sacudir", 0.12)


func _dibujar() -> void:
	for i in salidas:
		_dibujar_ola(i)
		_dibujar_corona(i)


func _dibujar_ola(i: int) -> void:
	var e := _edad(i)
	var s := clampf(e / DURA, 0.0, 1.0)
	var queda := 1.0 - clampf((e - DURA) / SE_DESHACE, 0.0, 1.0)
	var d := lejos(i)
	queda *= clampf(1.0 - (d - _hasta) / 2.5, 0.0, 1.0)  # la que se chocó se deshace ahí
	var ola: MeshInstance3D = _olas[i].ola
	var rastro: MeshInstance3D = _olas[i].rastro
	var lugar := frente * maxf(minf(d - ATRASO, _hasta - 0.9), 0.3)
	var piso := _piso(lugar)
	ola.visible = queda > 0.0 and absf(piso) <= ESCALON
	rastro.visible = ola.visible
	_olas[i].gotas.emitting = ola.visible and queda > 0.9 and s < 0.95
	if not ola.visible:
		return
	# sigue la inclinación del piso
	var lado := Vector3.UP.cross(frente)
	var ladeo := clampf((_piso(lugar + lado * MEDIO) - _piso(lugar - lado * MEDIO)) / (2.0 * MEDIO), -0.35, 0.35)
	var cuesta := clampf((_piso(lugar + frente * 0.7) - _piso(lugar - frente * 0.7)) / 1.4, -0.35, 0.35)
	var x := (lado + Vector3.UP * ladeo).normalized()
	var z := (frente + Vector3.UP * cuesta).normalized()
	var base := Basis(x, z.cross(x).normalized(), z)
	var alto: float = ALTOS[i] * smoothstep(0.0, 0.5, queda)
	ola.transform = Transform3D(base * Basis.from_scale(Vector3(lerpf(0.72, 1.0, smoothstep(0.0, 0.4, s)), maxf(alto, 0.02), 1.0)), lugar + Vector3.UP * piso)
	AguaTambor.forma(ola, 1.0 - smoothstep(0.0, 0.30, s), maxf(smoothstep(0.70, 1.0, s), 1.0 - queda))
	var largo := clampf(d - DESDE, 0.05, 4.2) * lerpf(0.4, 1.0, queda)
	rastro.transform = Transform3D(base * Basis.from_scale(Vector3(1.0, 1.0, largo)), lugar + Vector3.UP * (piso + 0.10) - z * 0.7)
	AguaTambor.aclarar(rastro, queda * 0.9)


func _dibujar_corona(i: int) -> void:
	var corona: MeshInstance3D = _olas[i].corona
	var s := _edad(i) / CORONA_DURA
	corona.visible = s < 1.0
	if not corona.visible:
		return
	var lugar := -frente * CORONA_ATRAS
	var piso := _piso(lugar)
	var t: float = CORONAS[i]
	corona.position = lugar + Vector3.UP * (piso if absf(piso) < ESCALON else 0.0)
	corona.scale = Vector3(t, t * maxf(1.0 - smoothstep(0.75, 1.0, s), 0.02), t)
	AguaTambor.forma(corona, 1.0 - smoothstep(0.0, 0.32, s), smoothstep(0.35, 1.0, s))


## La altura del piso ahí, respecto de la araña.
func _piso(donde: Vector3) -> float:
	var p := global_position + donde
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y - global_position.y if r else -INF
