extends SceneTree
## Trepar caminando: contra una pared se sube, camina por la pared y el techo, y baja.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_trepar.gd

var fallas := 0
var arana: Arana


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await _esperar(0.3)
	arana = casa.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true

	# caminando contra la pared de la derecha se trepa
	arana.colocar(Vector3(22, 0, -1))
	await _esperar(0.5)
	arana.direccion = Vector2(1, 0)
	await _esperar(1.2)
	var n := arana._normal_pared
	_comprobar(arana.pegada and n.x < -0.9, "caminando contra la pared se trepa (normal %s)" % n)
	var cam: CamaraArana = casa.get_node("CamaraArana")
	cam.giro = 0.0  # mirando para otro lado
	arana.direccion = Vector2.ZERO
	await _esperar(2.5)
	var mira := -cam.global_basis.z
	_comprobar(Vector2(mira.x, mira.z).normalized().dot(-Vector2(n.x, n.z)) > 0.85, "sin tocar la cámara, se da vuelta sola mirando la pared")
	arana.direccion = Vector2(1, 0)
	var y0 := arana._punto_pared.y
	var pasos := 0
	var patina := 0.0
	var antes: Array[Vector3] = []
	var quieta: Array[bool] = []
	for p in arana.patas.patas:
		antes.append(p.pos)
		quieta.append(p.t >= 1.0)
	for i in 48:
		await physics_frame
		for k in arana.patas.patas.size():
			var p = arana.patas.patas[k]
			if p.t < 1.0:
				pasos += 1
			elif quieta[k]:
				patina = maxf(patina, antes[k].distance_to(p.pos))
			antes[k] = p.pos
			quieta[k] = p.t >= 1.0
	_comprobar(pasos > 20 and patina < 0.05, "en la pared camina dando pasos, sin deslizar las patas (%d, %.3f)" % [pasos, patina])
	_comprobar(arana._punto_pared.y > y0 + 0.5, "empujando hacia la pared sube (%.1f a %.1f)" % [y0, arana._punto_pared.y])
	# de costado va de costado
	arana.direccion = Vector2(0, 1)
	var z0 := arana._punto_pared.z
	await _esperar(0.5)
	_comprobar(arana.pegada and arana._punto_pared.z > z0 + 0.5, "de costado camina por la pared (z %.1f a %.1f)" % [z0, arana._punto_pared.z])
	# sigue subiendo hasta el techo y pasa al techo
	arana.direccion = Vector2(1, 0)
	await _esperar(3.0)
	_comprobar(arana.pegada and arana._normal_pared.y < -0.9, "arriba pasa al techo (normal %s, altura %.1f)" % [arana._normal_pared, arana._punto_pared.y])
	# camina por el techo, alejándose de la pared
	arana.direccion = Vector2(-1, 0)
	var x0 := arana._punto_pared.x
	await _esperar(1.0)
	_comprobar(arana.pegada and arana._punto_pared.x < x0 - 1.5, "camina por el techo (x %.1f a %.1f)" % [x0, arana._punto_pared.x])
	_comprobar(Terrario.INTERIOR.grow(0.3).has_point(arana.global_position), "sin salirse del terrario %s" % arana.global_position)
	# del techo vuelve a la pared yendo para adelante: queda cabeza abajo y siguiendo para adelante baja
	arana.direccion = Vector2(1, 0)
	var t := 0
	while not (arana.pegada and arana._normal_pared.x < -0.9) and t < 600:
		await physics_frame
		t += 1
	var y1 := arana._punto_pared.y
	_comprobar(arana.pegada and arana._normal_pared.x < -0.9 and arana._pared.basis.z.y < -0.9, "del techo a la pared queda mirando para abajo (frente %s)" % arana._pared.basis.z)
	arana.direccion = Vector2.ZERO  # suelta y vuelve a apretar adelante (la cámara ya mira la pared)
	await _esperar(0.1)
	arana.direccion = Vector2(1, 0)
	await _esperar(0.5)
	_comprobar(arana.pegada and arana._punto_pared.y < y1 - 0.5 and arana._pared.basis.z.y < -0.9, "y apretando adelante sigue bajando (%.1f a %.1f)" % [y1, arana._punto_pared.y])
	# soltándose y atacando en el aire, el golpe sale en caída, cargado por la altura (colgada: probar_colgada.gd)
	arana.direccion = Vector2.ZERO
	var alto := arana._punto_pared.y
	arana.soltarse()
	await physics_frame
	arana.pedir_ataque()
	await _esperar(0.15)
	_comprobar(not arana.pegada and arana.katana.atacando() and arana.katana._cayendo and arana.fuerza_de_caida() > 1.0,
		"se suelta, ataca, y el golpe sale en caída (desde %.1f, fuerza %.2f)" % [alto, arana.fuerza_de_caida()])
	await _esperar(1.5)
	# se suelta y cae
	arana.direccion = Vector2.ZERO
	arana.soltarse()
	await _esperar(2.0)
	_comprobar(not arana.en_aire and not arana.pegada and arana.global_position.y < 0.2, "al soltarse cae al piso")
	# subir y bajar la pared: alejándose de la pared baja hasta el piso
	arana.colocar(Vector3(-22, 0, 1))
	await _esperar(0.5)
	arana.direccion = Vector2(-1, 0)
	await _esperar(1.5)
	_comprobar(arana.pegada and arana._normal_pared.x > 0.9, "también trepa la pared de la izquierda")
	arana.direccion = Vector2(1, 0)
	await _esperar(3.0)
	_comprobar(not arana.pegada and not arana.en_aire, "para atrás baja hasta el piso y se suelta")
	# caminando contra el muñeco no se trepa
	var muneco: Node3D = casa.get_node("Muneco")
	arana.colocar(muneco.global_position + Vector3(-3, 0, 0))
	await _esperar(0.5)
	arana.direccion = Vector2(1, 0)
	await _esperar(1.0)
	_comprobar(not arana.pegada, "contra el muñeco no se trepa")
	arana.direccion = Vector2.ZERO

	# en la arena, contra un saliente bajo se sube encima
	casa.queue_free()
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	arana = e.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	var esc: Node3D = e.get_node("Escorpion")
	esc.set_physics_process(false)
	esc.global_position = Vector3(0, 0, 14)
	var bajo: CSGBox3D = e.get_node("Terrario/Modelo/SalientesIzquierda/Bajo")
	var techo := bajo.global_position.y + bajo.size.y / 2.0
	arana.colocar(Vector3(bajo.global_position.x + 7.0, 0, bajo.global_position.z))
	await _esperar(0.5)
	arana.direccion = Vector2(-1, 0)
	var colgo := false
	for i in 600:  # pasa por abajo del saliente, da la vuelta al borde y se para encima
		await physics_frame
		colgo = colgo or (arana.pegada and arana._normal_pared.y < -0.9)
		if colgo and not arana.pegada and not arana.en_aire:
			break
	arana.direccion = Vector2.ZERO
	await _esperar(0.5)
	_comprobar(colgo, "pasa colgada por abajo del saliente")
	_comprobar(not arana.pegada and absf(arana.global_position.y - techo) < 0.4, "contra un saliente bajo trepa y queda arriba (altura %.1f, saliente %.1f)" % [arana.global_position.y, techo])

	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
