extends SceneTree
## La pecera del sapo con la cámara arriba (la araña en el techo): la lámpara de afuera no se ve y la madera de
## arriba queda translúcida. Con la cámara abajo, todo como siempre.
## godot --headless --path juego --script res://pruebas/probar_pecera_arriba.gd

var fallas := 0


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _probar() -> void:
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	await _esperar(0.5)
	var pecera := current_scene.find_child("Pecera", true, false) as Pecera
	_ver("hay pecera", pecera != null)
	var camara := Camera3D.new()
	current_scene.add_child(camara)
	camara.make_current()
	for n in current_scene.find_children("*", "Node", true, false):  # que la cámara del juego no la mueva
		if n is Camera3D and n != camara:
			n.set_process(false)
			n.set_physics_process(false)

	camara.global_position = pecera.to_global(Vector3(0, 6, 20))
	await _esperar(0.2)
	_ver("con la cámara adentro, la lámpara se ve", Pecera.LAMPARA.all(func(n: String) -> bool: return pecera.malla_de(n).visible))
	_ver("y la madera de arriba, entera", pecera.malla_de("laca_tapa").layers != 0 and not pecera.desde_arriba)

	camara.global_position = pecera.to_global(Vector3(0, pecera.alto + 3.0, 6))
	await _esperar(0.2)
	_ver("con la cámara arriba, la lámpara no se ve", Pecera.LAMPARA.all(func(n: String) -> bool: return not pecera.malla_de(n).visible))
	var velos: Array = Pecera.MADERA_ARRIBA.map(func(n: String) -> Node: return pecera.malla_de(n).get_node_or_null("Velo"))
	_ver("la madera de arriba queda translúcida", Pecera.MADERA_ARRIBA.all(func(n: String) -> bool: return pecera.malla_de(n).layers == 0)
		and velos.all(func(v: Node) -> bool: return v != null and v.visible))
	_ver("la madera de abajo no cambia", pecera.malla_de("laca_negra").layers != 0 and pecera.malla_de("laca_negra").visible)

	# la araña en el techo, con la cámara del juego
	camara.queue_free()
	for n in current_scene.find_children("*", "Node", true, false):
		if n is Camera3D:
			n.set_process(true)
			n.set_physics_process(true)
			n.make_current()
	var arana: Arana = current_scene.get_node("Arana")
	arana.controlada = false
	var jefe: Node3D = current_scene.get_node("Sapo")
	jefe.set("ataca", false)
	jefe.set_physics_process(false)
	arana.colocar(Vector3(-20, 0, 14))
	await _esperar(0.3)
	arana.tirar_telarana(Vector3(-20, Terrario.INTERIOR.end.y, 10))
	await _esperar(2.0)
	var cam := root.get_viewport().get_camera_3d()
	print("  araña en ", arana.global_position, " pegada ", arana.pegada, " cámara en ", cam.global_position)
	_ver("la araña quedó en el techo", arana.pegada and arana.global_position.y > Terrario.INTERIOR.end.y - 4.0)
	_ver("con la araña en el techo, la lámpara no se ve si la cámara queda arriba",
		not pecera.desde_arriba or not pecera.malla_de("lampara").visible, pecera.desde_arriba)

	camara = Camera3D.new()
	current_scene.add_child(camara)
	camara.make_current()
	camara.global_position = pecera.to_global(Vector3(0, 6, 20))
	await _esperar(0.2)
	_ver("al bajar la cámara vuelve todo", pecera.malla_de("lampara").visible and pecera.malla_de("laca_tapa").layers != 0
		and not pecera.malla_de("laca_tapa").get_node("Velo").visible)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
