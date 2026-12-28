extends SceneTree
## El tambor del sapo: se gana al vencerlo, se usa ese o el sombrero, y el cargado de más es un coletazo que
## larga tres olas rectas seguidas hacia adelante.
## godot --headless --path juego --script res://pruebas/probar_tambor.gd

const ARCHIVO := "user://progreso_tambor.cfg"
var fallas := 0
var _olas_vistas := 0


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	Vida.variar = false  # se cuenta el daño exacto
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
	_olas_vistas = 0
	for i in 150:
		await physics_frame
		for n in current_scene.get_children():
			if n is OndaTambor:
				_olas_vistas = maxi(_olas_vistas, n.salidas)
	var salio := arana.katana.golpe == KatanaArana.RETUMBO or _olas_vistas > 0
	await _esperar(1.0)
	return salio


func _probar() -> void:
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	var arana := await _ir_a("casa")
	_ver("sin vencer al sapo no hay pedestal ni tambor", not current_scene.has_node("Pedestal") and not current_scene.has_node("LenguaSapo") and arana.tambor == null)
	arana = await _ir_a("pelea_sapo")
	var jefe: Node3D = current_scene.get_node("Sapo")
	jefe.vida.recibir(Golpe.new(jefe.vida.maxima * 2.0))
	await _esperar(0.2)
	_ver("vencerlo queda guardado y el cartel avisa", Progreso.vencido("sapo") and "tambor" in current_scene.cartel.text)

	Progreso.vencer("escorpion")
	Progreso.poner_sombrero(true)
	arana = await _ir_a("casa")
	arana.controlada = false
	for n in ["Madriguera"]:
		current_scene.get_node(n).queue_free()
	var pedestal: SoporteTrofeo = current_scene.get_node("Pedestal")
	var mesita: SoporteTrofeo = current_scene.get_node("Mesita")
	var lengua: Node3D = current_scene.get_node("LenguaSapo")
	_ver("la lengua cuelga de su percha, atrás del tambor", lengua.get_child_count() == 1 and current_scene.has_node("PerchaSapo") and absf(lengua.position.x - pedestal.position.x) < 1.0 and lengua.position.z < pedestal.position.z - 2.0)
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

	# mirando a lo largo del terrario, para que haya lugar adelante. Al pegar la araña avanza un poco: de ahí salen
	var inicio := Vector3(10, 0, 0)
	var f := Vector3.LEFT
	var lado := f.cross(Vector3.UP)
	var sale := inicio + f * 1.8 + Vector3.UP
	arana.colocar(inicio)
	arana.mirar_hacia(Vector2(f.x, f.z))
	await _esperar(0.6)
	var medio := _blanco(sale + f * 6.0)
	var al_borde := _blanco(sale + f * 7.0 + lado * 1.6)
	var costado := _blanco(sale + f * 6.0 + lado * 3.2)
	var atras := _blanco(inicio - f * 2.5 + Vector3.UP)
	var bien_lejos := _blanco(sale + f * 13.3)
	var lejos := _blanco(sale + f * 16.5)
	var alto := _blanco(sale + f * 4.0 + Vector3.UP * 4.0)
	await _esperar(0.1)
	_ver("cargado común: no hay onda", not await _cargar(arana, 1.2) and medio.actual == 500.0)
	_ver("un poco más: sale el coletazo", await _cargar(arana, 1.9))
	_ver("salen tres olas, una atrás de la otra", _olas_vistas == 3, _olas_vistas)
	_ver("las tres le pegan al de adelante: un tercio cada una", absf(medio.actual - 425.0) < 0.01, medio.actual)
	_ver("al del borde de la línea también", absf(al_borde.actual - 425.0) < 0.01, al_borde.actual)
	_ver("llega a más de 13 metros", absf(bien_lejos.actual - 425.0) < 0.01, bien_lejos.actual)
	_ver("no le pega al del costado ni al de atrás", costado.actual == 500.0 and atras.actual == 500.0, [costado.actual, atras.actual])
	_ver("no llega al que está lejos ni al que está en alto", lejos.actual == 500.0 and alto.actual == 500.0)
	_ver("no se lastima ella", arana.vida.actual == arana.vida.maxima)
	_ver("la onda termina", not current_scene.get_children().any(func(n: Node) -> bool: return n is OndaTambor))

	# una pared adelante las corta: lo de atrás queda a cubierto
	var pared := StaticBody3D.new()
	pared.collision_layer = 8
	var caja := CollisionShape3D.new()
	caja.shape = BoxShape3D.new()
	caja.shape.size = Vector3(0.5, 4, 4)
	pared.add_child(caja)
	pared.position = sale + f * 3.4
	current_scene.add_child(pared)
	await _cargar(arana, 1.9)
	_ver("atrás de una pared queda a cubierto", absf(medio.actual - 425.0) < 0.01 and absf(bien_lejos.actual - 425.0) < 0.01, [medio.actual, bien_lejos.actual])
	pared.queue_free()
	await _esperar(0.1)

	# si le pegan mientras carga, no sale nada
	arana.katana.atacar()
	arana.katana.apretado = true
	await _esperar(1.95)
	arana.katana.cancelar()
	arana.katana.apretado = false
	await _esperar(0.8)
	_ver("cortado a la mitad no larga onda", absf(medio.actual - 425.0) < 0.01 and absf(arana.patas._alza) < 0.02)

	for escena: String in ["pelea_sapo", "pelea_escorpion"]:
		arana = await _ir_a(escena)
		await _esperar(9.0 if escena == "pelea_escorpion" else 7.5)  # que termine de presentarse
		jefe = current_scene.get_node("Sapo" if escena == "pelea_sapo" else "Escorpion")
		_ver("lo lleva a " + escena, arana.tambor != null)
		arana.controlada = false
		jefe.ataca = false
		jefe.set_physics_process(false)
		arana.colocar(jefe.global_position + jefe.global_basis.z * 8.0)
		var al_jefe := jefe.global_position - arana.global_position
		arana.mirar_hacia(Vector2(al_jefe.x, al_jefe.z))
		await _esperar(0.6)
		var antes: float = jefe.vida.actual
		await _cargar(arana, 1.9)
		_ver("las tres olas le pegan al jefe", absf(antes - jefe.vida.actual - 75.0) < 0.01, antes - jefe.vida.actual)
	DirAccess.remove_absolute(ARCHIVO)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
