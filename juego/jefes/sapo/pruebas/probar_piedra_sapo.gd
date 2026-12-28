extends SceneTree
## El costado de piedra del sapo (el izquierdo, +X): los cortes de katana ahí hacen la mitad. Del otro lado, en
## la panza o la cabeza, entran enteros. Las olas del tambor de la araña no se frenan en la piedra.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/sapo/pruebas/probar_piedra_sapo.gd

var fallas := 0


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	Vida.variar = false  # se cuenta el daño exacto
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
	var sapo: Sapo = current_scene.get_node("Sapo")
	var arana: Arana = current_scene.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	while sapo.presentandose:  # saludando, los cortes le rebotan
		await physics_frame
	sapo.set_physics_process(false)
	await _esperar(0.2)

	var lugares := {"piedra": Vector3(4.4, 2.0, 0.5), "otro costado": Vector3(-4.4, 2.0, 0.5), "cabeza": Vector3(0, 6.4, 1.5)}
	var hecho := {}
	for n: String in lugares:
		var antes := sapo.vida.actual
		var golpe := Golpe.new(20.0, 1.0, arana)
		golpe.punto = sapo.to_global(lugares[n])
		sapo.vida.recibir(golpe)
		hecho[n] = antes - sapo.vida.actual
	_ver("un corte en la piedra hace la mitad", is_equal_approx(hecho["piedra"], 20.0 * Sapo.PIEDRA_DANO), hecho["piedra"])
	_ver("del otro costado entra entero", is_equal_approx(hecho["otro costado"], 20.0), hecho["otro costado"])
	_ver("en la cabeza también", is_equal_approx(hecho["cabeza"], 20.0), hecho["cabeza"])

	var antes := sapo.vida.actual
	var ola := Golpe.new(20.0, 1.0, arana)
	ola.de_lejos = true
	ola.punto = sapo.to_global(lugares["piedra"])
	sapo.vida.recibir(ola)
	_ver("lo que llega de lejos (las olas del tambor) no se frena en la piedra", is_equal_approx(antes - sapo.vida.actual, 20.0), antes - sapo.vida.actual)

	# cortes de verdad, parada de cada costado y mirándolo
	for lado: Array in [["piedra", 1.0], ["otro costado", -1.0]]:
		var junto: Vector3 = sapo.global_position + sapo.global_basis.x * 7.2 * lado[1]
		arana.colocar(junto)
		var al_sapo := sapo.global_position - junto
		arana.mirar_hacia(Vector2(al_sapo.x, al_sapo.z))
		await _esperar(0.5)
		antes = sapo.vida.actual
		arana.katana.atacar()
		await _esperar(0.8)
		hecho[lado[0] + " katana"] = antes - sapo.vida.actual
	print("  katana: piedra %.1f, otro costado %.1f" % [hecho["piedra katana"], hecho["otro costado katana"]])
	_ver("con la katana, en la piedra entra la mitad que del otro lado", hecho["otro costado katana"] > 0.0
		and is_equal_approx(hecho["piedra katana"], hecho["otro costado katana"] * Sapo.PIEDRA_DANO))
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
