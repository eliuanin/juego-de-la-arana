extends SceneTree
## Colgada de la pared, jugando con las teclas y la cámara de verdad: camina mirando para donde va y corta para ahí, haya o no
## alguien cerca. Con uno fijado, corta hacia él.
## godot --headless --path juego --fixed-fps 60 --script res://pruebas/probar_colgada_teclas.gd

var fallas := 0
var arana: Arana
var cam: CamaraArana


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in roundi(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _apretar(tecla: String, segundos: float) -> void:
	Input.action_press(tecla)
	await _esperar(segundos)
	Input.action_release(tecla)


## Toca atacar y devuelve para dónde mira en el momento del corte.
func _cortar() -> Vector3:
	await _apretar("atacar", 0.05)
	await _esperar(0.15)
	var hacia := arana.patas.global_basis.z.normalized() if arana.katana.atacando() else Vector3.ZERO
	await _esperar(0.7)
	return hacia


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_mantis.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	arana = e.get_node("Arana")
	cam = e.get_node("CamaraArana")
	arana.vida.inmortal = true
	var mantis: Node3D = e.get_node("Mantis")
	mantis.process_mode = Node.PROCESS_MODE_DISABLED
	mantis.global_position = Vector3(0, 0, -12)
	for fijado: bool in [false, true]:
		print("-- ", "con la mantis fijada, cerca" if fijado else "sin nadie cerca")
		cam.soltar()
		arana.colocar(Vector3(Terrario.INTERIOR.end.x - 3.0, 0, 3))
		cam.giro = -90.0  # la cámara mira hacia la pared
		await _esperar(0.5)
		Input.action_press("mover_adelante")
		for i in 600:
			await physics_frame
			if arana.pegada and arana._punto_pared.y > 4.0:
				break
		Input.action_release("mover_adelante")
		await _esperar(1.2)
		_ver("trepó", arana.pegada and arana._normal_pared.x < -0.9, arana._punto_pared)
		if fijado:
			mantis.global_position = arana._punto_pared + Vector3(-1.5, -2.5, -2.5)
			cam.fijar(mantis)
			await _esperar(0.3)
			var hacia := await _cortar()
			_ver("corta hacia la mantis", hacia.z < -0.4 and hacia.y < 0.0 and arana.pegada, hacia)
			continue
		_ver("quieta después de subir, corta para arriba", (await _cortar()).y > 0.9)
		for t: Array in [["mover_derecha", Vector3(0, 0, 1)], ["mover_izquierda", Vector3(0, 0, -1)], ["mover_atras", Vector3.DOWN]]:
			await _apretar(t[0], 0.35)
			await _esperar(0.3)
			var mira := arana.patas.global_basis.z.normalized()
			_ver("%s: queda mirando para ahí" % t[0], mira.dot(t[1]) > 0.9 and arana.pegada, mira)
			var corta := await _cortar()
			_ver("  y corta para ahí", corta.dot(t[1]) > 0.9 and arana.pegada, corta)
		Input.action_press("mover_derecha")
		var con_tecla := await _cortar()
		Input.action_release("mover_derecha")
		_ver("apretando para un costado y atacando, corta para ese", con_tecla.z > 0.9 and arana.pegada, con_tecla)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
