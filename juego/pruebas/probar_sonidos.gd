extends SceneTree
## Comprueba que cada sonido que pide el código existe y que suena cuando tiene que sonar.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_sonidos.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasos(n: int) -> void:
	for i in n:
		await physics_frame


## Si alguno de esos sonó desde la última vez que se limpió la cuenta.
func _sonaron(nombres: Array) -> bool:
	return nombres.all(func(n: String) -> bool: return Sonidos._cuando.has(n))


func _abrir(ruta: String) -> Node3D:
	var escena: Node3D = load(ruta).instantiate()
	root.add_child(escena)
	await _pasos(10)
	Sonidos._cuando.clear()
	return escena


func _archivos(carpeta: String) -> Array[String]:
	var lista: Array[String] = []
	for f in DirAccess.get_files_at(carpeta):
		if f.ends_with(".gd"):
			lista.append(carpeta.path_join(f))
	for d in DirAccess.get_directories_at(carpeta):
		if d != "pruebas" and not d.begins_with("."):
			lista.append_array(_archivos(carpeta.path_join(d)))
	return lista


func _probar() -> void:
	await process_frame
	var pedidos := {}
	var busca := RegEx.create_from_string('(?:tocar|repetido)\\([^"\\n]*"(\\w+)"|suena\\w* = "(\\w+)"|"sonido": "(\\w+)"|fondo := "(\\w+)"')
	for ruta in _archivos("res://"):
		for r in busca.search_all(FileAccess.get_file_as_string(ruta)):
			for i in range(1, 5):
				if r.get_string(i):
					pedidos[r.get_string(i)] = true
	for nombre: String in Sonidos.NIVEL:
		pedidos[nombre] = true
	for nombre: String in preload("res://jefes/escorpion/escorpion.gd").SUENA.values():
		pedidos[nombre] = true
	var faltan := pedidos.keys().filter(func(n: String) -> bool: return Sonidos.versiones(n).is_empty())
	_comprobar(pedidos.size() > 50 and faltan.is_empty(), "existen los %d sonidos que se piden %s" % [pedidos.size(), faltan])

	var anterior: AudioStream
	var repetidos := 0
	for i in 60:
		var s := Sonidos._elegir("corte")
		repetidos += int(s == anterior)
		anterior = s
	_comprobar(repetidos == 0, "el mismo corte no sale dos veces seguidas")

	# la casa: pasos, combo, carga, saltos
	var casa := await _abrir("res://terrarios/casa.tscn")
	var arana: Arana = casa.get_node("Arana")
	var muneco: Muneco = casa.get_node("Muneco")
	arana.controlada = false
	muneco.palo.activo = false
	_comprobar((casa.get_node("Ambiente") as Ambiente)._sonido.playing, "suena el ambiente")
	arana.direccion = Vector2(0, 1)
	await _pasos(60)
	arana.direccion = Vector2.ZERO
	_comprobar(_sonaron(["paso_tierra"]), "caminando suenan los pasos")
	arana.salto.pedir()
	await _pasos(120)
	arana.salto.pedir(Vector3.RIGHT)
	await _pasos(60)
	_comprobar(_sonaron(["salto", "aterriza", "dash"]), "salto, caída y dash")
	arana.global_position = muneco.global_position + Vector3(2.4, 0, 0)
	arana.rotation.y = -PI / 2
	arana.patas.apoyar()
	await _pasos(20)
	arana.katana.atacar()
	await _pasos(110)
	_comprobar(_sonaron(["corte", "golpe_paja"]), "el corte y el golpe contra la paja")
	arana.katana.atacar()
	arana.katana.apretado = true
	await _pasos(100)
	_comprobar(arana.katana._zumbido.playing, "zumba mientras carga")
	await _pasos(120)
	arana.katana.apretado = false
	await _pasos(60)
	_comprobar(not arana.katana._zumbido.playing and _sonaron(["cargada", "chispazo", "corte_cargado"]), "carga llena, chispazos y corte cargado, y el zumbido para")
	arana.vida.recibir(Golpe.new(1.0, 1.0, muneco))
	await _pasos(5)
	_comprobar(_sonaron(["herida"]), "se queja cuando le pegan")
	casa.free()

	# el escorpión: ataques y muerte
	var pelea := await _abrir("res://terrarios/pelea_escorpion.tscn")
	var escorpion := pelea.get_node("Escorpion")
	arana = pelea.get_node("Arana")
	arana.controlada = false
	_comprobar(Sonidos.pasos == "paso_arena", "en el desierto pisa arena")
	arana.vida.inmortal = true
	for nombre: String in ["pinzazo", "tenaza", "aguijonazo"]:
		escorpion.atacar(nombre)
		await _pasos(200)
	_comprobar(_sonaron(["escorpion_amenaza", "escorpion_pinza", "escorpion_tenaza", "escorpion_cola"]), "avisa y pega con pinza, tenaza y cola")
	escorpion._empezar_escupir()
	await _pasos(300)
	_comprobar(_sonaron(["escorpion_veneno", "escorpion_veneno_cae"]) and not Sonidos._cuando.has("veneno_escupe"), "su veneno no suena como el de la araña")
	escorpion._soltar_ataque()
	arana.global_position = escorpion.to_global(Vector3(0, 0, 7))
	arana.global_position.y = 0.0
	escorpion._empezar_cubierto()
	await _pasos(20)
	_comprobar(_sonaron(["escorpion_cruza"]), "cruza las pinzas")
	escorpion._empezar_agarre(arana)
	await _pasos(5)
	_comprobar(_sonaron(["escorpion_agarra"]), "aprieta al agarrar")
	await _pasos(300)
	escorpion.vida.recibir(Golpe.new(escorpion.vida.maxima * 0.4, 1.0, arana))
	await _pasos(20)
	_comprobar(_sonaron(["escorpion_chillido", "escorpion_quiebra"]), "chilla y se quiebra al cambiar de fase")
	escorpion.vida.recibir(Golpe.new(9999.0, 1.0, arana))
	await _pasos(200)
	_comprobar(_sonaron(["escorpion_muerte", "victoria"]), "muere, y suena la victoria")
	pelea.free()

	# el sapo: cada ataque
	pelea = await _abrir("res://terrarios/pelea_sapo.tscn")
	var sapo: Sapo = pelea.get_node("Sapo")
	arana = pelea.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	for nombre: String in ["golpe_tambor", "grave", "salto", "inflar"]:
		sapo.atacar(nombre)
		await _pasos(480)
	_comprobar(_sonaron(["sapo_seco", "sapo_grave", "sapo_tambor", "sapo_tambor_doble", "sapo_salta", "sapo_aplasta", "sapo_infla", "sapo_desinfla"]), "tambores, salto e inflada")
	arana.global_position = sapo.to_global(Vector3(0, 0, 14))
	sapo.atacar("lengua")
	await _pasos(300)
	_comprobar(_sonaron(["sapo_croa", "sapo_lengua"]), "gruñe y saca la lengua")
	if sapo.estomago.adentro:
		var fondo: AudioStreamPlayer = sapo.estomago._sonido
		_comprobar(_sonaron(["sapo_agarra", "sapo_traga"]) and fondo.playing, "se la traga y se oye la panza")
		sapo._escupir()
		_comprobar(_sonaron(["sapo_escupe"]) and not fondo.playing, "la escupe y la panza se calla")
	else:
		_comprobar(false, "la lengua tenía que agarrarla")
	sapo.vida.recibir(Golpe.new(9999.0, 1.0, arana))
	await _pasos(20)
	_comprobar(_sonaron(["sapo_furia"]) or _sonaron(["sapo_muerte"]), "el sapo cae")
	pelea.free()
	await _pasos(5)
	print("FALLAS: %d" % fallas)
	quit(1 if fallas else 0)
