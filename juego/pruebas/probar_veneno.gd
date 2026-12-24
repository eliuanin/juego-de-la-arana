extends SceneTree
## El aguijón cargado del escorpión envenena: después del golpe la vida sigue bajando de a poco unos segundos.
## El veneno no mata (deja en 1), curarse lo saca, frenado con la guardia entra menos y desviado no entra.
## Las pinzas no envenenan.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_veneno.gd

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _golpe(dano: float, veneno: float) -> Golpe:
	var g := Golpe.new(dano)
	g.veneno = veneno
	return g


func _probar() -> void:
	# la vida sola
	var v := Vida.new()
	root.add_child(v)
	await physics_frame
	v.recibir(_golpe(26.0, 18.0))
	_ver("el golpe saca lo suyo enseguida", is_equal_approx(v.actual, 74.0), v.actual)
	await _esperar(3.0)
	_ver("  y el veneno sigue sacando de a poco", v.actual < 68.0 and v.actual > 62.0, v.actual)
	await _esperar(3.5)
	_ver("  hasta 18 en total, en 6 segundos", absf(v.actual - 56.0) < 0.5 and v.veneno <= 0.0, v.actual)
	v.actual = 10.0
	v.recibir(_golpe(5.0, 18.0))
	await _esperar(7.0)
	_ver("el veneno no mata: deja en 1", is_equal_approx(v.actual, 1.0), v.actual)
	v.actual = 80.0
	v.recibir(_golpe(0.0, 18.0))
	await _esperar(1.0)
	v.curar(10.0)
	var curada := v.actual
	await _esperar(2.0)
	_ver("curarse saca el veneno", v.veneno == 0.0 and is_equal_approx(v.actual, curada), v.actual)
	v.actual = 80.0
	v.defensa = func(_g: Golpe) -> Golpe.Resultado: return Golpe.Resultado.GUARDIA
	v.recibir(_golpe(20.0, 18.0))
	_ver("con la guardia entra menos veneno", absf(v.veneno - 18.0 * Vida.DANO_EN_GUARDIA) < 0.01, v.veneno)
	v.veneno = 0.0
	v.actual = 80.0
	v.defensa = func(_g: Golpe) -> Golpe.Resultado: return Golpe.Resultado.DESVIADO
	v.recibir(_golpe(20.0, 18.0))
	_ver("desviado no entra", v.veneno == 0.0 and is_equal_approx(v.actual, 80.0), v.veneno)
	v.free()

	# contra el escorpión de verdad
	for c: Array in [["aguijonazo", true], ["pinzazo", false]]:
		var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
		root.add_child(e)
		await process_frame
		var arana: Arana = e.get_node("Arana")
		var esc: CharacterBody3D = e.get_node("Escorpion")
		arana.controlada = false
		esc.ataca = false
		esc.objetivo = null
		esc.colocar(Vector3.ZERO, 0.0)
		var lejos := Ataques.ARANA + (4.9 - Ataques.ARANA) * Ataques.TAMANO
		arana.colocar(Vector3(0, 0, lejos))
		arana.rotation.y = PI
		await _esperar(1.2)
		arana.colocar(Vector3(0, 0, lejos))
		arana.vida.actual = arana.vida.maxima
		var golpes := [0]
		arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes[0] += 1)
		esc.objetivo = arana
		esc.atacar(c[0])
		for i in 700:
			await physics_frame
			if golpes[0] > 0:
				break
		var envenenada := arana.vida.veneno > 0.0
		if c[1]:
			_ver("el aguijón cargado le pega y la envenena", golpes[0] > 0 and envenenada, arana.vida.veneno)
		else:
			_ver("la pinza le pega y no la envenena", golpes[0] > 0 and not envenenada, arana.vida.veneno)
		e.free()
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
