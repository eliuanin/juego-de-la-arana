extends SceneTree
## Una pelea entera sin que nadie lo toque: en qué se le va el tiempo, que use todos los ataques, que no se quede arriba sin
## atacar, que nunca se salga ni se trabe, y que si ella se queda colgada la vaya a buscar.
## godot --headless --path juego --fixed-fps 60 --script res://jefes/gecko/pruebas/probar_pelea_gecko.gd -- semilla

const TODOS := ["ronda", "barrida", "embestida", "pendulo", "pesca", "salto", "chasquidos"]
var TICS := Engine.physics_ticks_per_second
var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print(("bien   " if bien else "FALLA  ") + que + ("" if bien else "  " + str(dato)))
	fallas += int(not bien)


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_gecko.tscn").instantiate()
	root.add_child(e)
	await physics_frame
	var arana: Arana = e.get_node("Arana")
	var gecko: Gecko = e.get_node("Gecko")
	var a := OS.get_cmdline_user_args()
	gecko.azar.seed = int(a[0]) if a else 1
	var azar := RandomNumberGenerator.new()
	azar.seed = gecko.azar.seed
	arana.controlada = false
	arana.vida.maxima = 100000.0
	arana.vida.actual = 100000.0
	gecko._bajar(arana.global_position)
	var hizo := {}
	var tiempo := {}
	var antes := ""
	var arriba := 0.0
	var peor := 0.0
	var afuera := 0
	var colgada := false
	var la_alcanzo := false
	var zona := Terrario.INTERIOR.grow(0.05)
	var cuelga := TICS * 75  # cuándo se cuelga ella: elige al azar, así que se le da más tiempo si le falta algún ataque
	var i := -1
	while i < cuelga + TICS * 35:
		i += 1
		if i == cuelga and i < TICS * 165 and not hizo.has_all(TODOS):
			cuelga += TICS
		await physics_frame
		Engine.time_scale = 1.0  # sin las pausas de los golpes, que acá no pasa el tiempo
		tiempo[gecko.estado] = tiempo.get(gecko.estado, 0) + 1
		var ahora := gecko.combate.nombre if gecko.estado == "ataque" else ""
		if ahora and ahora != antes:
			hizo[ahora] = hizo.get(ahora, 0) + 1
		antes = ahora
		arriba = 0.0 if ahora or gecko.cara == Vector3.UP else arriba + 1.0 / TICS
		peor = maxf(peor, arriba)
		afuera += int(not zona.has_point(gecko.global_position) or absf(gecko.global_basis.determinant()) < 0.5)
		if i < cuelga:  # pasea por el piso
			if i % (TICS * 6) == 0:
				arana.soltarse()  # caminando contra una pared se trepa sola
			if i % 100 == 0:
				arana.direccion = Vector2.from_angle(azar.randf() * TAU) if azar.randf() < 0.7 else Vector2.ZERO
		elif not arana.pegada and not arana.en_aire and i % TICS == 0:
			arana.direccion = Vector2.ZERO
			arana.tirar_telarana(Vector3(arana.global_position.x, 7.0, Terrario.INTERIOR.position.z))
		if arana.pegada:
			colgada = true
			la_alcanzo = la_alcanzo or gecko.estado == "ataque" and gecko.combate.nombre == "ronda" and gecko.cara.y < 0.5
	print(hizo, " ", tiempo)
	for cual: String in TODOS:
		_ver("hace %s" % cual, hizo.has(cual), hizo)
	_ver("nunca pasa más de 5 segundos arriba sin atacar", peor < 5.0, peor)
	_ver("nunca se sale", afuera == 0, afuera)
	_ver("ella llegó a colgarse", colgada)
	_ver("y él la fue a buscar a la pared", la_alcanzo)
	_ver("sigue en juego", gecko.estado != "" and gecko.vida.actual > 0.0)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
