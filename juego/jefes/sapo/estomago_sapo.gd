class_name EstomagoSapo
extends Node3D
## La panza del sapo por dentro. El ácido va sacando vida; para salir hay que cortar la llaga que late.
## Está debajo del terrario, donde no se ve. Mientras la araña está acá, los límites del juego son estos.
## El dibujo: la carne es una sola malla (piso, paredes y techo) que panza.gdshaderinc llena de pliegues; el ácido es el
## charco del medio; y la luz es propia: mientras la araña está adentro el sol se apaga.

signal cortada

## Cuánta vida saca el ácido por segundo.
const ACIDO := 4.0
const LLAGA_VIDA := 45.0
const RADIO := 11.5
const ALTO := 8.0
## Cuánto más allá de los choques está la carne (los pliegues salen hasta 1,2 para adentro), y qué tan lejos de ella queda la cámara.
const HOLGURA := Vector2(1.7, 1.6)
const AIRE_CAMARA := 1.75
## Dónde aparece la araña: con lugar atrás para la cámara, y a la misma distancia de la llaga que siempre (12,7).
const APARECE := Vector3(0, 0, -2.6)
## La carne: cuántas vueltas y cuántos anillos tiene la malla.
const VUELTAS := 200
const ANILLOS := 96
const CARNE := preload("res://jefes/sapo/carne.gdshader")
const BABA := preload("res://jefes/sapo/bola_agua.gdshader")

var adentro := false
var _afuera: AABB          # los límites del terrario, para devolverlos al salir
var _t := 0.0
var _golpeada := 0.0
var _arana: Arana
var _llaga := Node3D.new()
var _bulto := MeshInstance3D.new()
var _vida := Vida.new()
var _sonido: AudioStreamPlayer
var _pus: ShaderMaterial
var _salpica: CPUParticles3D
var _luz_llaga: OmniLight3D
var _sol: DirectionalLight3D


func _ready() -> void:
	_carne()
	_acido()
	_babas()
	_huesos()
	_choques()
	_armar_llaga()
	_sonido = Sonidos.repetido(self, "estomago")
	var alta := _luz(Vector3(-2.5, 6.0, -3.0), Color(1.0, 0.86, 0.80), 0.68, 30.0)
	alta.omni_attenuation = 0.2   # la pintura de la araña corta la luz por la mitad: así le llega en toda la panza
	alta.shadow_enabled = true  # la sombra de la araña la apoya en el piso
	_luz(Vector3(0, 1.1, 0), Color(0.62, 0.95, 0.22), 0.7, 9.0)
	_luz_llaga = _luz(Vector3(0, 2.2, 7.4), Color(1.0, 0.55, 0.18), 1.2, 7.5)
	hide()


func _physics_process(delta: float) -> void:
	if not adentro:
		return
	_t += delta
	_golpeada = maxf(_golpeada - delta * 4.0, 0.0)
	# late como un corazón, y se oye: es lo único que se mueve así ahí adentro, y es lo que hay que cortar
	var pulso := pow(absf(sin(_t * 4.5)), 2.0)
	var late := 1.0 + 0.22 * pulso - 0.25 * _golpeada
	if floorf(_t * 4.5 / PI + 0.6) != floorf((_t - delta) * 4.5 / PI + 0.6):
		Sonidos.tocar(_bulto, "sapo_grave", -5.0, 0.55)
	_bulto.scale = Vector3(late, late, 0.75 * late)
	_pus.set_shader_parameter("golpe", _golpeada)
	_luz_llaga.light_energy = 0.9 + 1.3 * pulso + 1.5 * _golpeada
	if _arana.vida.actual > 0.0 and not _arana.vida.inmortal:
		_arana.vida.actual = maxf(_arana.vida.actual - ACIDO * delta, 0.0)
		if _arana.vida.actual <= 0.0:
			_arana.vida.agotada.emit()


func entrar(arana: Arana) -> void:
	_arana = arana
	adentro = true
	_t = 0.0
	_golpeada = 0.0
	_pus.set_shader_parameter("herida", 0.0)
	_apagar_sol(true)
	show()
	_sonido.play()
	get_tree().call_group("ambiente", "tapar", true)
	_vida.actual = _vida.maxima
	(_llaga.get_node("Zona") as ZonaGolpeable).collision_layer = 4
	_llaga.get_node("Zona").add_to_group("objetivos")
	_afuera = Terrario.INTERIOR
	Terrario.INTERIOR = AABB(global_position + Vector3(-RADIO, 0, -RADIO), Vector3(RADIO * 2, ALTO, RADIO * 2))
	mudar(arana, global_position + APARECE, 0.0)
	CamaraArana.encierro = _camara_adentro
	_mirar(_llaga)
	_plantar_camara()


## El interior del terrario de verdad, mientras Terrario.INTERIOR es el de la panza.
func afuera() -> AABB:
	return _afuera


func salir(lugar: Vector3, angulo: float, sapo: Node3D) -> void:
	adentro = false
	_apagar_sol(false)
	CamaraArana.encierro = Callable()
	hide()
	_sonido.stop()
	get_tree().call_group("ambiente", "tapar", false)
	_llaga.get_node("Zona").remove_from_group("objetivos")
	Terrario.INTERIOR = _afuera
	mudar(_arana, lugar, angulo)
	_mirar(sapo)
	_plantar_camara()


func _exit_tree() -> void:
	if adentro:
		Terrario.INTERIOR = _afuera
		CamaraArana.encierro = Callable()
		_apagar_sol(false)


## Acá abajo no llega el sol: a la araña la alumbran el ácido y la llaga.
func _apagar_sol(si: bool) -> void:
	if si:
		_sol = null
		for sol: DirectionalLight3D in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			if sol.is_visible_in_tree():
				_sol = sol
	if is_instance_valid(_sol):
		_sol.visible = not si


func _luz(lugar: Vector3, color: Color, fuerza: float, alcance: float) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.position = lugar
	luz.light_color = color
	luz.light_energy = fuerza
	luz.omni_range = alcance
	luz.omni_attenuation = 0.6
	add_child(luz)
	return luz


## Cambia a la araña de lugar sin regalarle estamina ni seda.
static func mudar(arana: Arana, lugar: Vector3, angulo: float) -> void:
	var estamina := arana.estamina.actual
	var seda := arana.seda.actual
	arana.katana.cancelar()
	arana.rotation.y = angulo
	arana.colocar(lugar)
	arana.estamina.actual = estamina
	arana.seda.actual = seda


## Si la cámara tenía fijado al sapo (o a la llaga), pasa a lo que ahora hay que cortar.
func _mirar(que: Node3D) -> void:
	for cam in get_tree().get_nodes_in_group("camara_accion"):
		if cam is CamaraArana and cam.fijado:
			cam.fijar(que)


## La cámara no sale nunca de la panza: si el lugar que le toca cae en la carne, se corre para el medio, y lo que pierde
## de distancia lo gana en altura, así no se mete adentro de la araña.
func _camara_adentro(lugar: Vector3) -> Vector3:
	var p := lugar - global_position
	var techo := ALTO + HOLGURA.y - AIRE_CAMARA
	p.y = clampf(p.y, 0.5, techo * 0.93)
	var lejos := Vector2(p.x, p.z).length()
	var sobra := lejos - _ancho_a(p.y, AIRE_CAMARA)
	if sobra > 0.0:
		p.y = minf(p.y + sobra * sobra * 0.12, techo * 0.93)
		var queda := minf(_ancho_a(p.y, AIRE_CAMARA) / lejos, 1.0)
		p.x *= queda
		p.z *= queda
	return global_position + p


## Al cambiar de lugar la cámara va de un salto: si viaja, se ve lo que hay en el medio.
func _plantar_camara() -> void:
	for cam in get_tree().get_nodes_in_group("camara_accion"):
		if cam is CamaraArana:
			cam.plantar()


## A qué distancia del medio está la pared a esa altura: derecha abajo, y se cierra redonda hacia el techo.
static func _ancho_a(y: float, menos := 0.0) -> float:
	var u := clampf(y / (ALTO + HOLGURA.y - menos), 0.0, 1.0)
	return (RADIO + HOLGURA.x - menos) * pow(1.0 - u * u * u, 1.0 / 3.0)


## Una sola malla: del medio del piso a la pared, y de ahí hasta el techo.
## Atrás va una bola oscura, por si entre dos pliegues queda una rendija.
func _carne() -> void:
	var perfil: Array[Vector2] = []      # lejos del medio, y altura
	const PISO := -0.26
	const CURVA := 2.0                   # el rincón entre el piso y la pared es redondo
	var hasta := RADIO + HOLGURA.x - CURVA
	for i in 30:
		perfil.append(Vector2(hasta * i / 30.0, PISO))
	for i in 12:
		var a := PI / 2.0 * i / 12.0
		var y := CURVA * (1.0 - cos(a))
		perfil.append(Vector2(_ancho_a(y) - CURVA * (1.0 - sin(a)), PISO + y))
	var pared := ANILLOS - 42
	for i in pared + 1:
		# parejo a lo largo de la curva, que arriba se acuesta
		var a := PI / 2.0 * i / pared
		var y := lerpf(CURVA, ALTO + HOLGURA.y, sin(a))
		perfil.append(Vector2(_ancho_a(y) if i < pared else 0.0, PISO + y))
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in perfil.size():
		var t := (perfil[mini(i + 1, perfil.size() - 1)] - perfil[maxi(i - 1, 0)]).normalized()
		for j in VUELTAS + 1:
			var a := TAU * j / VUELTAS
			var afuera := Vector3(cos(a), 0, sin(a))
			puntos.append(afuera * perfil[i].x + Vector3.UP * perfil[i].y)
			normales.append(-afuera * t.y + Vector3.UP * t.x)
			if i > 0 and j > 0:
				var k := i * (VUELTAS + 1) + j
				var abajo := k - VUELTAS - 1
				indices.append_array([abajo - 1, k - 1, k, abajo - 1, k, abajo])
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = puntos
	datos[Mesh.ARRAY_NORMAL] = normales
	datos[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var m := ShaderMaterial.new()
	m.shader = CARNE
	_pieza(malla, m)
	var fondo := SphereMesh.new()
	fondo.radius = 20.0
	fondo.height = 40.0
	fondo.flip_faces = true
	var oscuro := StandardMaterial3D.new()
	oscuro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	oscuro.albedo_color = Color("16060e")
	_pieza(fondo, oscuro)


func _pieza(malla: Mesh, m: Material, lugar := Vector3.ZERO) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.position = lugar
	nodo.material_override = m
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return nodo


## El líquido de la panza, como las gotas del agua pero de otro color.
static func _liquido(hondo: Color, claro: Color, maciza: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BABA
	m.set_shader_parameter("agua", hondo)
	m.set_shader_parameter("clara", claro)
	m.set_shader_parameter("maciza", maciza)
	return m


## El charco, con burbujas que se inflan y revientan, y gotitas que saltan.
func _acido() -> void:
	var charco := PlaneMesh.new()
	charco.size = Vector2.ONE * 15.0
	var m := ShaderMaterial.new()
	m.shader = preload("res://jefes/sapo/acido.gdshader")
	_pieza(charco, m, Vector3.UP * 0.02)
	var burbujas := _particulas(_bola(1.0, 2.0, 16), _liquido(Color(0.40, 0.62, 0.08), Color(0.88, 0.98, 0.45), false), 14, 1.7)
	(burbujas.material_override as ShaderMaterial).set_shader_parameter("tiembla", 0.12)
	burbujas.position.y = 0.0
	burbujas.gravity = Vector3.ZERO
	burbujas.scale_amount_min = 0.14
	burbujas.scale_amount_max = 0.48
	var infla := Curve.new()
	infla.add_point(Vector2(0.0, 0.0))
	infla.add_point(Vector2(0.75, 0.9))
	infla.add_point(Vector2(0.95, 1.0))
	infla.add_point(Vector2(1.0, 0.0))
	burbujas.scale_amount_curve = infla
	var saltan := _particulas(_bola(0.5, 1.3, 8), _liquido(Color(0.55, 0.76, 0.12), Color(0.90, 0.98, 0.50), true), 16, 0.6)
	saltan.direction = Vector3.UP
	saltan.spread = 22.0
	saltan.initial_velocity_min = 1.5
	saltan.initial_velocity_max = 3.4
	saltan.gravity = Vector3(0, -11, 0)
	saltan.scale_amount_min = 0.06
	saltan.scale_amount_max = 0.17
	saltan.particle_flag_align_y = true


static func _bola(radio: float, alto: float, lados: int) -> SphereMesh:
	var b := SphereMesh.new()
	b.radius = radio
	b.height = alto
	b.radial_segments = lados
	b.rings = lados / 2
	return b


## Salen de un disco en el piso, si no se le cambia el lugar.
func _particulas(malla: Mesh, m: Material, cuantas: int, dura: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = malla
	p.material_override = m
	p.amount = cuantas
	p.lifetime = dura
	p.lifetime_randomness = 0.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.0
	p.emission_ring_inner_radius = 0.0
	p.emission_ring_radius = 3.9
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


## Hilos de baba que cuelgan del techo, y las gotas que se les caen.
func _babas() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	var m := _liquido(Color(0.80, 0.42, 0.34), Color(1.0, 0.80, 0.66), true)
	for i in 13:
		var a := TAU * (i + azar.randf_range(-0.3, 0.3)) / 13.0
		var lejos := azar.randf_range(3.4, 9.0)
		var techo := (ALTO + HOLGURA.y) * pow(1.0 - pow(lejos / (RADIO + HOLGURA.x), 3.0), 1.0 / 3.0)
		var hilo := _pieza(_hilo(azar.randf_range(1.3, 2.9), azar.randf_range(0.07, 0.13)), m, Vector3(cos(a) * lejos, techo - 0.3, sin(a) * lejos))
		hilo.visibility_range_begin = 6.0  # pegado a la cámara taparía
	var gotas := _particulas(_bola(0.5, 1.6, 8), m, 9, 1.15)
	gotas.position.y = 7.0
	gotas.emission_ring_radius = 6.5
	gotas.gravity = Vector3(0, -10, 0)
	gotas.scale_amount_min = 0.07
	gotas.scale_amount_max = 0.14


## Un hilo que cuelga: ancho donde nace, finito en el medio y con una gota en la punta.
static func _hilo(largo: float, grueso: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LADOS := 8
	const PASOS := 22
	for i in PASOS + 1:
		var u := float(i) / PASOS
		var gota := maxf(1.0 - pow((u - 0.90) / 0.10, 2.0), 0.0)
		var r := grueso * (0.35 + 3.2 * pow(1.0 - u, 5.0) + 1.5 * sqrt(gota)) * (1.0 if i < PASOS else 0.0)
		for j in LADOS + 1:
			var a := TAU * j / LADOS
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(a) * r, -u * largo, sin(a) * r))
			if i > 0 and j > 0:
				var k := i * (LADOS + 1) + j
				for v: int in [k - LADOS - 2, k - LADOS - 1, k, k - LADOS - 2, k, k - 1]:
					st.add_index(v)
	st.generate_normals()
	return st.commit()


## Lo que quedó de otros que se comió, a medio hundir en la orilla. Es solo dibujo: no choca.
func _huesos() -> void:
	for h: Array in [[Vector3(-4.7, 0.05, 2.0), Vector3(0.25, 0.6, 1.35), 1.7], [Vector3(-4.2, 0.12, 2.9), Vector3(0.1, 2.0, 1.75), 1.2],
			[Vector3(4.9, 0.05, -1.4), Vector3(0.3, -0.7, 1.3), 1.5], [Vector3(3.6, 0.0, 3.9), Vector3(-0.5, 0.2, 0.75), 1.6]]:
		var hueso := Node3D.new()
		hueso.position = h[0]
		hueso.rotation = h[1]
		var cana := CylinderMesh.new()
		cana.height = h[2]
		cana.top_radius = 0.13
		cana.bottom_radius = 0.15
		cana.radial_segments = 10
		var partes: Array = [[cana, Vector3.ZERO]]
		for punta: float in [-0.5, 0.5]:
			for lado: float in [-0.12, 0.12]:
				partes.append([_bola(0.19, 0.38, 10), Vector3(lado, h[2] * punta, 0)])
		for parte: Array in partes:
			var p := _pieza(parte[0], EstiloMundo.material("hueso"), parte[1])
			p.reparent(hueso, false)
		add_child(hueso)


func _choques() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	add_child(cuerpo)
	var lado := RADIO * 2.0 + 4.0
	_caja(cuerpo, Vector3(lado, 2, lado), Transform3D(Basis.IDENTITY, Vector3.DOWN))
	_caja(cuerpo, Vector3(lado, 2, lado), Transform3D(Basis.IDENTITY, Vector3.UP * (ALTO + 1.0)))
	for i in 12:
		var giro := Basis(Vector3.UP, TAU * i / 12.0)
		_caja(cuerpo, Vector3(6, ALTO, 2), Transform3D(giro, giro * Vector3(0, ALTO / 2.0, RADIO + 1.0)))


func _caja(cuerpo: Node3D, medida: Vector3, donde: Transform3D) -> void:
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = medida
	forma.shape = caja
	forma.transform = donde
	cuerpo.add_child(forma)


func _armar_llaga() -> void:
	_llaga.name = "Llaga"
	_llaga.position = Vector3(0, 0, RADIO - 1.4)
	_vida.name = "Vida"
	_vida.maxima = LLAGA_VIDA
	_vida.punto_debil = true
	_llaga.add_child(_vida)
	_pus = ShaderMaterial.new()
	_pus.shader = preload("res://jefes/sapo/llaga.gdshader")
	_bulto.mesh = _ampolla(1.35, 3)
	_bulto.position.y = 1.5
	_bulto.set_surface_override_material(0, _pus)
	EstiloComic.agregar_tinta(_bulto, 0, 2.4, 12.0)
	# las chicas de alrededor, que no hace falta cortar
	var chica := _ampolla(1.0, 8)
	var sana := _pus.duplicate()
	for c: Array in [[Vector3(-1.75, 0.75, 0.75), 0.46], [Vector3(-1.5, 2.65, 0.9), 0.36], [Vector3(1.75, 2.2, 0.8), 0.50],
			[Vector3(1.45, 0.5, 0.5), 0.33], [Vector3(0.35, 3.25, 0.8), 0.40], [Vector3(2.5, 1.2, 0.9), 0.28]]:
		var grano := MeshInstance3D.new()
		grano.mesh = chica
		grano.position = c[0]
		grano.scale = Vector3.ONE * c[1]
		grano.set_surface_override_material(0, sana)
		EstiloComic.agregar_tinta(grano, 0, 1.8, 12.0)
		_llaga.add_child(grano)
	_salpica = _particulas(_bola(0.5, 1.4, 8), _liquido(Color(0.98, 0.62, 0.16), Color(1.0, 0.92, 0.55), true), 26, 0.7)
	_salpica.position = _llaga.position + Vector3(0, 1.7, -0.9)
	_salpica.emitting = false
	_salpica.one_shot = true
	_salpica.explosiveness = 0.95
	_salpica.emission_ring_radius = 0.6
	_salpica.direction = Vector3(0, 0.6, -1)
	_salpica.spread = 50.0
	_salpica.initial_velocity_min = 3.0
	_salpica.initial_velocity_max = 8.0
	_salpica.gravity = Vector3(0, -15, 0)
	_salpica.scale_amount_min = 0.10
	_salpica.scale_amount_max = 0.32
	_salpica.particle_flag_align_y = true
	_llaga.add_child(_bulto)
	var zona := ZonaGolpeable.new()
	zona.name = "Zona"
	zona.vida = _vida
	zona.position.y = 1.4
	var forma := CollisionShape3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 1.55
	forma.shape = bola
	zona.add_child(forma)
	_llaga.add_child(zona)
	add_child(_llaga)
	zona.collision_layer = 0
	zona.remove_from_group("objetivos")
	_vida.golpeada.connect(_al_cortarla)
	_vida.agotada.connect(func() -> void: cortada.emit.call_deferred())


func _al_cortarla(_golpe: Golpe) -> void:
	_golpeada = 1.0
	_pus.set_shader_parameter("herida", 1.0 - _vida.actual / _vida.maxima)
	_salpica.restart()


## Una bola despareja, con lomas.
static func _ampolla(radio: float, semilla: int) -> ArrayMesh:
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 0.55
	var st := SurfaceTool.new()
	st.create_from(_bola(radio, radio * 2.0, 32), 0)
	var datos := st.commit_to_arrays()
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	for i in puntos.size():
		var d := puntos[i].normalized()
		puntos[i] *= 1.0 + 0.22 * ruido.get_noise_3dv(d * 2.0)
	datos[Mesh.ARRAY_VERTEX] = puntos
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	st = SurfaceTool.new()
	st.create_from(malla, 0)
	st.generate_normals()
	return st.commit()
