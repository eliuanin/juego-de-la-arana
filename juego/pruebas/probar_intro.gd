extends SceneTree
## La intro: pasa las cuatro hojas y entra al terrario. godot --headless -s pruebas/probar_intro.gd

func _init() -> void:
	_probar()


func _probar() -> void:
	await process_frame
	Ajustes.poner("laminas_historia", 1.0)
	var intro: Control = load("res://intro/intro.tscn").instantiate()
	root.add_child(intro)
	current_scene = intro
	await process_frame
	var bien: bool = intro.hoja == 0
	for i in 3:
		intro.seguir()  # completa el pintado
		intro.seguir()  # pasa de hoja
	bien = bien and intro.hoja == 3
	intro.seguir()
	intro.seguir()
	bien = bien and intro.saliendo
	await create_timer(1.5).timeout
	bien = bien and current_scene != null and current_scene.scene_file_path == "res://terrarios/casa.tscn"
	print("INTRO: ", "BIEN" if bien else "MAL")
	quit(0 if bien else 1)
