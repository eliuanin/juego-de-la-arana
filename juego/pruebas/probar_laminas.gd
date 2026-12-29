extends SceneTree
## La leyenda de cada jefe: al entrar tapa todo con el juego quieto, se pasa y empieza la pelea; la segunda vez no sale.
## godot --headless --path juego -s res://pruebas/probar_laminas.gd

func _init() -> void:
	_probar()


func _probar() -> void:
	await process_frame
	Laminas.apagadas = false
	var de_entrada: bool = Ajustes.DE_SIEMPRE["laminas_historia"] == 0.0
	Ajustes.poner("laminas_historia", 1.0)
	var bien := de_entrada
	for cual: String in ["escorpion", "sapo", "mantis", "gekko", "serpiente"]:
		for vez in 2:
			change_scene_to_file("res://terrarios/pelea_%s.tscn" % cual)
			for i in 5:
				await process_frame
			var capa := current_scene.get_node_or_null("Leyenda")
			if vez == 0:
				var ok := capa != null and paused
				if ok:
					var laminas: Laminas = capa.get_child(0)
					ok = laminas.hojas.size() == 3 and laminas.hoja == 0
					laminas.salir()
					await create_timer(1.0).timeout
					ok = ok and not paused and current_scene.get_node_or_null("Leyenda") == null and current_scene.bajada != null
				print(cual, " primera vez: ", "bien" if ok else "MAL")
				bien = bien and ok
			else:
				var ok := capa == null and not paused
				print(cual, " segunda vez: ", "bien" if ok else "MAL")
				bien = bien and ok
	# sin tocar nada pasan solas y entra a la pelea
	Laminas.vistas.clear()
	Engine.time_scale = 10.0
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	for i in 5:
		await process_frame
	await create_timer(30.0, true, false, true).timeout
	var sola := not paused and current_scene.get_node_or_null("Leyenda") == null
	Engine.time_scale = 1.0
	print("pasan solas: ", "bien" if sola else "MAL")
	bien = bien and sola
	print("LAMINAS: ", "BIEN" if bien else "MAL")
	quit(0 if bien else 1)
