extends SceneTree
## Comprueba la arena: nadie se escapa, el escorpión la usa entera y la telaraña engancha en las paredes.
## godot --headless --path juego --script res://pruebas/probar_arena.gd

## Dónde se camina arriba de la rama.
const ALTO_RAMA := 15.0

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func arena(e: Node) -> Arena:
	return e.get_node("Terrario")


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	var arana: Arana = e.get_node("Arana")
	var esc: Node3D = e.get_node("Escorpion")
	var zona := Terrario.INTERIOR
	arana.controlada = false
	arana.corriendo = true
	arana.vida.inmortal = true  # vencida ya no se engancha

	# la araña empuja contra las paredes y las esquinas
	var adentro := true
	for d: Vector2 in [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1)]:
		esc.colocar(Vector3(-d.x, 0, -d.y) * 7.0)
		arana.colocar(Vector3.ZERO)
		arana.direccion = d
		await _esperar(6.0)
		var p := arana.global_position
		if not zona.grow(0.1).has_point(p):  # contra las paredes trepa, pero no se sale
			adentro = false
			print("  araña en ", p)
	_ver("la araña no se escapa caminando contra las paredes", adentro)
	arana.direccion = Vector2.ZERO

	# el escorpión la sigue más allá de lo que medía el terrario
	arana.colocar(Vector3(21, 0, 0))
	esc.colocar(Vector3(-19, 0, 0))
	await _esperar(17.0)
	_ver("el escorpión cruza la arena", esc.global_position.x > 12.0, esc.global_position)
	esc.colocar(Vector3(0, 0, 0))
	arana.colocar(Vector3(18, 0, 18))
	await _esperar(12.0)
	_ver("el escorpión llega cerca de una esquina", esc.global_position.distance_to(arana.global_position) < 8.5, esc.global_position)

	# telaraña a paredes, roca y a cada cosa donde se puede enganchar
	esc.ataca = false  # un golpe en el medio la suelta
	esc.colocar(Vector3(0, 0, 6))
	for meta: Vector3 in [Vector3(26, 7, -6.5), Vector3(-26, 7, -8), Vector3(22.5, 3, -17.5), Vector3(0, 14.5, 0), Vector3(0.35, 16.0, 10.2), Vector3(0, 4.0, -18.2)]:
		arana.colocar(Vector3(4, 0, 4) if meta.y > 7.5 else Vector3(0, 0, -6))
		await _esperar(0.6)
		arana.tirar_telarana(meta)
		var volo := false
		var minimo := INF
		var pego := false
		for i in 400:
			await physics_frame
			volo = volo or arana.en_aire
			minimo = minf(minimo, arana.global_position.distance_to(meta))
			if arana.pegada:  # en lo alto se queda pegada: se suelta para ver dónde cae
				pego = true
				arana.soltarse()
		if meta.y >= 7.0:
			_ver("se queda pegada en %s" % meta, pego)
		_ver("engancha en %s" % meta, volo and minimo < 3.4 and not arana.en_aire and zona.grow(0.2).has_point(arana.global_position), arana.global_position)

	# subir: tela a la pared, encima de cada saliente, y queda parada arriba.
	# A los bajos se llega con la cámara como viene (hasta 3,7 de alto); a los otros, apuntando más arriba.
	for grupo: String in ["Izquierda", "Derecha", "Frente", "Fondo"]:
		for s: Node3D in arena(e).get_node("Modelo/Salientes" + grupo).get_children():
			var techo := arena(e).techo_de(s)
			var afuera: Vector3 = {"Izquierda": Vector3.LEFT, "Derecha": Vector3.RIGHT, "Frente": Vector3.BACK, "Fondo": Vector3.FORWARD}[grupo]
			var pared := s.global_position + afuera * 1.4
			pared.y = 3.65 if techo < 3.0 else minf(techo + 3.5, 16.0)  # abajo de la tapa
			var salida := s.global_position - afuera * (9.0 if techo < 7.0 else 16.0)
			salida.y = 0.0
			if s.name == "Alto":  # de frente lo tapa la rama: se le tira desde el costado
				salida.z += signf(s.global_position.z) * 6.0
			if s.name == "CuevaTecho":  # de frente lo tapa el portal: desde el saliente de al lado
				salida = Vector3(9.5, 2.8, -19.4)
				pared = Vector3(5.0, 5.7, -19.0)
			esc.colocar(-s.global_position * Vector3(0.5, 0, 0.5))
			arana.colocar(salida)
			await _esperar(0.6)
			arana.tirar_telarana(pared)
			await _esperar(2.0)
			if arana.pegada:  # queda pegada a la pared, arriba del saliente: se suelta y cae encima
				arana.soltarse()
				await _esperar(1.5)
			_ver("sube a %s/%s" % [grupo, s.name], not arana.en_aire and absf(arana.global_position.y - techo) < (0.9 if s.name == "CuevaTecho" else 0.3), arana.global_position)
	esc.ataca = true

	# trepar saltando de un saliente al siguiente, subir a la rama, cruzarla y dejarse caer
	esc.colocar(Vector3(0, 0, 8))
	for lado: float in [-1.0, 1.0]:
		arana.colocar(Vector3(24.5 * lado, 2.8, 6 * lado))
		for paso in 2:
			arana.salto.pedir()
			arana.direccion = Vector2(0, -lado)
			await _esperar(0.9)  # a 7,5 de velocidad, un segundo ya se pasa de la punta de la rama
			arana.direccion = Vector2.ZERO
			await _esperar(0.3)
		_ver("salta de un saliente al siguiente", absf(arana.global_position.y - 6.0) < 0.3, arana.global_position)
		# a la rama, desde el piso: tela al costado del tronco
		arana.colocar(Vector3(12 * lado, 0, 6.5 * lado))
		await _esperar(0.6)
		arana.tirar_telarana(Vector3(12 * lado, 14.6, 0.2 * lado))
		await _esperar(2.0)
		_ver("sube a la rama con la telaraña", absf(arana.global_position.y - ALTO_RAMA) < 0.3, arana.global_position)
	arana.colocar(Vector3(-24, ALTO_RAMA, 2.4))
	arana.direccion = Vector2(48, -5).normalized()
	var bajo := INF
	for i in int(7.6 * 120):
		await physics_frame
		bajo = minf(bajo, arana.global_position.y)
	_ver("cruza la rama entera", bajo > ALTO_RAMA - 0.3 and arana.global_position.x > 18.0, "%s, mínimo %.2f" % [arana.global_position, bajo])
	arana.colocar(Vector3(0, ALTO_RAMA, 0))
	arana.direccion = Vector2(0, -1)
	await _esperar(1.5)
	arana.direccion = Vector2.ZERO
	await _esperar(0.5)
	_ver("se baja de la rama al piso", absf(arana.global_position.y) < 0.1 and not arana.en_aire, arana.global_position)

	# el escorpión da la vuelta a la arena por debajo de todo
	esc.ataca = true
	var trabado := 0
	arana.colocar(Vector3(19, 0, 0))
	esc.colocar(Vector3(0, 0, 0))
	for meta: Vector3 in [Vector3(24, 0, 0), Vector3(16, 0, 19), Vector3(-12, 0, 19), Vector3(-24, 0, 0), Vector3(-15, 0, -19), Vector3(0, 0, -16), Vector3(15, 0, -19)]:
		arana.colocar(meta)
		for i in 20 * 120:
			await physics_frame
			if esc.global_position.distance_to(arana.global_position) < 7.6:
				break
		if esc.global_position.distance_to(arana.global_position) > 8.6:
			trabado += 1
			print("  no llegó a ", meta, ": ", esc.global_position)
	_ver("el escorpión no se traba con lo nuevo", trabado == 0)

	# paredes que tapan: se esconden, pero siguen frenando
	var a := arena(e)
	e.get_node("CamaraArana").set_process(false)
	a.despejar_vista(Vector3(0, 5, 28))
	await _esperar(0.1)
	arana.colocar(Vector3(0, 0, 16))
	esc.colocar(Vector3(0, 0, -6))
	arana.direccion = Vector2(0, 1)
	await _esperar(2.0)
	_ver("una pared escondida frena igual", not a.get_node("Modelo/ParedFrente").visible and arana.global_position.z < 21.0, arana.global_position)

	# la rama no tapa: se esconde si está en el medio, y se ve si no molesta o si la araña está arriba
	var rama: GeometryInstance3D = a.get_node("Modelo/Rama/Vista").find_children("*", "MeshInstance3D", true, false)[0]
	var solo_sombra := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	arana.direccion = Vector2.ZERO
	arana.colocar(Vector3(0, 0, -5))
	a.despejar_vista(Vector3(0, 17.5, 1))
	var escondida := rama.cast_shadow == solo_sombra
	a.despejar_vista(Vector3(0, 5, -12))
	var visible := rama.cast_shadow != solo_sombra
	arana.colocar(Vector3(0, ALTO_RAMA, 0))
	a.despejar_vista(Vector3(0, ALTO_RAMA + 3, 8))
	_ver("la rama no tapa a la araña", escondida and visible and rama.cast_shadow != solo_sombra)

	e.free()
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	_ver("la casa conserva su tamaño", Terrario.INTERIOR.size == Vector3(26, 7.2, 17), Terrario.INTERIOR)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
