extends SceneTree
## Con la araña pegada a un jefe, la telaraña va a donde está la mira: al techo o a la pared si apunta ahí, aunque el
## jefe quede en el medio, y al jefe si le apunta a él. Lo que queda atrás de ella, del lado de la cámara, no cuenta.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_tela_mira.gd [-- escorpion|sapo|mantis|gekko]

const JEFES := ["escorpion", "sapo", "mantis", "gekko"]

var fallas := 0
var arana: Arana
var jefe: CharacterBody3D
var cam: CamaraArana
var terrario: Terrario


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _probar() -> void:
	var pedidas := OS.get_cmdline_user_args()
	for nombre: String in JEFES:
		if pedidas and nombre != pedidas[0]:
			continue
		print(nombre)
		var e: Node3D = load("res://terrarios/pelea_%s.tscn" % nombre).instantiate()
		root.add_child(e)
		await _pasar(5)
		arana = e.get_node("Arana")
		jefe = e.get_node(nombre.capitalize())
		cam = e.get_node("CamaraArana")
		terrario = e.get_node("Terrario")
		jefe.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
		jefe.process_mode = Node.PROCESS_MODE_DISABLED
		jefe.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
		jefe.collision_layer = 8
		arana.controlada = false
		arana.vida.inmortal = true
		await _pasar(5)
		await _apuntar()
		await _arriba_y_abajo()
		await _al_lado()
		await _viajar()
		e.queue_free()
		await _pasar(5)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## El lugar libre más cercano al jefe para ese lado.
func _pegada_al_jefe(lado: float) -> Vector3:
	var dir := Vector3(sin(lado), 0, cos(lado))
	for paso in 60:
		var lugar := dir * (1.0 + paso * 0.2)
		if not _ocupado(lugar):
			return lugar
	return Vector3.INF


func _ocupado(lugar: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var choque := arana.get_node("Choque") as CollisionShape3D
	q.shape = choque.shape
	q.transform.origin = lugar + choque.position + Vector3.UP * 0.1
	q.collision_mask = arana.collision_mask
	q.exclude = [arana.get_rid()]
	return not arana.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _poner(donde: Vector3, giro: float, altura: float) -> void:
	arana.global_position = donde
	arana.rotation.y = deg_to_rad(giro) + PI
	cam.giro = giro
	cam.altura = altura
	cam._actual = Vector3(giro, altura, cam.distancia)
	cam.centro = donde + Vector3.UP
	cam._ubicar()
	terrario.despejar_vista(cam.global_position)


## Qué hay en la mira: el jefe por delante de la araña, el jefe por detrás, o el escenario.
func _en_la_mira() -> String:
	var mira := root.get_visible_rect().size * CamaraArana.MIRA
	var desde := cam.project_ray_origin(mira)
	var dir := cam.project_ray_normal(mira)
	var q := PhysicsRayQueryParameters3D.create(desde, desde + dir * 80.0, 8)
	var r := arana.get_world_3d().direct_space_state.intersect_ray(q)
	if not r or r.collider != jefe:
		return "escenario"
	var fijo := arana.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, r.position, 1))
	if fijo and Terrario.INTERIOR.grow(0.5).has_point(desde):
		return ""  # otra cosa tapa al jefe
	var adelante: float = (r.position - arana.global_position).dot(Vector3(dir.x, 0, dir.z).normalized())
	return "jefe" if adelante > 1.0 else ("atras" if adelante < -0.5 else "")


func _tirar() -> TelaranaArana.Hilo:
	arana.telarana.cortar()
	arana.telarana._espera = 0.0
	arana.seda.llenar()
	arana.tirar_a_la_mira()
	return null if arana.telarana._hilos.is_empty() else arana.telarana._hilos.back()


func _apuntar() -> void:
	cam.set_process(false)
	arana.set_physics_process(false)
	arana.telarana.set_physics_process(false)
	var tiros := {"escenario": 0, "atras": 0, "jefe": 0}
	var mal := {"escenario": 0, "atras": 0, "jefe": 0}
	for l in 12:
		var lugar := _pegada_al_jefe(TAU * l / 12.0)
		if not lugar.is_finite():
			continue
		for g in 12:
			for altura: float in [-65.0, -45.0, -30.0, -15.0, 0.0, 12.0]:
				_poner(lugar, g * 30.0, altura)
				var ve := _en_la_mira()
				if ve == "":
					continue
				var h := _tirar()
				tiros[ve] += 1
				if h == null:  # lejísimos no llega: no sale nada
					mal[ve] += int(ve == "jefe")
				else:
					mal[ve] += int((h.contra == jefe) != (ve == "jefe"))
		await physics_frame
	arana.telarana.cortar()
	arana.set_physics_process(true)
	arana.telarana.set_physics_process(true)
	_comprobar(tiros.escenario > 200 and mal.escenario == 0, "pegada al jefe y apuntando al techo o a la pared, va ahí: %d tiros, %d mal" % [tiros.escenario, mal.escenario])
	_comprobar(mal.atras == 0, "con el jefe entre la cámara y ella, no se le pega: %d tiros, %d mal" % [tiros.atras, mal.atras])
	_comprobar(tiros.jefe > 20 and mal.jefe == 0, "apuntándole al jefe, se le pega: %d tiros, %d mal" % [tiros.jefe, mal.jefe])


## Parada al lado de él, tirándosela al cuerpo: no se le sube al lomo, no lo atraviesa y no pega saltitos.
func _al_lado() -> void:
	var mal := []
	var tiros := 0
	for l in 12:
		var lado := TAU * l / 12.0
		var cerca := _pegada_al_jefe(lado)
		if not cerca.is_finite():
			continue
		for lejos: float in [0.1, 0.8]:
			var lugar := cerca + cerca.normalized() * lejos
			if _ocupado(lugar):
				continue
			arana.colocar(lugar)
			arana.rotation.y = lado + PI
			await _pasar(10)
			var antes := arana.global_position
			arana.telarana.cortar()
			arana.telarana._espera = 0.0
			arana.seda.llenar()
			arana.tirar_telarana(Vector3(0, 1.0, 0))
			if arana.telarana._hilos.is_empty() or arana.telarana._hilos.back().contra != jefe:
				continue
			if antes.distance_to(arana.telarana._hilos.back().fin) > 3.5:
				continue
			tiros += 1
			var sube := 0.0
			for i in 90:
				await physics_frame
				sube = maxf(sube, arana.global_position.y - antes.y)
			if sube > 0.3 or arana.global_position.distance_to(antes) > 1.6:
				mal.append([l * 30, lejos, snappedf(sube, 0.01), (arana.global_position - antes).snappedf(0.1)])
	arana.telarana.cortar()
	_comprobar(tiros > 0 and mal.is_empty(), "tirándosela pegada a él, se queda de su lado y en el piso: %d tiros, mal %s" % [tiros, mal])


## Ella bien arriba de él, y él colgado del techo encima de ella: apuntándole se le pega, para cualquier lado que mire.
func _arriba_y_abajo() -> void:
	arana.set_physics_process(false)
	arana.telarana.set_physics_process(false)
	var tiros := 0
	var mal := 0
	for colgado: bool in [false, true]:
		var alto := Terrario.INTERIOR.end.y - 1.0
		jefe.global_transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3.UP * alto) if colgado else Transform3D.IDENTITY
		await _pasar(3)
		for x: float in [-2.0, 0.0, 2.0]:
			for g in 12:
				for altura: float in ([-65.0, -55.0, -45.0] if colgado else [40.0, 55.0, 70.0]):
					_poner(Vector3(x, 0.0 if colgado else alto - 3.0, 0), g * 30.0, altura)
					var mira := root.get_visible_rect().size * CamaraArana.MIRA
					var desde := cam.project_ray_origin(mira)
					var r := arana.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + cam.project_ray_normal(mira) * 60.0, 9))
					if not r or r.collider != jefe:
						continue
					var h := _tirar()
					tiros += 1
					mal += int(not h or h.contra != jefe)
	jefe.global_transform = Transform3D.IDENTITY
	arana.telarana.cortar()
	arana.set_physics_process(true)
	arana.telarana.set_physics_process(true)
	await _pasar(3)
	_comprobar(tiros > 5 and mal == 0, "arriba o abajo de él, apuntándole se le pega: %d tiros, %d mal" % [tiros, mal])


## Tira al techo y a la pared del otro lado del jefe, y él no la tiene que atajar en el viaje.
func _viajar() -> void:
	var tiros := 0
	var mal := []
	for l in 6:
		var lugar := _pegada_al_jefe(TAU * l / 6.0)
		if not lugar.is_finite():
			continue
		for altura: float in [-65.0, -45.0, -30.0, -15.0]:
			for corre: float in [0.0, 60.0, 180.0]:
				arana.soltarse()
				arana.colocar(lugar)
				await _pasar(10)
				_poner(lugar, rad_to_deg(TAU * l / 6.0) + corre, altura)
				if _en_la_mira() == "jefe":
					continue
				var h := _tirar()
				if not h or h.contra == jefe:
					continue
				tiros += 1
				var freno := false
				for i in 360:
					await physics_frame
					for c in arana.get_slide_collision_count():
						if arana._t_vuelo > 0.1 and arana.get_slide_collision(c).get_collider() == jefe and arana.global_position.distance_to(arana._meta_vuelo) > 1.0:
							freno = true
					if not arana._enganchada and not arana.telarana.tirando():
						break
				if freno and not arana.pegada and arana.global_position.y < 3.0:
					mal.append("%d/%d/%d" % [l * 60, corre, altura])
	cam.set_process(true)
	_comprobar(tiros > 10 and mal.is_empty(), "y en el viaje él no la ataja: %d viajes, %d mal %s" % [tiros, mal.size(), mal])
