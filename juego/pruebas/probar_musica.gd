extends SceneTree
## La música de los jefes: cada pelea tiene la suya, todas sus capas suenan juntas y se repiten, y entran
## y salen según la pelea (fondo y pulso al empezar, furia en la segunda fase, tercera en la del escorpión,
## el pulso que se va en la segunda del gekko y de la serpiente, tapada en la panza del sapo, apagada cuando el jefe cae).
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_musica.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await process_frame


func _vol(m: Musica, capa: String) -> float:
	return (m._capas[capa] as AudioStreamPlayer).volume_db


func _probar() -> void:
	await process_frame
	for datos in [["escorpion", 4], ["sapo", 3], ["mantis", 3], ["gekko", 3], ["serpiente", 3]]:
		var tema: String = datos[0]
		print(tema)
		var e: Node3D = load("res://terrarios/pelea_%s.tscn" % tema).instantiate()
		root.add_child(e)
		await process_frame
		var m: Musica = e.get_node("Musica")
		var jefe: Node3D = e.jefe
		jefe.process_mode = Node.PROCESS_MODE_DISABLED  # que no pelee: la prueba es la música
		_comprobar(m.tema == tema and m._capas.size() == datos[1], "tiene sus %d capas" % datos[1])
		var largos := m._capas.values().map(func(p: AudioStreamPlayer) -> float: return p.stream.get_length())
		_comprobar(largos.all(func(l: float) -> bool: return absf(l - largos[0]) < 0.01 and l > 20.0), "duran lo mismo %s" % [largos])
		_comprobar(m._capas.values().all(func(p: AudioStreamPlayer) -> bool: return p.playing and p.stream.loop and p.bus == &"Ambiente"),
			"suenan todas, se repiten y van por el bus de la música")
		await _esperar(3.0)
		_comprobar(m.fase == 1 and is_equal_approx(_vol(m, "fondo"), Musica.NIVEL) and is_equal_approx(_vol(m, "pulso"), Musica.NIVEL),
			"sin entrada, la pelea empieza: fondo y pulso arriba")
		_comprobar(_vol(m, "furia") <= Musica.APAGADA, "la furia todavía no")
		if "fase" in jefe:
			jefe.fase = 2
		else:
			jefe.enojado = true
		await _esperar(3.0)
		_comprobar(is_equal_approx(_vol(m, "furia"), Musica.NIVEL), "segunda fase: entra la furia")
		if m.pulso_hasta == 2:
			_comprobar(_vol(m, "pulso") <= Musica.APAGADA, "segunda fase: se va el pulso")
		else:
			_comprobar(is_equal_approx(_vol(m, "pulso"), Musica.NIVEL), "segunda fase: el pulso sigue")
		if m._capas.has("tercera"):
			_comprobar(_vol(m, "tercera") <= Musica.APAGADA, "la tercera todavía no")
			jefe.fase = 3
			await _esperar(3.0)
			_comprobar(is_equal_approx(_vol(m, "tercera"), Musica.NIVEL), "tercera fase: entra la tercera")
		if "fase" in jefe:
			jefe.fase = 1
		else:
			jefe.enojado = false
		await _esperar(0.5)
		_comprobar(is_equal_approx(_vol(m, "furia"), Musica.NIVEL), "no vuelve atrás de fase")
		call_group("ambiente", "tapar", true)
		await _esperar(1.0)
		_comprobar(is_equal_approx(_vol(m, "fondo"), Musica.NIVEL + Musica.TAPADO), "en la panza se oye tapada")
		call_group("ambiente", "tapar", false)
		jefe.vida.agotada.emit()
		await _esperar(Musica.APAGA + 0.5)
		_comprobar(m._capas.values().all(func(p: AudioStreamPlayer) -> bool: return p.volume_db <= Musica.APAGADA), "el jefe cae: se apaga")
		e.queue_free()
		await _esperar(0.2)
	print("FALLAS: %d" % fallas)
	quit(fallas)
