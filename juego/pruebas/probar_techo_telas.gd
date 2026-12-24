extends SceneTree
## Muchas telarañas seguidas por el techo, para todos lados: la araña no se queda clavada en el aire ni
## aparece de golpe en otro lugar (antes la rama del medio la empujaba hasta 30 metros).
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_techo_telas.gd [-- pelea_escorpion|pelea_sapo|casa [semilla]]

const VIAJES := 60
## Lo más que puede quedar quieta en el aire, en pasos (0,2 segundos).
const QUIETA := 24
## Lo más que puede moverse en un paso sin estar trepada. Volando a fondo hace 0,15.
const PASO := 1.2
## Lo más que la puede empujar algo en lo alto, en total, por encima de su propia velocidad.
const EMPUJON := 1.0

var fallas := 0


func _initialize() -> void:
	_probar()


func _probar() -> void:
	var pedido := OS.get_cmdline_user_args()
	for escena: String in ["pelea_escorpion", "pelea_sapo", "casa"]:
		if pedido.is_empty() or pedido[0] == escena:
			await _viajes(escena, int(pedido[1]) if pedido.size() > 1 else 5)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _viajes(escena: String, semilla: int) -> void:
	var e: Node3D = load("res://terrarios/%s.tscn" % escena).instantiate()
	root.add_child(e)
	for i in 30:
		await physics_frame
	var arana: Arana = e.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	for nombre: String in ["Escorpion", "Sapo", "Muneco"]:
		if e.has_node(nombre):
			e.get_node(nombre).process_mode = Node.PROCESS_MODE_DISABLED
			e.get_node(nombre).global_position.y = -60
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var zona := Terrario.INTERIOR
	var hechos := 0
	var trabas := 0
	var saltos := 0
	var empujones := 0
	for viaje in VIAJES:
		arana.soltarse()
		var dir := Vector3.RIGHT.rotated(Vector3.UP, azar.randf() * TAU)
		var medio := Vector3(azar.randf_range(-5, 5), 0, azar.randf_range(-5, 5))
		var desde := (medio - dir * 16.0).clamp(zona.position + Vector3(2.5, 0, 2.5), zona.end - Vector3(2.5, 0, 2.5))
		desde.y = 0.0
		if not _entra(arana, desde):  # arranca adentro de una piedra: no vale
			continue
		arana.colocar(desde)
		hechos += 1
		var cada := azar.randi_range(45, 110)
		var lejos := azar.randf_range(5, 14)
		arana.direccion = Vector2(dir.x, dir.z) if azar.randf() < 0.5 else Vector2.ZERO
		var antes := arana.global_position
		var trepada := false
		var quieta := 0
		var empujon := 0.0
		var rapidez := 0.0
		for paso in 480:
			if paso % cada == 0:
				arana.seda.llenar()
				var p := arana.global_position + dir * lejos
				p.y = zona.end.y
				arana.tirar_telarana(p.clamp(zona.position, zona.end))
			await physics_frame
			var ahora := arana.global_position
			quieta = quieta + 1 if arana.en_aire and not arana.pegada and ahora.distance_to(antes) < 0.012 else 0
			# lo que se movió de más, contra lo que quería: así se ve si algo la empuja por la rama
			if not trepada and not arana.pegada and arana.global_position.y > 8.0:
				empujon = maxf(empujon + (ahora.distance_to(antes) - maxf(arana.velocity.length(), rapidez) / 120.0) - 0.004, 0.0)
				if empujon > EMPUJON:
					empujones += 1
					empujon = -INF
			else:
				empujon = 0.0
			rapidez = arana.velocity.length()
			if quieta == QUIETA:
				trabas += 1
				print("    clavada en ", ahora)
			if ahora.distance_to(antes) > PASO and not trepada and not arana.pegada:
				saltos += 1
				print("    de golpe de ", antes, " a ", ahora)
			antes = ahora
			trepada = arana.pegada
	_comprobar(hechos > VIAJES / 2, "%s: %d viajes" % [escena, hechos])
	_comprobar(trabas == 0, "%s: nunca queda clavada en el aire (%d en %d viajes)" % [escena, trabas, hechos])
	_comprobar(saltos == 0, "%s: nunca aparece de golpe en otro lado (%d)" % [escena, saltos])
	_comprobar(empujones == 0, "%s: nada la empuja de costado allá arriba (%d)" % [escena, empujones])
	e.free()
	await process_frame


func _entra(arana: Arana, lugar: Vector3) -> bool:
	var choque: CollisionShape3D = arana.get_node("Choque")
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.transform.origin = lugar + choque.position + Vector3.UP * 0.1
	q.collision_mask = arana.collision_mask
	q.exclude = [arana.get_rid()]
	return arana.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)
