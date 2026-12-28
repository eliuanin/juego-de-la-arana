extends SceneTree
## La araña nunca queda atrapada adentro del sapo: si se mete abajo de la panza o entre las patas (con un dash,
## cayéndole encima, o porque sí), él la escupe enseguida para afuera. Caminando contra él no la mueve.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/sapo/pruebas/probar_adentro_sapo.gd

var fallas := 0
var sapo: Node3D
var arana: Arana


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


## Cuánto tiempo (en s) estuvo metida adentro del sapo durante ese rato, y si terminó afuera y adentro del vidrio.
func _mirar(segundos: float) -> Array:
	var adentro := 0
	for i in int(segundos * 120):
		await physics_frame
		adentro += int(sapo.adentro_del_cuerpo(arana.global_position))
	var zona := Terrario.INTERIOR.grow(0.2)
	var t: Node3D = current_scene.get_tree().get_first_node_in_group("terrario")
	var en_vidrio := zona.has_point(arana.global_position - t.global_position + Vector3.UP * 0.5)
	return [adentro / 120.0, not sapo.adentro_del_cuerpo(arana.global_position) and en_vidrio]


func _probar() -> void:
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	await _esperar(0.5)
	sapo = current_scene.get_node("Sapo")
	arana = current_scene.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	await _esperar(2.5)
	var centro: Vector3 = sapo.global_position
	var frente: Vector3 = sapo.global_basis.z

	arana.colocar(centro)
	var r := await _mirar(0.5)
	_ver("puesta abajo de la panza, la escupe enseguida", r[0] < 0.1 and r[1], r)

	arana.colocar(centro + sapo.global_basis.x * 2.0 - frente * 1.5)
	r = await _mirar(0.5)
	_ver("entre las patas, también", r[0] < 0.1 and r[1], r)

	for lado: Array in [["de costado", sapo.global_basis.x], ["de atrás", -frente], ["de frente", frente]]:
		var desde: Vector3 = centro + lado[1] * 9.0
		arana.colocar(desde)
		await _esperar(0.3)
		var hacia: Vector3 = (centro - desde).normalized()
		for k in 3:  # varios dashes seguidos contra él
			arana.salto.pedir(hacia)
			await _esperar(0.45)
		r = await _mirar(1.0)
		_ver("tirándose con el dash " + lado[0] + " no queda adentro", r[0] < 0.2 and r[1], r)

	arana.colocar(centro + Vector3.UP * 11.0)
	r = await _mirar(3.0)
	_ver("cayéndole encima no queda adentro", r[0] < 0.2 and r[1], r)

	# caminando contra el costado la frena el cuerpo, no la saca volando
	arana.colocar(centro + sapo.global_basis.x * 8.0)
	await _esperar(0.3)
	var salto_max := 0.0
	var antes := arana.global_position
	for i in 240:
		var d: Vector3 = centro - arana.global_position
		arana.direccion = Vector2(d.x, d.z).normalized()
		await physics_frame
		salto_max = maxf(salto_max, arana.global_position.distance_to(antes))
		antes = arana.global_position
	arana.direccion = Vector2.ZERO
	_ver("caminando contra él no la mueve de golpe", salto_max < 1.0, "%.2f" % salto_max)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
