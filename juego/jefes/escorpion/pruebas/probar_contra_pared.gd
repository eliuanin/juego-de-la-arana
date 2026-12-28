extends SceneTree
## La araña empuja al escorpión hacia una esquina o un tronco, corriendo contra él todo el tiempo. Antes lo
## arrastraba hasta meterlo adentro de las rocas, donde quedaba trabado. Ahora no se mete en el escenario,
## sigue atacando y no quedan encimados.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_contra_pared.gd

var fallas := 0


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _probar() -> void:
	change_scene_to_file("res://terrarios/pelea_escorpion.tscn")
	for i in 120 * 10:  # que termine de salir de la cueva
		await physics_frame
	var esc: CharacterBody3D = current_scene.get_node("Escorpion")
	var arana: Arana = current_scene.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	esc.vida.inmortal = true
	var ataques := [0]
	esc.ataco.connect(func(_n: String) -> void: ataques[0] += 1)
	# [hacia dónde la empuja, a qué distancia de ahí arranca él]
	for caso: Array in [["la esquina del fondo", Vector3(26, 0, -21), 16.0], ["la esquina del frente", Vector3(-26, 0, 21), 16.0],
			["el tronco hueco", Vector3(-24.4, 0, 9.4), 11.0]]:
		var esquina: Vector3 = caso[1]
		var hacia := esquina.normalized()
		esc.global_position = esquina - hacia * float(caso[2])
		esc.rotation.y = atan2(-hacia.x, -hacia.z)
		arana.colocar(esc.global_position - hacia * 5.0)
		await physics_frame
		var metido := 0
		var encimados := 0
		ataques[0] = 0
		for i in 120 * 8:
			var d: Vector3 = esc.global_position - arana.global_position
			arana.direccion = Vector2(d.x, d.z).normalized()
			arana.corriendo = true
			await physics_frame
			metido += int(esc._estorba(esc.global_position, esc.rotation.y, esc.CAPA_ESCENARIO))
			encimados += int(esc._estorba(esc.global_position, esc.rotation.y, 2))
		_ver("contra " + caso[0] + ": no se mete en el escenario", metido == 0, "%.2f s adentro" % (metido / 120.0))
		_ver("contra " + caso[0] + ": sigue atacando", ataques[0] >= 2, ataques[0])
		_ver("contra " + caso[0] + ": no quedan encimados", encimados < 120 * 1.5, "%.2f s" % (encimados / 120.0))
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
