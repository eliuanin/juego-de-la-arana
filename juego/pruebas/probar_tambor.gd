extends SceneTree
## El tambor del sapo: se gana al vencerlo, se usa ese o el sombrero, y el cargado de más es un coletazo que
## larga una onda a todo alrededor.
## godot --headless --path juego --script res://pruebas/probar_tambor.gd

const ARCHIVO := "user://progreso_tambor.cfg"
var fallas := 0


func _initialize() -> void:
	Progreso.archivo = ARCHIVO
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _ir_a(escena: String) -> Arana:
	change_scene_to_file("res://terrarios/%s.tscn" % escena)
	await _esperar(0.5)
	return current_scene.get_node("Arana")


## Uno que solo recibe golpes, en ese lugar.
func _blanco(donde: Vector3) -> Vida:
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
	return vida


## Carga este tiempo y suelta; espera a que termine. Devuelve si salió el coletazo.
func _cargar(arana: Arana, segundos: float) -> bool:
	arana.estamina.actual = 100.0
	arana.katana.atacar()
	arana.katana.apretado = true
	while not arana.katana.cargando:
		await physics_frame
	await _esperar(segundos)
	arana.katana.apretado = false
	await _esperar(0.1)
	var salio := arana.katana.golpe == KatanaArana.RETUMBO
	await _esperar(1.6)
	return salio


func _probar() -> void:
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	var arana := await _ir_a("casa")
	_ver("sin vencer al sapo no hay pedestal ni tambor", not current_scene.has_node("Pedestal") and arana.tambor == null)
	arana = await _ir_a("pelea_sapo")
	var jefe: Node3D = current_scene.get_node("Sapo")
	jefe.vida.recibir(Golpe.new(jefe.vida.maxima * 2.0))
	await _esperar(0.2)
	_ver("vencerlo queda guardado y el cartel avisa", Progreso.vencido("sapo") and "tambor" in current_scene.cartel.text)

	Progreso.vencer("escorpion")
	Progreso.poner_sombrero(true)
	arana = await _ir_a("casa")
	arana.controlada = false
	for n in ["EntradaSapo", "EntradaEscorpion"]:
		current_scene.get_node(n).queue_free()
	var pedestal: SoporteTrofeo = current_scene.get_node("Pedestal")
	var mesita: SoporteTrofeo = current_scene.get_node("Mesita")
	_ver("entra con el sombrero y el tambor en el pedestal", arana.sombrero != null and arana.tambor == null and pedestal._objeto.visible and not mesita._objeto.visible)
	arana.colocar(pedestal.position + Vector3(0, 0, 3.4))
	await _esperar(0.3)
	_ver("al lado sale el cartel", pedestal._cartel.visible, pedestal._cartel.text)
	pedestal.usar()
	await _esperar(1.0)
	_ver("se ata el tambor y el sombrero vuelve a la mesita", arana.tambor != null and arana.sombrero == null and mesita._objeto.visible and not pedestal._objeto.visible)
	_ver("queda guardado uno solo", Progreso.tambor_puesto() and not Progreso.sombrero_puesto())
	_ver("queda en la cola", arana.tambor.get_child(0).global_position.distance_to(arana.lugar_tambor().origin) < 0.05)
	arana.colocar(mesita.position + Vector3(-3.2, 0, 0))
	await _esperar(0.3)
	mesita.usar()
	await _esperar(1.0)
	_ver("con el sombrero, el tambor vuelve al pedestal", arana.tambor == null and arana.sombrero != null and pedestal._objeto.visible and Progreso.sombrero_puesto() and not Progreso.tambor_puesto())
	arana.colocar(pedestal.position + Vector3(0, 0, 3.4))
	await _esperar(0.3)
	pedestal.usar()
	await _esperar(1.0)

	arana.colocar(Vector3.ZERO)
	await _esperar(0.3)
	var lados := {"adelante": Vector3(0, 1, 6), "atras": Vector3(0, 1, -6), "costado": Vector3(6, 1, 0)}
	var vidas := {}
	for n: String in lados:
		vidas[n] = _blanco(lados[n])
	var lejos := _blanco(Vector3(-11.5, 1, 0))
	var alto := _blanco(Vector3(0, 5, 3))
	await _esperar(0.1)
	_ver("cargado común: no hay onda", not await _cargar(arana, 1.2) and vidas.atras.actual == 500.0)
	_ver("un poco más: sale el coletazo", await _cargar(arana, 1.9))
	for n: String in lados:
		_ver("la onda le pega una vez al de " + n, is_equal_approx(vidas[n].actual, 450.0), vidas[n].actual)
	_ver("no llega al que está lejos ni al que está en alto", lejos.actual == 500.0 and alto.actual == 500.0)
	_ver("no se lastima ella", arana.vida.actual == arana.vida.maxima)
	_ver("la onda termina", not current_scene.get_children().any(func(n: Node) -> bool: return n is OndaTambor))

	# una pared en el medio la tapa
	var pared := StaticBody3D.new()
	pared.collision_layer = 8
	var caja := CollisionShape3D.new()
	caja.shape = BoxShape3D.new()
	caja.shape.size = Vector3(3, 4, 0.5)
	pared.add_child(caja)
	pared.position = Vector3(0, 1, -4)
	current_scene.add_child(pared)
	await _cargar(arana, 1.9)
	_ver("atrás de una pared queda a cubierto", is_equal_approx(vidas.atras.actual, 450.0) and is_equal_approx(vidas.costado.actual, 400.0), vidas.atras.actual)

	# si le pegan mientras carga, no sale nada
	arana.katana.atacar()
	arana.katana.apretado = true
	await _esperar(1.95)
	arana.katana.cancelar()
	arana.katana.apretado = false
	await _esperar(0.8)
	_ver("cortado a la mitad no larga onda", is_equal_approx(vidas.costado.actual, 400.0) and absf(arana.patas._alza) < 0.02)

	for escena: String in ["pelea_sapo", "pelea_escorpion"]:
		arana = await _ir_a(escena)
		await _esperar(9.0 if escena == "pelea_escorpion" else 0.0)  # que termine de salir de la cueva
		jefe = current_scene.get_node("Sapo" if escena == "pelea_sapo" else "Escorpion")
		_ver("lo lleva a " + escena, arana.tambor != null)
		arana.controlada = false
		jefe.ataca = false
		jefe.set_physics_process(false)
		arana.colocar(jefe.global_position + jefe.global_basis.z * 8.0)
		await _esperar(0.3)
		var antes: float = jefe.vida.actual
		await _cargar(arana, 1.9)
		_ver("la onda le pega al jefe una vez", is_equal_approx(antes - jefe.vida.actual, 50.0), antes - jefe.vida.actual)
	DirAccess.remove_absolute(ARCHIVO)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
