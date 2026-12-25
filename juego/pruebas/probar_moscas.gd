extends SceneTree
## Las moscas envueltas en seda (la cura) y correr gastando estamina.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_moscas.gd

var arana: Arana
var otro: Node3D
var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _de_nuevo(vida: float, quedan := 3) -> void:
	arana.direccion = Vector2.ZERO
	arana.corriendo = false
	arana.colocar(Vector3(8, 0, 0))
	await _esperar(1.0)
	arana.vida.actual = vida
	arana.moscas.quedan = quedan


## Velocidad media caminando un rato.
func _andar(segundos: float) -> float:
	var antes := arana.global_position
	await _esperar(segundos)
	return antes.distance_to(arana.global_position) / segundos


## Come una mosca pegada: ahí tampoco puede hacer otra cosa, y no se suelta hasta terminar.
func _trepada(donde: String, hacia: Vector3) -> void:
	await _de_nuevo(20.0)
	var alto := Terrario.INTERIOR.end.y
	var destino := Vector3(8, alto, 0) if hacia.y > 0.5 else Vector3(8, alto * 0.5, Terrario.INTERIOR.end.z)
	var r := arana._rayo(Vector3(8, alto * 0.5, 0), destino + hacia * 3.0)
	arana.global_position = Vector3(8, alto * 0.5, 0)
	arana._enganchar(r.position, r.normal, r.collider)
	await _esperar(1.5)
	var pegada := arana.pegada
	arana.vida.actual = 20.0
	var lado := Vector2(-1, 0)
	arana.direccion = lado
	await _esperar(0.3)
	var normal := await _andar(0.3)
	arana.moscas.pedir()
	await _esperar(0.3)
	var lenta := await _andar(0.5)
	_comprobar(pegada and arana.moscas.comiendo() and arana.vida.actual == 20.0, "pegada a %s puede comer" % donde)
	_comprobar(lenta > 0.3 and lenta < normal * 0.35, "  caminando lento (%.1f contra %.1f)" % [lenta, normal])
	var siempre := true
	for i in 80:
		arana.pedir_ataque()
		arana.desvio.pedir()
		arana.salto.pedir(Vector3.RIGHT)
		arana.tirar_telarana(Vector3(0, 1, 0))
		await physics_frame
		siempre = siempre and arana.pegada and not arana.katana.atacando() and not arana.salto.esquivando()
	_comprobar(siempre, "  sin soltarse, atacar ni nada más")
	_comprobar(arana.vida.actual == 60.0 and arana.moscas.quedan == 2, "  y cura igual (%.0f, quedan %d)" % [arana.vida.actual, arana.moscas.quedan])
	arana.direccion = Vector2.ZERO
	await _esperar(1.0)
	_comprobar(arana.pegada and not arana.moscas.comiendo(), "  al terminar sigue pegada")
	arana.moscas.pedir()
	await _esperar(0.4)
	arana.vida.recibir(Golpe.new(10.0, 1.0, otro))
	await _esperar(1.5)
	_comprobar(arana.vida.actual == 50.0 and arana.moscas.quedan == 2 and not arana.pegada, "  un golpe la tira y no pierde la mosca")
	arana.vida.actual = 50.0


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.5)
	arana = e.get_node("Arana")
	otro = e.get_node("Sapo")
	otro.ataca = false
	arana.controlada = false
	_comprobar(arana.moscas.quedan == 3, "la pelea empieza con tres moscas")

	await _de_nuevo(100.0)
	arana.moscas.pedir()
	await _esperar(0.1)
	_comprobar(not arana.moscas.comiendo() and arana.moscas.quedan == 3 and arana.moscas.falta > 0.0, "con la vida llena no gasta ninguna y avisa")

	await _de_nuevo(20.0)
	arana.moscas.pedir()
	await _esperar(1.0)
	_comprobar(arana.vida.actual == 20.0 and arana.moscas.comiendo(), "no cura al toque: primero tiene que comerla")
	await _esperar(0.3)
	_comprobar(arana.vida.actual == 60.0 and arana.moscas.quedan == 2, "cura 40 y queda una menos (%.0f, %d)" % [arana.vida.actual, arana.moscas.quedan])
	await _esperar(0.6)
	_comprobar(not arana.moscas.comiendo() and arana.patas.suelta == 0.0, "termina y vuelve a agarrar la katana")
	for i in 3:
		arana.vida.actual = minf(arana.vida.actual, 70.0)
		arana.moscas.pedir()
		await _esperar(2.0)
	_comprobar(arana.vida.actual == 70.0 and arana.moscas.quedan == 0, "son tres y nada más, y no pasa del máximo (%.0f)" % arana.vida.actual)

	# comiendo no puede hacer nada más
	await _de_nuevo(20.0)
	arana.moscas.pedir()
	await _esperar(0.2)
	var hizo := []
	for i in 100:
		arana.katana.atacar()
		arana.desvio.pedir()
		arana.salto.pedir(Vector3.RIGHT if i % 2 else Vector3.ZERO)
		arana.tirar_telarana(Vector3(12, 5, 0))
		await physics_frame
		if arana.katana.atacando(): hizo.append("atacar")
		if arana.desvio.activo(): hizo.append("parry")
		if arana.salto.esquivando(): hizo.append("dash")
		if arana.en_aire: hizo.append("salto o telaraña")
	_comprobar(hizo.is_empty() and arana.moscas.comiendo(), "comiendo no ataca, ni parry, ni dash, ni salta, ni telaraña %s" % [hizo])
	_comprobar(arana.seda.actual == SedaArana.MAXIMO, "ni gasta la seda")
	await _esperar(1.5)
	arana.katana.atacar()
	await _esperar(0.1)
	_comprobar(arana.katana.atacando(), "después vuelve a atacar")

	await _de_nuevo(20.0)
	arana.direccion = Vector2(-0.3, 1).normalized()
	await _esperar(0.3)
	var normal := await _andar(0.4)
	await _de_nuevo(20.0)
	arana.direccion = Vector2(-0.3, 1).normalized()
	arana.corriendo = true
	arana.moscas.pedir()
	await _esperar(0.5)
	var lenta := await _andar(1.0)
	_comprobar(lenta > 0.5 and lenta < normal * 0.35, "comiendo camina lento, aunque apriete correr (%.1f contra %.1f)" % [lenta, normal])

	# si la golpean
	await _de_nuevo(50.0)
	arana.moscas.pedir()
	await _esperar(0.8)
	arana.vida.recibir(Golpe.new(10.0, 1.0, otro))
	await _esperar(1.5)
	_comprobar(arana.vida.actual == 40.0 and arana.moscas.quedan == 3 and not arana.moscas.comiendo(), "un golpe la corta: no cura, pero no pierde la mosca")
	arana.vida.actual = 5.0
	arana.moscas.pedir()
	await _esperar(0.5)
	arana.vida.recibir(Golpe.new(50.0, 1.0, otro))
	await _esperar(2.0)
	arana.moscas.pedir()
	await _esperar(2.0)
	_comprobar(arana.vida.actual == 0.0, "muerta no se cura")

	await _trepada("la pared", Vector3(0, 0, 1))
	await _trepada("el techo", Vector3(0, 1, 0))

	# correr
	await _de_nuevo(100.0)
	arana.direccion = Vector2(0, 1)
	arana.corriendo = true
	await _esperar(0.4)
	var rapida := await _andar(0.4)
	_comprobar(rapida > normal * 1.5, "corriendo va bastante más rápido (%.1f contra %.1f)" % [rapida, normal])
	_comprobar(arana.estamina.actual < 90.0, "y gasta estamina (queda %.0f)" % arana.estamina.actual)
	arana.direccion = Vector2.ZERO
	await _esperar(3.0)
	_comprobar(arana.estamina.actual == EstaminaArana.MAXIMO, "quieta con Shift apretado no gasta")
	arana.estamina.actual = 6.0
	arana._corriendo = true
	arana.global_position = Vector3(8, 0, -4)
	arana.direccion = Vector2(0, 1)
	await _esperar(0.8)
	var cansada := await _andar(0.4)
	_comprobar(absf(cansada - normal) < 0.4, "sin estamina sigue caminando (%.1f)" % cansada)
	arana.global_position = Vector3(8, 0, -4)
	await _esperar(1.2)
	_comprobar(not arana._corriendo and arana.estamina.actual > 20.0, "y no vuelve a correr sola a los tirones: hay que soltar Shift")
	arana.corriendo = false
	await _esperar(0.05)
	arana.corriendo = true
	await _esperar(0.05)
	_comprobar(arana._corriendo, "al volver a apretar, corre")

	e.queue_free()
	await process_frame
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await _esperar(0.3)
	arana = casa.get_node("Arana")
	arana.controlada = false
	arana.moscas.pedir()
	await _esperar(0.5)
	_comprobar(arana.moscas.comiendo(), "en la casa se puede practicar con la vida llena")
	await _esperar(1.5)
	_comprobar(arana.moscas.quedan == 3, "y ahí no se gastan")
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
