extends SceneTree
## Dos cosas de la telaraña con repisas y puentes en el medio, en los dos terrarios de pelea:
## - si algo le corta el paso a la araña enganchada, el hilo se rompe enseguida (no queda vibrando);
## - apuntando para abajo con un puente o una repisa encima, engancha en el piso y no en el puente.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_tela_trabas.gd [-- escorpion|sapo]

const ESCENAS := ["res://terrarios/pelea_escorpion.tscn", "res://terrarios/pelea_sapo.tscn"]
## Lo más que puede quedar enganchada sin avanzar.
const TOPE_TRABADA := 0.45

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _probar() -> void:
	var pedidas := OS.get_cmdline_user_args()  # con "-- escorpion" o "-- sapo", solo ese
	for ruta: String in ESCENAS:
		if pedidas and not ruta.contains(pedidas[0]):
			continue
		print(ruta.get_file())
		var e: Node3D = load(ruta).instantiate()
		root.add_child(e)
		await _pasar(30)
		var arana: Arana = e.get_node("Arana")
		var jefe: Node3D = e.get_node_or_null("Escorpion") if e.has_node("Escorpion") else e.get_node("Sapo")
		jefe.process_mode = Node.PROCESS_MODE_DISABLED
		arana.controlada = false
		arana.vida.inmortal = true
		await _trabas(arana, e.get_node("Terrario"))
		await _apuntar_abajo(arana, e.get_node("Terrario"), e.get_node("CamaraArana"))
		e.queue_free()
		await _pasar(5)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Lo que cuelga: repisas, ramas y puentes con lugar para la araña debajo.
func _repisas(terrario: Terrario) -> Array[CSGShape3D]:
	var salen: Array[CSGShape3D] = []
	for n: CSGShape3D in terrario.modelo.find_children("*", "CSGShape3D", true, false):
		var nombre := String(n.name)
		if not n.is_root_shape() or not n.use_collision or nombre == "Tapa" or nombre == "Piso" or nombre.begins_with("Pared"):
			continue
		if (n.global_transform * n.get_aabb()).position.y > Arana.ALTO:
			salen.append(n)
	return salen


## Desde el piso, tira a la pared por encima de cada repisa: el cuerpo choca contra ella al subir.
func _trabas(arana: Arana, terrario: Terrario) -> void:
	var tiros := 0
	var peor := 0.0
	var donde := ""
	var trabadas := 0
	for r in _repisas(terrario):
		var caja := r.global_transform * r.get_aabb()
		var medio := caja.get_center()
		var plano := Vector3(medio.x, 0, medio.z)
		var afuera := -plano.normalized()
		for lejos: float in [0.0, 2.0, 4.0]:
			for sube: float in [0.6, 3.0]:
				arana.soltarse()
				if _ocupado(arana, plano + afuera * lejos):
					continue
				arana.colocar(plano + afuera * lejos)
				await _pasar(15)
				var meta := medio - afuera * 1.4
				meta.y = caja.end.y + sube
				arana.tirar_telarana(meta)
				var espera := 0
				while not arana._enganchada and espera < 60:
					await physics_frame
					espera += 1
				if not arana._enganchada:
					continue
				tiros += 1
				# cuánto tiempo pasa enganchada sin acercarse
				var cerca := INF
				var quieta := 0.0
				var mas := 0.0
				var hacia := arana._meta_vuelo
				while arana._enganchada:
					await physics_frame
					if arana._meta_vuelo != hacia:
						hacia = arana._meta_vuelo
						cerca = INF
					var falta := arana.global_position.distance_to(hacia)
					quieta += 1.0 / 120.0
					if falta < cerca - 0.05:
						cerca = falta
						quieta = 0.0
					mas = maxf(mas, quieta)
				trabadas += int(mas > TOPE_TRABADA)
				if mas > peor:
					peor = mas
					donde = "%s, a %.1f, %.1f arriba" % [r.name, lejos, sube]
	_comprobar(tiros > 40 and trabadas == 0, "si algo la traba se rompe el hilo: %d tiros, %d trabadas, lo peor %.2f s (%s)" % [tiros, trabadas, peor, donde])


## Cerca de cada repisa y debajo, mira para abajo desde todos los costados. La telaraña no puede terminar
## en la cara de abajo de nada.
func _apuntar_abajo(arana: Arana, terrario: Arena, cam: CamaraArana) -> void:
	cam.set_process(false)
	arana.set_physics_process(false)
	var tiros := 0
	var mal := {}
	for r in _repisas(terrario):
		var caja := r.global_transform * r.get_aabb()
		var medio := caja.get_center()
		for corre_x: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
			for corre_z: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
				var lugar := Vector3(medio.x + corre_x, 0, medio.z + corre_z)
				if not Terrario.INTERIOR.grow(-Arana.RADIO).has_point(lugar + Vector3.UP * 2.0):
					continue
				if _ocupado(arana, lugar):
					continue
				for g in 8:
					arana.rotation.y = g * TAU / 8.0 + PI  # mira para donde mira la cámara
					for altura: float in [26.0, 45.0, 65.0]:
						_poner(arana, terrario, cam, lugar, g * 45.0, altura)
						if cam.project_ray_normal(root.get_visible_rect().size * CamaraArana.MIRA).y >= 0.0:
							continue
						var punto := arana._punto_apuntado()
						var boca: Vector3 = arana.global_transform * TelaranaArana.BOCA
						var q := PhysicsRayQueryParameters3D.create(boca, boca + (punto - boca).normalized() * TelaranaArana.ALCANCE, 1 | 8)
						var t := arana.get_world_3d().direct_space_state.intersect_ray(q)
						tiros += 1
						if t and t.normal.y < -0.5:
							mal[t.collider.name] = mal.get(t.collider.name, 0) + 1
	arana.set_physics_process(true)
	cam.set_process(true)
	_comprobar(tiros > 500 and mal.is_empty(), "mirando para abajo no engancha en lo de arriba (%d tiros) %s" % [tiros, mal])


## Si parada ahí quedaría metida adentro de algo.
func _ocupado(arana: Arana, lugar: Vector3) -> bool:
	var cuerpo := PhysicsShapeQueryParameters3D.new()
	cuerpo.shape = (arana.get_node("Choque") as CollisionShape3D).shape
	cuerpo.transform.origin = lugar + (arana.get_node("Choque") as Node3D).position + Vector3.UP * 0.1
	cuerpo.collision_mask = arana.collision_mask
	cuerpo.exclude = [arana.get_rid()]
	return not arana.get_world_3d().direct_space_state.intersect_shape(cuerpo, 1).is_empty()


func _poner(arana: Arana, terrario: Arena, cam: CamaraArana, donde: Vector3, giro: float, altura: float) -> void:
	arana.global_position = donde
	cam.giro = giro
	cam.altura = altura
	cam._actual = Vector3(giro, altura, cam.distancia)
	cam.centro = donde + Vector3.UP
	cam._ubicar()
	terrario.despejar_vista(cam.global_position)
