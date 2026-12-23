extends SceneTree
## Telaraña a un bicho (cualquiera que sea un cuerpo que se mueve): la lleva hasta él y se suelta sola
## al llegar, al tocarlo o si el bicho se mueve. No queda pegada empujándolo y temblando.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_tela_bicho.gd

var arana: Arana
var esc: CharacterBody3D
var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


## Cuántos pasos sigue enganchada, y cuánto tiembla (cambios de dirección de la velocidad) mientras.
func _tirar(mover: bool) -> Array:
	esc.colocar(Vector3(0, 0, 0), 0.0)
	arana.colocar(Vector3(0, 0, 10))
	arana.seda.llenar()
	await _pasar(60)
	arana.tirar_telarana(esc.global_position + Vector3(0, 1.3, 1.0))
	var espera := 0
	while not arana._enganchada and espera < 120:
		await physics_frame
		espera += 1
	_comprobar(arana._enganchada and arana._contra == esc, "la tela engancha al bicho y la lleva")
	var desde := arana.global_position
	var pasos := 0
	var vueltas := 0
	var antes := Vector3.ZERO
	while pasos < 600:
		await physics_frame
		pasos += 1
		if mover and pasos == 10:
			esc.colocar(Vector3(3, 0, -1), 0.0)
		var v := arana.velocity
		if pasos > 5 and antes.length() > 0.5 and v.length() > 0.5 and antes.dot(v) < 0.0:
			vueltas += 1
		antes = v
		if not arana._enganchada:
			break
	print("    viajó %.1f m" % desde.distance_to(arana.global_position))
	return [pasos, vueltas]


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(30)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.vida.inmortal = true
	esc.ataca = false
	esc.objetivo = null

	var r: Array = await _tirar(false)
	_comprobar(r[0] < 150 and r[1] == 0, "quieto: llega cerca y se suelta sola (%.2f s, %d temblores)" % [r[0] / 120.0, r[1]])
	await _pasar(120)
	_comprobar(not arana._enganchada and arana.global_position.y < 2.5, "y queda abajo, libre")

	r = await _tirar(true)
	_comprobar(r[0] < 60 and r[1] == 0, "si el bicho se mueve, se suelta enseguida (%.2f s, %d temblores)" % [r[0] / 120.0, r[1]])

	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
