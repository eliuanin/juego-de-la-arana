class_name OndaRecta
extends Node3D
## La ola del tambor: sale derecho hacia donde estaba parada la araña, y no dobla. Es un muro de agua que se abre a medida
## que avanza: más alta que un salto y más ancha que un dash, y el arranque del dash no salva de ella. Se contesta con F
## (pedido de DrSaper). Lo otro que sirve es ponerse atrás de una piedra.
## Si la araña está trepada, va por el aire en línea recta hasta ahí.
## Se ve como las olas del coletazo de la araña (trofeos/agua_tambor.gd), en grande.
## Al terminar revienta en espuma (salpicadura.gd); eso es solo dibujo y ya no pega.
## Contra una pared, o algo que le tape más de la mitad, termina. A lo finito (un farol) lo rodea y sigue, pero justo
## atrás de eso la araña queda a cubierto igual.
## El eco del tambor: las del golpe doble que llegan al vidrio rebotan una vez y vuelven, un golpe
## después, para el otro lado. Las piedras y los faroles no hacen eco.

const VELOCIDAD := 32.0
## Con qué se choca: el terrario, los estorbos (piedras, faroles, torii) y lo que hay para trepar.
const CAPAS_FRENAN := 1 | 8 | 16
## A qué altura de la onda mira si se choca: lo que está más abajo no la frena.
const ALTURA_CHOQUE := 0.45
## Medio ancho de lo que se ve al salir del tambor y ya abierta, en cuánto recorrido se abre, y cuánto le suma el cuerpo de la araña.
const MEDIO_NACE := 3.4
const MEDIO := 6.5
const ABRE_EN := 14.0
const CUERPO := 0.6
## El salto de la araña sube 2,4.
const ALTO := 3.6
## Cuánto pega para adelante y para atrás de la cresta.
const GRUESO := 1.6
## Qué parte del ancho le tienen que tapar para que se corte, y hasta qué distancia adelante lo mira.
const SE_CORTA := 0.5
const MIRA := 5.0
const LARGO := 60.0
## La ola modelada mide 1,4 de medio ancho y 1,7 de alto: acá se ajusta para que se vea hasta donde pega.
const MODELO_MEDIO := 1.4
const TAMANO := Vector2(ALTO / 1.7, 1.9)  # alto y grueso
## Cuánto tarda en levantarse, y el largo de las rayas que deja en el piso.
const NACE := 0.14
const ESTELA := 5.5
## Cuánto después de llegar al vidrio sale el eco.
const ECO_TARDA := 0.3
## A esta distancia del vidrio, lo que la frena cuenta como el vidrio (el piso sube un poco contra el borde).
const ECO_BORDE := 2.5

var dano := 10.0
var fuerza := 0.8
var ambar := false
var autor: Node3D
var direccion := Vector3.FORWARD
## Si al llegar al vidrio rebota (una sola vez: el eco ya no rebota).
var eco := false
var es_eco := false

var _paso := false
var _recorrido := 0.0
var _rodeados: Array[RID] = []   # lo que le quedó chico para frenarla
var _t := 0.0
var _ola: MeshInstance3D
var _rastro: MeshInstance3D


func _ready() -> void:
	look_at(global_position + direccion, Vector3.UP if absf(direccion.y) < 0.98 else Vector3.RIGHT)
	_ola = AguaTambor.pieza("ola", ambar)
	_ola.rotation.y = PI  # el modelo avanza hacia +Z
	var gotas := AguaTambor.gotas(ambar)
	_ola.add_child(gotas)
	add_child(_ola)
	gotas.emitting = true  # recién adentro de la escena
	_rastro = AguaTambor.pieza("rastro", ambar)
	_rastro.rotation.y = PI
	_rastro.position = Vector3(0, 0.10, 0.6)
	_rastro.visible = absf(direccion.y) < 0.15  # las rayas son del piso
	add_child(_rastro)
	_dibujar()


func _process(delta: float) -> void:
	_t += delta
	_dibujar()


## Se levanta al salir y después va viva: sube y baja un poco, como empujada desde atrás.
func _dibujar() -> void:
	var crece := smoothstep(0.0, NACE, _t)
	AguaTambor.forma(_ola, 1.0 - crece + 0.10 * crece * (0.5 - 0.5 * cos(_t * 17.0)), 0.0)
	var lados := _lados()
	var medio := (lados.x + lados.y) / 2.0
	_ola.position.x = (lados.y - lados.x) / 2.0
	_ola.scale = Vector3(medio / MODELO_MEDIO * lerpf(0.6, 1.0, crece), TAMANO.x, TAMANO.y)
	_rastro.position.x = _ola.position.x
	_rastro.scale = Vector3(medio / 1.3, 1.0, clampf(_recorrido, 0.05, ESTELA))


## Hasta dónde llega para su izquierda (-X) y para su derecha: se va abriendo, sin salirse del vidrio.
func _lados() -> Vector2:
	var medio := lerpf(MEDIO_NACE, MEDIO, smoothstep(0.0, ABRE_EN, _recorrido))
	return Vector2(minf(medio, _hasta_el_vidrio(-global_basis.x)), minf(medio, _hasta_el_vidrio(global_basis.x)))


func _hasta_el_vidrio(hacia: Vector3) -> float:
	var terrario := get_tree().get_first_node_in_group("terrario") as Terrario
	var local := global_position - terrario.global_position
	var zona := Terrario.INTERIOR
	var lejos := INF
	for eje: int in [0, 2]:
		if absf(hacia[eje]) > 0.01:
			lejos = minf(lejos, ((zona.end if hacia[eje] > 0.0 else zona.position)[eje] - local[eje]) / hacia[eje])
	return maxf(lejos, 0.3)


## Se acabó: se deshace en el lugar.
func _reventar() -> void:
	Salpicadura.ola(get_parent(), _ola.global_transform, ambar)
	queue_free()


func _physics_process(delta: float) -> void:
	var antes := global_position
	var choque := _choque(antes, antes + direccion * VELOCIDAD * delta)
	if choque and _la_rodea(choque):
		choque = {}
	global_position = choque.position - Vector3.UP * ALTURA_CHOQUE if choque else antes + direccion * VELOCIDAD * delta
	_recorrido += VELOCIDAD * delta
	if not _paso:
		_buscar(antes)
	if is_queued_for_deletion():
		return
	var terrario := get_tree().get_first_node_in_group("terrario") as Terrario
	var local := global_position - terrario.global_position
	var vidrio := _junto_al_vidrio(local)
	if choque:
		# contra el vidrio, o contra el borde del piso que sube junto al vidrio
		if vidrio != Vector3.ZERO:
			_hacer_eco(vidrio)
		elif _es_pared(choque.collider):
			_hacer_eco(choque.normal)
		_reventar()
		return
	if _recorrido > LARGO or not Terrario.INTERIOR.grow(0.5).has_point(local):
		if _recorrido <= LARGO:
			_hacer_eco(vidrio)
		_reventar()


## Si está a menos de ECO_BORDE del vidrio, hacia dónde mira ese vidrio (hacia adentro); si no, cero.
func _junto_al_vidrio(local: Vector3) -> Vector3:
	var z := Terrario.INTERIOR
	var n := Vector3.ZERO
	if local.x > z.end.x - ECO_BORDE:
		n.x = -1.0
	elif local.x < z.position.x + ECO_BORDE:
		n.x = 1.0
	if local.z > z.end.z - ECO_BORDE:
		n.z = -1.0
	elif local.z < z.position.z + ECO_BORDE:
		n.z = 1.0
	return n.normalized()


## Una pared del terrario: el vidrio, o las paredes de la arena.
func _es_pared(cuerpo: Object) -> bool:
	return cuerpo is Node and (Terrario.es_vidrio(cuerpo) or String((cuerpo as Node).name).begins_with("Pared"))


## Rebota en el vidrio: un rato después sale otra igual, para el otro lado.
func _hacer_eco(normal: Vector3) -> void:
	normal.y = 0.0
	if not eco or es_eco or absf(direccion.y) > 0.15 or normal.length() < 0.5:
		return
	normal = normal.normalized()
	var vuelta := direccion.bounce(normal)
	vuelta.y = 0.0
	var otra := OndaRecta.new()
	otra.dano = dano
	otra.fuerza = fuerza
	otra.ambar = ambar
	otra.autor = autor
	otra.es_eco = true
	otra.direccion = vuelta.normalized()
	otra.position = Vector3(global_position.x, global_position.y, global_position.z) + normal * 0.8
	var padre := get_parent()
	padre.get_tree().create_timer(ECO_TARDA, false, true).timeout.connect(func() -> void:
		if is_instance_valid(padre):
			padre.add_child(otra)
			Sonidos.tocar(otra, "sapo_tambor", -6.0, 0.8)
		else:
			otra.free())


## Lo primero que se interpone entre donde estaba y donde va a estar, sin contar al sapo.
func _choque(desde: Vector3, hasta: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(desde + Vector3.UP * ALTURA_CHOQUE, hasta + Vector3.UP * ALTURA_CHOQUE, CAPAS_FRENAN)
	q.exclude = _sin_contar()
	return get_world_3d().direct_space_state.intersect_ray(q)


func _sin_contar() -> Array[RID]:
	var lista := _rodeados.duplicate()
	if autor is CollisionObject3D:
		lista.append((autor as CollisionObject3D).get_rid())
	return lista


## Si eso con lo que chocó en el medio es demasiado finito para frenarla. Las paredes la frenan siempre.
func _la_rodea(choque: Dictionary) -> bool:
	if not choque.collider or int(choque.collider.get("collision_layer")) & 1:
		return false
	var lados := _lados()
	var tapados := 0
	for i in 7:
		var corrido := global_basis.x * lerpf(-lados.x, lados.y, (i + 0.5) / 7.0)
		tapados += int(not _choque(global_position + corrido, global_position + corrido + direccion * MIRA).is_empty())
	if tapados >= 7 * SE_CORTA:
		return false
	_rodeados.append(choque.rid)
	return true


## Si entre la araña y de donde vino la ola hay algo que la tapa.
func _a_cubierto(arana: Arana) -> bool:
	var cuerpo := arana.global_position + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(cuerpo, cuerpo - direccion * _recorrido, 8 | 16)
	if autor is CollisionObject3D:
		q.exclude = [(autor as CollisionObject3D).get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _buscar(antes: Vector3) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	if not arana:
		return
	var cerca := Geometry3D.get_closest_point_to_segment(arana.global_position, antes, global_position)
	var d := arana.global_position - cerca
	var lados := _lados()
	var costado := d.dot(global_basis.x)
	if absf(d.dot(direccion)) > GRUESO or costado < -lados.x - CUERPO or costado > lados.y + CUERPO or d.y > ALTO or d.y < -2.0:
		return
	if _a_cubierto(arana):
		return
	_paso = true
	var golpe := Golpe.new(dano, fuerza, autor)
	golpe.direccion = direccion
	golpe.pasa_el_dash = true
	golpe.punto = arana.global_position + Vector3.UP * 0.6
	arana.vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)
	if golpe.resultado != Golpe.Resultado.IGNORADO:
		_reventar()
