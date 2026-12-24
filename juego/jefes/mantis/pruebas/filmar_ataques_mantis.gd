extends SceneTree
## Filma las animaciones de los ataques de la mantis, una atrás de la otra, con la araña quieta adelante. No hay daño.
## Deja los cuadros en CARPETA, a 30 por segundo. ATAQUES: los nombres separados con coma; sin eso, todos los de la fase 1.
## Los de la fase 2 los hace con las hoces puestas.
## godot --path juego --resolution 960x540 --fixed-fps 30 --script res://jefes/mantis/pruebas/filmar_ataques_mantis.gd -- CARPETA [ATAQUES] [frente]

const Destello := preload("res://jefes/escorpion/destello.gd")
const TITULOS := {"combo": "1. Combo cortado", "guardia": "2. Parry y fuerte", "desenvaine": "4. Desenvaine", "tijera": "5. Tijera roja (no se desvía)", "rafaga": "6. Ráfaga"}
const TITULOS2 := {"guardia_2": "2. Parry y fuerte", "combo_largo": "7. Combo largo", "medialunas": "9. Medialunas", "clavada": "10. Clavada roja (se salta)", "gancho": "11. Gancho"}
const CREMA := Color(1.0, 0.95, 0.72)
const ROJO := Color(1.0, 0.23, 0.18)
## Cuánto antes del golpe brilla la hoja.
const AVISA := 0.35
## Con qué fuerza la tira para arriba el gancho.
const SUBE := 11.0
## En cuántas partes se calcula cada cuadro, para que la estela del corte salga redonda.
const PARTES := 4

var _cuadro := 0


func _initialize() -> void:
	_filmar(OS.get_cmdline_user_args())


func _filmar(datos: PackedStringArray) -> void:
	change_scene_to_file("res://terrarios/pelea_mantis.tscn")
	while not current_scene:
		await process_frame
	var e := current_scene
	var mantis: Mantis = e.get_node("Mantis")
	var arana: Arana = e.get_node("Arana")
	arana.controlada = false
	mantis._entrada.terminar()
	mantis._entrada = null
	mantis.set_physics_process(false)
	for capa: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		capa.hide()
	var titulo := Label.new()
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_constant_override("outline_size", 10)
	titulo.add_theme_color_override("font_outline_color", Color.BLACK)
	titulo.position = Vector2(28, 20)
	root.add_child(titulo)
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.fov = 38.0
	cam.make_current()
	var filos := {}
	var brillos := {}
	for l: String in ["L", "R"]:
		filos[l] = Filo.new()
		filos[l].no_toca = &"aranas"
		e.add_child(filos[l])
		brillos[l] = Destello.new()
		e.add_child(brillos[l])
	var lista: PackedStringArray = datos[1].split(",") if datos.size() > 1 and datos[1] != "frente" else PackedStringArray(TITULOS.keys())
	for nombre in lista:
		var fase2 := TITULOS2.has(nombre)
		titulo.text = TITULOS2[nombre] if fase2 else TITULOS[nombre]
		if fase2 and not mantis.modelo._hoces.visible:
			mantis.modelo.en_fase2()
			for l: String in filos:
				filos[l].tono = Color("c79bff")
		var lejos := nombre in ["desenvaine", "medialunas"]
		mantis.global_position = Vector3(0, 0, -4.5 if lejos else -3.0)
		mantis.rotation = Vector3.ZERO
		mantis.modelo.plantar()
		mantis.modelo.mirar_a = Vector3.INF
		arana.colocar(Vector3(0, 0, {"desenvaine": 2.5, "rafaga": 6.0, "guardia": 0.9, "combo": 4.9, "guardia_2": 1.8, "combo_largo": 6.2, "medialunas": 6.5, "clavada": 3.5, "gancho": 4.0}.get(nombre, 4.2)))
		arana.rotation.y = PI
		if fase2 and not "frente" in datos:
			cam.look_at_from_position(Vector3(17.5, 5.2, 6.5) if not lejos else Vector3(20.0, 5.6, 6.5), Vector3(0, 2.5, 0.2 if not lejos else 1.0))
		elif "frente" in datos:
			cam.look_at_from_position(Vector3(1.8, 2.6, 8.8), Vector3(0, 1.3, -2.0))
			if fase2:
				cam.look_at_from_position(Vector3(3.2, 3.6, 13.0), Vector3(0, 2.2, -2.0))
		else:
			cam.look_at_from_position(Vector3(10.5, 3.2, 3.6) if not lejos else Vector3(17.0, 4.6, 4.5), Vector3(0, 1.3, 0.2 if not lejos else 2.6))
		await _esperar(0.5, datos[0])
		var ahora: String = nombre
		while ahora:
			await _hacer(mantis, arana, ahora, filos, brillos, datos[0])
			ahora = _datos(ahora).get("sigue", "")
		await _esperar(0.3, datos[0])
	quit()


func _datos(nombre: String) -> Dictionary:
	return AtaquesMantis.FASE2.get(nombre, AtaquesMantis.FASE1.get(nombre, {}))


func _hacer(mantis: Mantis, arana: Arana, nombre: String, filos: Dictionary, brillos: Dictionary, carpeta: String) -> void:
	var a := _datos(nombre)
	var dura := mantis.modelo._animacion.get_animation(nombre).length
	mantis.modelo.atacar(nombre)
	var golpe := Golpe.new(0.0)
	golpe.autor = mantis
	var t := 0.0
	var paso := 1.0 / 30.0 / PARTES
	mantis.modelo.set_process(false)
	while t < dura:
		for parte in PARTES:
			var avanza := AtaquesMantis.avanza(a, t, t + paso)
			mantis.position.z += avanza
			mantis.modelo.velocidad = Vector3(0, 0, avanza / paso)
			for s: Array in a.get("suelta", []):
				if t < s[0] and t + paso >= s[0]:
					if s[1] == "piso":
						EfectoHoz.del_piso(current_scene, arana.global_position)
					else:
						EfectoHoz.medialuna(current_scene, mantis.global_position + Vector3(0, 0, 2.0), arana.global_position)
			var sube: float = a.get("levanta", -1.0)
			if t < sube and t + paso >= sube:  # y el que viene la baja de un golpe
				arana.agarrar()
				arana.lanzar(Vector3(0, SUBE, 1.0), mantis)
			t += paso
			mantis.modelo._process(paso)
			for l: String in filos:
				_mover_hoja(a, t, l, mantis.modelo.hoja(l), filos[l], brillos[l], golpe)
		await _sacar(carpeta)
	mantis.modelo.set_process(true)
	mantis.modelo.velocidad = Vector3.ZERO


## La estela mientras corta, y el brillo que avisa justo antes.
func _mover_hoja(a: Dictionary, t: float, lado: String, hoja: Array[Vector3], filo: Filo, brillo: MeshInstance3D, golpe: Golpe) -> void:
	var corta := false
	var brilla := 0.0
	var roja := false
	for g: Array in a.golpes:
		if lado in g[1]:
			var falta: float = g[0] - t
			corta = corta or absf(falta) < 0.11
			var es_roja: bool = is_equal_approx(a.get("roja", -1.0), g[0])
			var antes := AVISA * (1.6 if es_roja else 1.0)
			if falta > 0.05 and falta < antes:
				brilla = 1.0 - falta / antes
				roja = es_roja
	if corta and not filo._golpe:
		filo.empezar(golpe)
	elif not corta:
		filo.terminar()
	filo.mover(hoja[0], hoja[1])
	brillo.mostrar(hoja[1], ROJO if roja else CREMA, brilla)


func _esperar(cuanto: float, carpeta: String) -> void:
	for i in int(cuanto * 30.0):
		await _sacar(carpeta)


func _sacar(carpeta: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(carpeta.path_join("%04d.jpg" % _cuadro), 0.92)
	_cuadro += 1
	await process_frame
