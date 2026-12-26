extends SceneTree
## Cargando con el tambor puesto se puede caminar para cualquier lado: las olas salen para donde mira la cámara,
## o hacia el enemigo fijado.
## godot --headless --path juego --script res://pruebas/probar_tambor_apunta.gd

const ARCHIVO := "user://progreso_tambor_apunta.cfg"
var fallas := 0


func _initialize() -> void:
	Progreso.archivo = ARCHIVO
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in roundi(segundos * 120):
		await physics_frame


func _blanco(donde: Vector3) -> ZonaGolpeable:
	var vida := Vida.new()
	vida.maxima = 500.0
	var zona := ZonaGolpeable.new()
	zona.vida = vida
	var forma := CollisionShape3D.new()
	forma.shape = SphereShape3D.new()
	forma.shape.radius = 0.6
	zona.add_child(forma)
	zona.add_child(vida)
	zona.position = donde
	current_scene.add_child(zona)
	return zona


## Carga caminando para ese lado y suelta. Devuelve para dónde salieron las olas y cuánto caminó.
func _cargar(arana: Arana, tecla: String) -> Array:
	arana.estamina.actual = 100.0
	Input.action_press("atacar")
	await _esperar(0.3)
	var desde := arana.global_position
	Input.action_press(tecla)
	await _esperar(1.8)
	var camino := arana.global_position - desde
	Input.action_release("atacar")
	var frente := Vector3.ZERO
	for i in 90:
		await physics_frame
		for n in current_scene.get_children():
			if n is OndaTambor:
				frente = n.frente
	Input.action_release(tecla)
	await _esperar(1.2)
	return [frente, camino]


func _probar() -> void:
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	Progreso.vencer("sapo")
	Progreso.poner_tambor(true)
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(0.6)
	var arana: Arana = current_scene.get_node("Arana")
	var cam := root.get_camera_3d()
	arana.controlada = true
	_ver("tiene el tambor", arana.tambor != null)
	for tecla: String in ["mover_izquierda", "mover_derecha", "mover_atras"]:
		arana.colocar(Vector3(6, 0, 0))
		await _esperar(0.6)
		var mira := -cam.global_basis.z
		mira.y = 0.0
		mira = mira.normalized()
		var r: Array = await _cargar(arana, tecla)
		var grados := rad_to_deg((r[0] as Vector3).angle_to(mira)) if r[0] != Vector3.ZERO else 180.0
		_ver("%s: salen para donde mira la cámara" % tecla, grados < 16.0, "%.1f grados" % grados)
		_ver("  y mientras cargaba caminó para su lado", (r[1] as Vector3).length() > 0.8 and rad_to_deg((r[1] as Vector3).angle_to(mira)) > 60.0, r[1])

	# un enemigo casi en el medio de la pantalla: van derecho a él
	arana.colocar(Vector3(6, 0, 0))
	await _esperar(0.6)
	var f := -cam.global_basis.z
	f.y = 0.0
	f = f.normalized()
	var blanco := _blanco(arana.global_position + f.rotated(Vector3.UP, deg_to_rad(10)) * 9.0 + Vector3.UP)
	await _cargar(arana, "mover_izquierda")
	_ver("caminando de costado le pegan las tres al que tiene enfrente", absf(blanco.vida.actual - 425.0) < 0.01, blanco.vida.actual)
	blanco.queue_free()

	# fijado: van a él aunque camine de costado
	arana.colocar(Vector3(6, 0, 0))
	await _esperar(0.6)
	var otro := _blanco(arana.global_position + f.rotated(Vector3.UP, deg_to_rad(-60)) * 7.0 + Vector3.UP)
	for tecla: String in ["mover_izquierda", "mover_derecha"]:
		otro.vida.actual = 500.0
		arana.fijado = otro
		await _cargar(arana, tecla)
		_ver("fijado, %s: le pegan las tres" % tecla, absf(otro.vida.actual - 425.0) < 0.01, otro.vida.actual)
	DirAccess.remove_absolute(ARCHIVO)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
