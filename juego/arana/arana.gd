class_name Arana
extends CharacterBody3D
## La araña: recibe hacia dónde ir, se mueve y gira. Las patas se resuelven solas en patas.gd.
## El choque del cuerpo no toca el piso: la altura sale de medir el suelo, así las lomitas no la traban.

@export var velocidad := 4.5
@export var velocidad_correr := 6.0
@export var aceleracion := 22.0
@export var giro := 8.0
## Si es falso, no lee el teclado: la mueve otro código escribiendo en "direccion".
@export var controlada := true
## En la casa se practica: los golpes se sienten, pero no sacan vida.
@export var practica := false

## Hacia dónde ir en el mundo (x, z), largo de 0 a 1.
var direccion := Vector2.ZERO
var corriendo := false
## El enemigo que tiene fijado la cámara, o null. Lo pone camara_arana.gd.
## Mientras haya uno, camina mirándolo; si corre, mira hacia donde corre.
var fijado: Node3D
## Volando enganchada de una telaraña, o cayendo.
var en_aire := false
## Pegada a una pared o al techo, con las patas contra la superficie, después de una telaraña.
## Se suelta con Espacio, con otra telaraña o si la golpean.
var pegada := false
var _con_mando := false

const VELOCIDAD_ENGANCHE := 18.0
const ACELERACION_ENGANCHE := 130.0
const GRAVEDAD := 26.0
## Cuánto queda sin poder hacer nada después de un golpe de lleno.
const ATURDIDA := 0.5
## Con la katana levantada camina a esta parte de su velocidad.
const PASO_EN_GUARDIA := 0.3
## Radio y alto del choque del cuerpo, para frenar justo antes de la pared o el techo.
const RADIO := 1.55
const ALTO := 2.35
## Si la telaraña pega de costado en algo que termina hasta esta altura más arriba, se sube.
const SUBIDA := 2.0
## Qué tan adentro del borde queda parada.
const ADENTRO := 1.2
## Si el piso queda más abajo que esto, se cae en vez de acomodarse.
const ESCALON := 0.9
## Con qué velocidad se despega del borde al caer.
const SOLTARSE := 6.0
## Cayendo con la katana en alto: por dónde pasa la hoja (ejes de la araña) y a qué distancia
## de ahí tiene que haber alguien para bajar el corte. Si no hay nadie, lo baja al llegar al piso.
const HOJA_CAIDA := Vector3(0, 0.6, 1.9)
const ALCANCE_CAIDA := 1.3
## Lo mismo para clavar al que está abajo: qué tan al costado y qué tan abajo puede estar.
const ANCHO_CLAVADA := 1.5
const ALTO_CLAVADA := 1.2
## Ayuda para apuntar la telaraña: si en la mira no engancha, prueba a estas distancias de ella
## (en partes del alto de la pantalla).
const AYUDA_MIRA := [0.03, 0.06, 0.1]
## Se queda pegada a paredes y techos si el punto de la telaraña está al menos así de alto sobre el piso.
## Más abajo, llega y cae al piso como antes.
const ALTURA_PEGARSE := 2.0
## Con qué velocidad se despega al soltarse.
const DESPEGUE := 3.0
## El corte cayendo pega más cuanto más alto venía: a partir de esta altura sobre el piso empieza a
## sumar (un salto común no llega), cada metro más suma esto, y como mucho multiplica por TOPE_CAIDA
## (desde unos 7,7 metros).
const CAIDA_DESDE := 2.0
const CAIDA_POR_METRO := 0.35
const TOPE_CAIDA := 3.0

var _enganchada := false
var _saltando := false
var _meta_vuelo := Vector3.ZERO
var _arriba := Vector3.INF      # a dónde pasa después de llegar al borde
var _t_vuelo := 0.0
var _hueco := Vector3.ZERO      # para qué lado se cae del borde
var _frenada := 0.0
var _pegable := false           # este enganche termina pegada a la superficie
var _cima := 0.0                # lo más alto que estuvo desde que dejó el piso (o la pared)
var _pared := Transform3D.IDENTITY  # dónde quedan las patas: el medio del cuerpo en el punto, panza contra la superficie

@onready var patas: PatasArana = $Patas
@onready var katana: KatanaArana = $Katana
@onready var telarana: TelaranaArana = $Telarana
@onready var desvio: DesvioArana = $Desvio
@onready var salto: SaltoArana = $Salto
@onready var vida: Vida = $Vida
@onready var estamina: EstaminaArana = $Estamina
@onready var seda: SedaArana = $Seda

var _mira := Vector2.ZERO      # hacia dónde sale el golpe o la telaraña
var _mirando := 0.0            # cuánto falta para volver a mirar hacia donde camina
var _aturdida := 0.0


func _ready() -> void:
	add_to_group("aranas")
	katana.cortando.connect(_impulsar)
	telarana.pegada.connect(_enganchar)
	vida.defensa = _defender
	salto.salto.connect(_saltar)
	salto.esquive.connect(_esquivar)
	salto.estamina = estamina
	if controlada:
		_poner_barra()
	vida.inmortal = practica
	vida.golpeada.connect(_al_golpear)


func _physics_process(delta: float) -> void:
	if controlada:
		_leer_controles()
	var d := direccion.limit_length(1.0)
	_aturdida -= delta
	estamina.actualizar(delta)
	seda.actualizar(delta)
	salto.actualizar(delta, not aturdida() and not en_aire and not katana.en_corte())
	var esquivando := salto.esquivando()
	desvio.actualizar(delta, not aturdida() and not en_aire and not esquivando)
	katana.bloqueada = desvio.ocupado() or aturdida() or esquivando or pegada
	katana.en_aire = en_aire
	_cima = maxf(_cima, global_position.y) if en_aire and not pegada else global_position.y
	katana.fuerza_caida = fuerza_de_caida()
	katana.hacia_abajo = en_aire and katana.atacando() and _alguien_abajo()
	katana.esperar = en_aire and not katana.hacia_abajo and not _llega_el_corte()
	katana.actualizar(delta)
	if katana.atacando():
		if not en_aire:
			d *= 0.2
		desvio.bajar()
		patas.enderezar()
	elif aturdida() or esquivando or pegada:
		d = Vector2.ZERO
	elif desvio.activo():
		d *= PASO_EN_GUARDIA
	var meta := Vector3(d.x, 0, d.y) * (velocidad_correr if corriendo else velocidad)
	if pegada:
		velocity = Vector3.ZERO
	elif en_aire:
		_volar(delta, meta)
	elif esquivando:
		velocity = salto.velocidad()
	else:
		velocity = Vector3(velocity.x, 0, velocity.z).move_toward(meta, aceleracion * delta)
	_mirando -= delta
	if not katana.atacando() and _mirando <= 0.0:
		_mira = Vector2.ZERO
		if is_instance_valid(fijado) and vida.actual > 0.0 and not (corriendo and d.length() > 0.05):
			var f := fijado.global_position - global_position
			if Vector2(f.x, f.z).length() > 0.8:
				_mira = Vector2(f.x, f.z).normalized()
	if _mira != Vector2.ZERO:
		d = _mira
	if d.length() > 0.05 and katana.puede_girar():
		var rapidez := giro * (2.0 if _mira != Vector2.ZERO else 1.0)
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.y), 1.0 - exp(-rapidez * delta))
	move_and_slide()
	var suelo := patas.altura_del_suelo()
	if en_aire:
		_revisar_llegada(delta, suelo)
	elif position.y - patas.suelo_debajo() > ESCALON:
		salto.cortar()
		en_aire = true
		_hueco = Vector3(velocity.x, 0, velocity.z).normalized()
	else:
		position.y = lerpf(position.y, suelo + (salto.altura() if esquivando else 0.0), 1.0 - exp(-(40.0 if esquivando else 12.0) * delta))
	if patas.en_aire and not en_aire and not esquivando:
		patas.aterrizar(0.35)
	patas.en_aire = en_aire or esquivando
	patas.pegada = pegada
	patas.pared = _pared
	patas.actualizar(delta, get_real_velocity(), katana.pose(), katana.torso())
	katana.despues_de_mover(patas.katana_en_mundo)


func _poner_barra() -> void:
	var capa := CanvasLayer.new()
	capa.name = "Pantalla"
	var barra := BarraEstamina.new()
	barra.agregar(estamina, Color(0.96, 0.78, 0.26), EstaminaArana.DASH)
	barra.agregar(seda, Color(0.62, 0.84, 1.0), SedaArana.TELARANA)
	capa.add_child(barra)
	var version := Label.new()
	version.text = Version.TEXTO
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.add_theme_font_size_override("font_size", 16)
	version.add_theme_color_override("font_color", Color(1, 0.97, 0.88, 0.85))
	version.add_theme_color_override("font_outline_color", Color(0.106, 0.071, 0.094))
	version.add_theme_constant_override("outline_size", 6)
	version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(version)
	add_child(capa)
	add_child(MenuPausa.new())


## Cuánto multiplica el corte en el aire: según desde qué altura sobre el piso viene cayendo.
func fuerza_de_caida() -> float:
	if not en_aire:
		return 1.0
	return clampf(1.0 + CAIDA_POR_METRO * (_cima - patas.suelo_debajo() - CAIDA_DESDE), 1.0, TOPE_CAIDA)


func mirar_hacia(d: Vector2) -> void:
	_mira = d.normalized()
	_mirando = 0.3


func aturdida() -> bool:
	return _aturdida > 0.0


## Un golpe pasó, entero o frenado: la empuja para atrás. Entero, además la aturde.
func _al_golpear(golpe: Golpe) -> void:
	var frenado := golpe.resultado == Golpe.Resultado.GUARDIA
	var empuje := -global_basis.z
	if golpe.autor is Node3D:
		empuje = global_position - (golpe.autor as Node3D).global_position
	empuje.y = 0.0
	soltarse()
	velocity += empuje.normalized() * (3.0 if frenado else 6.0) * golpe.fuerza
	if frenado:
		return
	katana.cancelar()
	desvio.perder()
	salto.cortar()
	_aturdida = ATURDIDA
	patas.cabecear(0.45)


## Pone a la araña en un lugar, parada y sin nada en curso.
func colocar(lugar: Vector3) -> void:
	global_position = lugar
	velocity = Vector3.ZERO
	en_aire = false
	_enganchada = false
	_saltando = false
	pegada = false
	patas.en_aire = false
	patas.pegada = false
	salto.cortar()
	telarana.cortar()
	estamina.llenar()
	seda.llenar()
	patas.apoyar()


# ---- saltar y esquivar

func _saltar() -> void:
	katana.cancelar()
	desvio.bajar()
	en_aire = true
	_enganchada = false
	_saltando = true
	velocity = Vector3(velocity.x * SaltoArana.AVANCE, SaltoArana.IMPULSO, velocity.z * SaltoArana.AVANCE)


## Sigue mirando a quien tiene cerca, así cae lista para pegar.
func _esquivar() -> void:
	katana.cancelar()
	desvio.bajar()
	katana.apuntar()


func _defender(golpe: Golpe) -> Golpe.Resultado:
	if salto.a_salvo() and golpe.desviable:
		return Golpe.Resultado.IGNORADO
	return desvio.defender(golpe)


# ---- telaraña: engancharse, volar y caer

func _enganchar(punto: Vector3, normal: Vector3, contra: Node3D) -> void:
	pegada = false
	_arriba = Vector3.INF
	if normal.y > 0.5:
		_meta_vuelo = punto
	elif normal.y < -0.5:
		_meta_vuelo = punto + Vector3.DOWN * ALTO
	else:
		_meta_vuelo = punto + normal * RADIO + Vector3.DOWN
		_arriba = _lugar_arriba(punto, normal)
		if _arriba.is_finite():
			_meta_vuelo = Vector3(punto.x, _arriba.y, punto.z) + Vector3(normal.x, 0, normal.z).normalized() * (RADIO + 0.1)
	_pegable = normal.y < 0.5 and not _arriba.is_finite() and not contra is CharacterBody3D \
			and punto.y - _piso_bajo(punto + normal * 0.3) >= ALTURA_PEGARSE
	if _pegable:
		var arriba := normal.normalized()
		var frente := Vector3.UP if arriba.y > -0.5 else global_basis.z  # en la pared, la cabeza para arriba
		frente = (frente - arriba * arriba.dot(frente)).normalized()
		_pared = Transform3D(Basis(arriba.cross(frente), arriba, frente), punto + arriba * 0.05)
	salto.cortar()
	_saltando = false
	_enganchada = true
	en_aire = true
	_t_vuelo = 0.0
	_frenada = 0.0


## Altura del piso debajo de un punto.
func _piso_bajo(punto: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(punto, punto + Vector3.DOWN * 40.0, patas.capas_suelo)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else punto.y - 40.0


func _pegarse() -> void:
	pegada = true
	velocity = Vector3.ZERO
	katana.cancelar()
	desvio.bajar()


## Se despega de la pared o del techo y cae.
func soltarse() -> void:
	if not pegada:
		return
	pegada = false
	velocity = _pared.basis.y * DESPEGUE


## Dónde queda parada encima de lo que tocó de costado, o INF si arriba no hay lugar.
func _lugar_arriba(punto: Vector3, normal: Vector3) -> Vector3:
	var lugar := punto - Vector3(normal.x, 0, normal.z).normalized() * ADENTRO
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	if terrario and not Terrario.INTERIOR.has_point(terrario.to_local(lugar)):
		return Vector3.INF
	var espacio := get_world_3d().direct_space_state
	var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(lugar + Vector3.UP * SUBIDA, lugar, patas.capas_suelo))
	if not r or r.normal.y < 0.7:
		return Vector3.INF
	lugar.y = r.position.y + 0.1
	var choque: CollisionShape3D = $Choque
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.transform = Transform3D(Basis.IDENTITY, lugar + choque.position)
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	return lugar if espacio.intersect_shape(q, 1).is_empty() else Vector3.INF


## En el aire: ya hay alguien al alcance de la katana, o está por tocar el piso.
func _llega_el_corte() -> bool:
	if not katana.atacando():
		return false
	if velocity.y < 0.0 and global_position.y - patas.altura_del_suelo() < 0.5 - velocity.y * 0.08:
		return true
	var hoja := global_transform * HOJA_CAIDA + velocity * 0.07
	for zona: Node3D in get_tree().get_nodes_in_group("objetivos"):
		if not is_ancestor_of(zona) and zona.global_position.distance_to(hoja) < ALCANCE_CAIDA:
			return true
	return false


func _alguien_abajo() -> bool:
	for zona: Node3D in get_tree().get_nodes_in_group("objetivos"):
		if is_ancestor_of(zona):
			continue
		var d := zona.global_position - global_position
		if d.y < 0.5 and -d.y < ALTO_CLAVADA - velocity.y * 0.12 and Vector2(d.x, d.z).length() < ANCHO_CLAVADA:
			return true
	return false


func _volar(delta: float, meta: Vector3) -> void:
	_t_vuelo += delta
	if _enganchada:
		var falta := _meta_vuelo - global_position
		velocity = velocity.move_toward(falta.normalized() * VELOCIDAD_ENGANCHE, ACELERACION_ENGANCHE * delta)
		velocity = velocity.limit_length(falta.length() / delta)
	else:  # cayendo, con un poco de control
		var plano := Vector3(velocity.x, 0, velocity.z).move_toward(meta * (SaltoArana.AVANCE if _saltando else 1.0), 9.0 * delta)
		velocity = Vector3(plano.x, velocity.y - (SaltoArana.GRAVEDAD if _saltando else GRAVEDAD) * delta, plano.z)


func _revisar_llegada(delta: float, suelo: float) -> void:
	if pegada:
		return
	if position.y < suelo:
		position.y = suelo
	if _enganchada:
		if _arriba.is_finite() and global_position.distance_to(_meta_vuelo) < 0.5:
			_meta_vuelo = _arriba
			_arriba = Vector3.INF
			return
		# llega, o algo no la deja avanzar más
		_frenada = _frenada + delta if _t_vuelo > 0.1 and get_real_velocity().length() < 4.0 else 0.0
		if global_position.distance_to(_meta_vuelo) < 0.35 or _frenada > 0.06 or _t_vuelo > 2.0:
			_enganchada = false
			telarana.soltar()
			if _pegable and global_position.distance_to(_meta_vuelo) < 1.0:
				_pegarse()
			else:
				velocity *= 0.25
		return
	if position.y <= suelo + 0.02 and velocity.y <= 0.0:
		en_aire = false
		_saltando = false
		patas.en_aire = false
		patas.aterrizar(clampf(-velocity.y / 14.0, 0.2, 1.0))
		velocity.y = 0.0
		return
	# si cae encima de alguien o de un borde, resbala para el costado
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.5:
			var contra := c.get_collider() as Node3D
			if not contra is CharacterBody3D and contra.get("collision_layer") & patas.capas_suelo:
				var hueco := patas.hacia_el_hueco()
				if hueco != Vector3.ZERO:
					_hueco = hueco
				velocity = _hueco * SOLTARSE
				return
			var lado := global_position - contra.global_position
			lado.y = 0.0
			if lado.length() < 0.05:
				lado = -global_basis.z
			if Vector2(velocity.x, velocity.z).length() < SOLTARSE:
				velocity += lado.normalized() * 40.0 * delta


## Tira una telaraña a un punto del mundo y gira hacia ahí.
func tirar_telarana(destino: Vector3) -> void:
	if katana.atacando() or aturdida() or not seda.alcanza(SedaArana.TELARANA) or not telarana.tirar(destino):
		return
	seda.gastar(SedaArana.TELARANA)
	desvio.bajar()
	var d := destino - global_position
	if Vector2(d.x, d.z).length() > 0.5:
		mirar_hacia(Vector2(d.x, d.z))
	patas.cabecear()


## A dónde apunta el mouse. Con el mando, hacia adelante y arriba.
## A dónde va la telaraña. Con la cámara que sigue a la araña, hacia la mira del centro de la pantalla,
## con el mouse o con el mando (la palanca derecha mueve la cámara). Si justo ahí no engancharía,
## prueba un poco alrededor de la mira y se queda con lo más cercano que sí.
func _punto_apuntado() -> Vector3:
	var terrario := get_tree().get_first_node_in_group("terrario") as Terrario
	var cam := get_viewport().get_camera_3d()
	if not terrario or not cam:
		return global_position + global_basis * Vector3(0, 6, 8)
	var sigue := cam is CamaraArana and (cam as CamaraArana).siguiendo
	if not sigue and not _con_mando:  # vista del terrario entero: donde está la flecha
		var flecha := get_viewport().get_mouse_position()
		return terrario.punto_apuntado(cam.project_ray_origin(flecha), cam.project_ray_normal(flecha))
	var pantalla := get_viewport().get_visible_rect().size
	var mira := pantalla * CamaraArana.MIRA
	var punto := terrario.punto_apuntado(cam.project_ray_origin(mira), cam.project_ray_normal(mira))
	if telarana.llega(punto):
		return punto
	for radio: float in AYUDA_MIRA:
		for i in 8:
			var otro := mira + Vector2.from_angle(TAU * i / 8.0) * radio * pantalla.y
			var p := terrario.punto_apuntado(cam.project_ray_origin(otro), cam.project_ray_normal(otro))
			if telarana.llega(p):
				return p
	return punto


func _input(evento: InputEvent) -> void:
	if evento is InputEventJoypadButton or (evento is InputEventJoypadMotion and absf(evento.axis_value) > 0.3):
		_con_mando = true
	elif evento is InputEventMouse or evento is InputEventKey:
		_con_mando = false


func _impulsar() -> void:
	velocity += global_basis.z * KatanaArana.GOLPES[katana.golpe].impulso


func _leer_controles() -> void:
	var e := Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras")
	var cam := get_viewport().get_camera_3d()
	if Input.is_action_just_pressed("atacar"):
		katana.atacar()
	if Input.is_action_just_pressed("saltar"):
		if pegada:
			soltarse()
		else:
			salto.pedir(_lado_del_dash(e, cam))
	if Input.is_action_just_pressed("desviar"):
		desvio.pedir()
	if Input.is_action_just_pressed("telarana"):
		tirar_telarana(_punto_apuntado())
	corriendo = Input.is_action_pressed("correr")
	direccion = e.rotated(-_frente(cam)) if cam else e


## Espacio con una dirección apretada hace el dash para ese lado de la pantalla (adelante, atrás,
## los costados o en diagonal). Sin dirección salta para arriba. Corriendo para adelante también
## salta, así se puede saltar lejos.
func _lado_del_dash(e: Vector2, cam: Camera3D) -> Vector3:
	if not cam or e.length() < 0.5:
		return Vector3.ZERO
	if Input.is_action_pressed("correr") and -e.y > absf(e.x):
		return Vector3.ZERO
	var hacia := e.rotated(-_frente(cam))
	return Vector3(hacia.x, 0, hacia.y)


## Para qué lado es "adelante" al mover: el de la cámara. Con un enemigo fijado, hacia él,
## así caminando de costado da la vuelta sin irse alejando.
func _frente(cam: Camera3D) -> float:
	if is_instance_valid(fijado):
		var f := fijado.global_position - global_position
		if Vector2(f.x, f.z).length() > 2.0:
			return atan2(-f.x, -f.z)
	return cam.global_rotation.y
