extends SceneTree
## La salida del terrario de un jefe: cerrada durante la pelea, se abre cuando él muere, la cámara la muestra, y caminando
## hacia ella la araña se mete y aparece saliendo de la madriguera de su casa.
## godot --headless --fixed-fps 60 --path juego --script res://pruebas/probar_salidas.gd -- escorpion [con_escena]
## Con xvfb y una carpeta de tercer argumento, además saca fotos: -- escorpion rapido CARPETA

var fallas := 0
var _fotos := ""
var _n := 0


func _initialize() -> void:
	BajadaArana.apagada = true
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float, cada := 0.0) -> void:
	var t := 0.0
	var foto := 0.0
	while t < segundos:
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		if cada > 0.0 and t >= foto:
			foto += cada
			await _foto()


func _foto() -> void:
	if not _fotos:
		return
	RenderingServer.render_loop_enabled = true  # necesita --fixed-fps
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_fotos.path_join("%02d.jpg" % _n))
	_n += 1
	RenderingServer.render_loop_enabled = false


func _caminar(arana: Arana, a: Vector3, limite: float, salida: SalidaJefe) -> void:
	for i in int(limite * Engine.physics_ticks_per_second):
		await physics_frame
		if not is_instance_valid(salida) or salida.ocupada():
			return
		var d := Vector2(a.x - arana.global_position.x, a.z - arana.global_position.z)
		if d.length() < 0.3:
			break
		arana.direccion = d.normalized()
	arana.direccion = Vector2.ZERO


func _probar() -> void:
	var args := OS.get_cmdline_user_args()
	_fotos = args[2] if args.size() > 2 else ""
	RenderingServer.render_loop_enabled = _fotos == ""
	change_scene_to_file("res://terrarios/pelea_%s.tscn" % args[0])
	await _esperar(1.5)
	var e := current_scene
	var arana: Arana = e.get_node("Arana")
	var salida: SalidaJefe = e.get_node("Salida")
	var jefe: Node3D = e.jefe
	jefe.ataca = false
	if args.size() < 2 or args[1] != "con_escena":
		e.con_despedida = false
	await _esperar(3.0)
	arana.controlada = false
	var afuera := salida.to_global(Vector3(0.6, 0, salida.largo + 7.0))
	afuera.y += 0.5
	arana.colocar(afuera)
	await _esperar(1.0)
	await _caminar(arana, salida.global_position, 2.0, salida)
	_ver("durante la pelea está cerrada", not salida.esta_abierta and not salida.ocupada() and current_scene == e)
	if args[0] in ["mantis", "gekko", "serpiente"]:  # las que atraviesan la pared (al tronco lo trepa, y las otras dos ya son huecos)
		_ver("y no se pasa", salida.to_local(arana.global_position).z > salida.largo - 0.5, salida.to_local(arana.global_position))
	arana.soltarse()
	arana.colocar(afuera)
	await _esperar(0.5)
	arana.controlada = true
	jefe.vida.defensa = Callable()
	jefe.vida.recibir(Golpe.new(99999.0, 1.0, arana))
	var t := 0.0
	while not salida.esta_abierta and t < 60.0:
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
	_ver("se abre sola al vencerlo", salida.esta_abierta, "%.1f s" % t)
	_ver("mientras se muestra no se maneja", not arana.controlada)
	await _esperar(SalidaJefe.DURA + 0.3, 0.6)
	_ver("y después vuelve a ser del jugador", arana.controlada)
	arana.controlada = false
	arana.colocar(afuera)
	await _esperar(0.5)
	await _foto()
	await _caminar(arana, salida.global_position, 4.0, salida)
	_ver("caminando hacia ella se mete", salida.ocupada(), salida.to_local(arana.global_position))
	var i := 0
	while is_instance_valid(e) and current_scene == e and i < 400:
		await physics_frame
		i += 1
		if i % 22 == 1:
			await _foto()
	while not current_scene and i < 500:
		await process_frame
		i += 1
	_ver("lleva al terrario de la araña", current_scene and current_scene.name == "Casa")
	if current_scene and current_scene.name == "Casa":
		_ver("y aparece saliendo de la madriguera", (current_scene.get_node("Madriguera/EntradaCueva") as Boca).ocupada())
		await _esperar(3.5)
		_ver("queda libre", current_scene.get_node("Arana").is_physics_processing())
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
