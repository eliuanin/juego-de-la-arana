extends SceneTree
## Nada del escenario tapa a la araña: ni de espaldas a una pared, ni atrás de una piedra. Lo escondido se
## sigue pudiendo trepar y enganchar, y lo que la araña tiene adelante no desaparece.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_vista.gd

const AFUERA := {"Izquierda": Vector3.LEFT, "Derecha": Vector3.RIGHT, "Frente": Vector3.BACK, "Fondo": Vector3.FORWARD}
var arana: Arana
var cam: CamaraArana
var terrario: Arena
var fallas := 0


func _initialize() -> void:
	for escena: String in ["pelea_escorpion", "pelea_sapo"]:
		await _probar(escena)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print(("  bien: " if bien else "  FALLA: ") + que + " ", dato)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


## Pone la araña y la cámara (hacia: del lado de la araña en que queda la cámara) y acomoda la vista.
func _poner(donde: Vector3, hacia: Vector3, altura: float) -> void:
	arana.colocar(donde)
	cam.giro = rad_to_deg(atan2(hacia.x, hacia.z))
	cam.altura = altura
	cam._actual = Vector3(cam.giro, altura, cam.distancia)
	cam.centro = donde + Vector3.UP
	cam._ubicar()
	terrario.despejar_vista(cam.global_position)


## Lo que se ve y está justo entre la cámara y la araña.
func _tapando() -> Array:
	var tapan := []
	var cuerpo := arana.global_position + Vector3.UP
	for p in terrario._piezas:
		var pies: Vector3 = p.nodo.to_local(arana.global_position)
		if p.escondida or p.caja.grow(0.1).has_point(p.nodo.to_local(cuerpo)) or pies.y > p.techo.end.y - 0.7:
			continue
		if p.caja.intersects_segment(p.nodo.to_local(cam.global_position), p.nodo.to_local(cuerpo)) != null:
			tapan.append(p.nodo.name)
	return tapan


func _probar(escena: String) -> void:
	print(escena)
	var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
	root.add_child(e)
	await _esperar(0.3)
	arana = e.get_node("Arana")
	cam = e.get_node("CamaraArana")
	terrario = e.get_node("Terrario")
	arana.vida.inmortal = true
	cam.set_process(false)
	var jefe: Node3D = e.jefe
	jefe.process_mode = Node.PROCESS_MODE_DISABLED
	jefe.global_position = Vector3(0, 0, 0)

	var nombres := terrario._piezas.map(func(p) -> StringName: return p.nodo.name)
	var faltan := (terrario.altas + terrario.macizas).filter(func(n: StringName) -> bool: return not n in nombres)
	var vacias := terrario._piezas.filter(func(p) -> bool: return p.caja.size.y < 0.1 or p.techo.size.y < 0.1)
	_ver("cuenta %d piezas, todas con su tamaño" % nombres.size(), faltan.is_empty() and vacias.is_empty(), faltan)

	# por todo el terrario, con la cámara para todos lados
	var dentro := Terrario.INTERIOR.grow(-1.6)
	var tapados := {}
	var vistas := 0
	var x := dentro.position.x
	while x <= dentro.end.x:
		var z := dentro.position.z
		while z <= dentro.end.z:
			for g in 8:
				for altura: float in [5.0, 26.0, 50.0]:
					_poner(Vector3(x, 0, z), Vector3.BACK.rotated(Vector3.UP, TAU * g / 8.0), altura)
					vistas += 1
					for nombre in _tapando():
						tapados[nombre] = tapados.get(nombre, 0) + 1
			z += 2.7
		x += 2.7
	_ver("nada tapa a la araña en %d vistas" % vistas, tapados.is_empty(), tapados)

	var tarde := []
	var de_frente := []
	var parada := []
	for lado: String in AFUERA:
		for s: Node3D in terrario.modelo.get_node("Salientes" + lado).get_children():
			if s.name.begins_with("Cueva"):
				continue
			var techo := terrario.techo_de(s)
			if techo > 11.0:  # más alto que por donde anda la cámara
				continue
			var piso := s.global_position * Vector3(1, 0, 1)
			var a: Vector3 = AFUERA[lado]
			# caminando de espaldas a la pared: se esconde antes de que la cámara llegue al saliente
			var cuando := 0.0
			for paso in 60:
				_poner(piso - a * (16.0 - paso * 0.2), a, 26.0)
				if terrario.escondida(s):
					cuando = absf((s.global_position - cam.global_position).dot(a)) - 1.4
					break
			if cuando < 3.0:
				tarde.append([lado, s.name, cuando])
			# mirando a la pared, el saliente al que va a subir se ve
			_poner(piso - a * 4.0, -a, 26.0)
			if terrario.escondida(s):
				de_frente.append([lado, s.name])
			# parada arriba no desaparece, aunque la cámara quede afuera
			_poner(piso + Vector3.UP * techo, a, 26.0)
			if terrario.escondida(s):
				parada.append([lado, s.name])
	_ver("de espaldas a la pared, cada saliente se va con la cámara a 3 o más de distancia", tarde.is_empty(), tarde)
	_ver("mirando a la pared, se ven", de_frente.is_empty(), de_frente)
	_ver("parada arriba, se ven", parada.is_empty(), parada)

	# lo escondido sigue estando: la telaraña engancha y la araña se para arriba
	var bajo: CSGBox3D = terrario.modelo.get_node("SalientesDerecha/Bajo")
	var frente := bajo.global_position + Vector3.LEFT * 6.0
	frente.y = 0.0
	_poner(frente, Vector3.RIGHT, 26.0)
	_ver("está escondido", terrario.escondida(bajo))
	_ver("y la telaraña lo alcanza", arana.telarana.llega(bajo.global_position))
	var punto := terrario.punto_apuntado(cam.global_position, (arana.global_position - cam.global_position).normalized())
	_ver("la mira pasa de largo lo escondido", punto.distance_to(arana.global_position) < 1.0, punto)
	arana.colocar(Vector3(bajo.global_position.x, bajo.global_position.y + 2.0, bajo.global_position.z))
	await _esperar(1.0)
	_ver("y se puede parar arriba", absf(arana.global_position.y - bajo.global_position.y - bajo.size.y / 2.0) < 0.3, arana.global_position)
	_agarradas()
	e.free()
	await process_frame


## Agarrada a una madera o a una piedra, esa pieza se ve entera o translúcida, pero nunca desaparece.
func _agarradas() -> void:
	var usadas := {}
	var metidas := {}
	var veladas := {}
	var borradas := {}
	var de_mas := {}
	for p in terrario._piezas:
		var mundo: AABB = p.nodo.global_transform * p.caja
		if not p.choca or mundo.end.y < 3.0:
			continue
		var medio := mundo.get_center()
		for lado: Vector3 in [Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var q := PhysicsRayQueryParameters3D.create(medio + lado * (mundo.size.length() + 1.0), medio, 1)
			var r := root.world_3d.direct_space_state.intersect_ray(q)
			if not r or not (r.collider == p.nodo or p.nodo.is_ancestor_of(r.collider)):
				continue
			arana.colocar(r.position + r.normal * 2.0)
			arana._punto_pared = r.position
			arana._normal_pared = r.normal
			arana.pegada = true
			usadas[p.nodo] = true
			# la cámara metida adentro de la madera, sin chocar con ninguna cara
			for hondo: float in [0.1, 0.4, 0.8]:
				terrario.despejar_vista(r.position - r.normal * hondo)
				if not p.escondida:
					metidas[p.nodo] = true
			for g in 8:
				for altura: float in [-20.0, 20.0, 60.0]:
					cam.centro = arana.global_position + Vector3.UP
					cam._actual = Vector3(45.0 * g, altura, cam.distancia)
					cam._ubicar()
					terrario.despejar_vista(cam.global_position)
					if p.escondida:
						(veladas if p.velada else borradas)[p.nodo] = true
					for otra in terrario._piezas:
						if otra.escondida != otra.velada or (otra.escondida and otra.velos.is_empty()):
							de_mas[otra.nodo] = true
						elif otra.velada and otra != p and otra._fuerza > Terrario.VELO_ENTRA:
							de_mas[otra.nodo] = true
			arana.pegada = false
	terrario.despejar_vista(Vector3(0, 6, 0))
	var opacos := []
	for original: Material in terrario._velados:
		var m: ShaderMaterial = terrario._velados[original]
		while m:
			if not "ALPHA = fuerza" in m.shader.code:
				opacos.append(original)
			m = m.next_pass
	_ver("los %d materiales velados son translúcidos de verdad" % terrario._velados.size(), opacos.is_empty(), opacos)
	var quedan := terrario._piezas.filter(func(o) -> bool: return o.velada != o.escondida)
	_ver("agarrada a %d piezas, ninguna se borra (%d quedan translúcidas)" % [usadas.size(), veladas.size()], borradas.is_empty() and veladas.size() > 3, borradas.keys())
	_ver("con la cámara metida adentro, la pieza queda translúcida", metidas.is_empty(), metidas.keys())
	_ver("todo lo que se esconde queda apenas visible", de_mas.is_empty(), de_mas.keys())
	_ver("y vuelve a verse entero lo que ya no tapa", quedan.is_empty())
