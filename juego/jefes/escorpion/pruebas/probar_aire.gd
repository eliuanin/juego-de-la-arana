extends SceneTree
## Los ratos en que el escorpión toma aire: cada tantos ataques y cuando le pegan mucho se queda quieto, y
## alcanza para alejarse y comer una mosca. También, que la araña lo pueda dejar atrás corriendo.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_aire.gd

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var arana: Arana
var esc: CharacterBody3D
var fallas := 0
var golpes := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _cortar(veces: int) -> void:
	for i in veces:
		esc.vida.recibir(Golpe.new(1.0, 1.0, arana))
		await _pasar(40)


func _armar(fase: int) -> void:
	esc.ataca = false
	esc.fase = fase
	esc.colocar(Vector3.ZERO, 0.0)
	esc._harto = false
	esc._cortes.clear()
	esc._sin_aire = 0
	esc._espera_harto = 0.0
	arana.direccion = Vector2.ZERO
	arana.corriendo = false
	arana.colocar(Vector3(0, 0, Ataques.ARANA + 3.4 * Ataques.TAMANO))
	esc.objetivo = arana
	await _pasar(30)


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(30)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.trepa_caminando = false
	arana.vida.inmortal = true
	esc.vida.inmortal = true
	esc.azar.seed = 5
	esc._vio = true
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)

	for fase in [1, 2, 3]:
		await _cada_tantos(fase)
	await _curarse()
	await _muchos_cortes()
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Un minuto peleando: cuántas veces para, cuánto dura y que en ese rato no haga nada.
func _cada_tantos(fase: int) -> void:
	await _armar(fase)
	esc.ataca = true
	var veces := 0
	var dura := 0
	var corta := 100000
	var movio := 0.0
	var pego := 0
	var antes: Transform3D
	for i in 120 * 60:
		var estaba: bool = esc.estado == esc.Estado.AIRE
		antes = esc.global_transform
		await _pasar(1)
		if esc.estado == esc.Estado.AIRE:
			if not estaba:
				veces += 1
				dura = 0
			else:
				movio = maxf(movio, Vector2(antes.origin.x - esc.global_position.x, antes.origin.z - esc.global_position.z).length() + absf(angle_difference(antes.basis.get_euler().y, esc.rotation.y)))
			dura += 1
			pego += int(esc.ataque != "")
		elif estaba:
			corta = mini(corta, dura)
	_comprobar(veces >= 2 and veces <= 7, "fase %d: en un minuto para %d veces" % [fase, veces])
	_comprobar(corta / 120.0 >= 1.7 + 0.8, "  la más corta dura %.2f s: la mosca lleva 1,7" % (corta / 120.0))
	_comprobar(movio < 0.001 and pego == 0, "  y mientras tanto ni camina, ni gira, ni ataca")


## Con él quieto al lado, la araña corre medio segundo, come y termina sin que la toquen.
func _curarse() -> void:
	for fase in [1, 2, 3]:
		await _armar(fase)
		await _pasar(240)
		esc.ataca = true
		esc.tomar_aire()
		golpes = 0
		arana.vida.actual = 30.0
		arana.moscas.quedan = arana.moscas.CUANTAS
		await _pasar(30)  # lo que tarda en darse cuenta
		arana.corriendo = true
		arana.direccion = Vector2(0, 1)
		await _pasar(60)
		arana.corriendo = false
		arana.direccion = Vector2.ZERO
		arana.moscas.pedir()
		var n := 0
		await _pasar(5)
		while arana.moscas.comiendo() and n < 400:
			await _pasar(1)
			n += 1
		_comprobar(arana.vida.actual >= 70.0 and golpes == 0, "fase %d: mientras toma aire alcanza para alejarse y comer (vida %.0f, %d golpes)" % [fase, arana.vida.actual, golpes])


func _muchos_cortes() -> void:
	await _armar(1)
	esc._espera_harto = 0.0
	await _cortar(Ataques.HARTO_CORTES - 1)
	_comprobar(esc.estado != esc.Estado.AIRE, "con %d cortes seguidos todavía no para" % (Ataques.HARTO_CORTES - 1))
	await _cortar(1)
	_comprobar(esc.estado == esc.Estado.AIRE, "con %d se queda quieto" % Ataques.HARTO_CORTES)
	await _cortar(Ataques.AIRE_CORTES)
	_comprobar(esc.estado != esc.Estado.AIRE, "si le siguen pegando, con %d cortes más reacciona" % Ataques.AIRE_CORTES)
	await _cortar(Ataques.HARTO_CORTES + 1)
	_comprobar(esc.estado != esc.Estado.AIRE, "y no se lo puede dejar trabado a golpes")
