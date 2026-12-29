extends SceneTree
## La entrada de Kuroyama: camina, dos pisotones, saludo y tirón; no pelea ni le entran los cortes, y después devuelve todo.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/kuroyama/pruebas/probar_entrada_kuroyama.gd

const POR_SEGUNDO := 120

var fallas := 0
var k: Kuroyama
var arana: Arana


func _initialize() -> void:
	BajadaArana.apagada = true
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _tomar() -> void:
	await scene_changed
	await physics_frame
	k = current_scene.get_node("Kuroyama")
	arana = current_scene.get_node("Arana")
	arana.vida.inmortal = false


func _probar() -> void:
	Laminas.apagadas = true
	change_scene_to_file("res://terrarios/pelea_kuroyama.tscn")
	await _tomar()
	var cam: CamaraArana = current_scene.get_node("CamaraArana")
	var textos: CanvasLayer = current_scene.get_node("Textos")
	_ver("entra de gala, desde atrás", k.modelo.de_gala and k.global_position.z < -8.0, k.global_position)
	_ver("la araña no se maneja y no hay barras", not arana.controlada and not textos.visible)
	var nombre := [-1.0]
	var t := 0.0
	k.se_presento.connect(func() -> void: nombre[0] = k.entrada._t)
	var pies := {"pie_L": 0.0, "pie_R": 0.0}
	var cabeza := INF
	var salto := 0.0
	var antes := k.global_position
	var pega := false
	while k.estado == "saludo" and t < 20.0:
		await physics_frame
		t += 1.0 / POR_SEGUNDO
		for p: String in pies:
			pies[p] = maxf(pies[p], k.modelo.lugar(p).y)
		cabeza = minf(cabeza, k.modelo.lugar("cabeza").y)
		salto = maxf(salto, k.global_position.distance_to(antes))
		antes = k.global_position
		if int(t * POR_SEGUNDO) % 60 == 0:
			k.vida.recibir(Golpe.new(5.0, 1.0, arana))
		pega = pega or k.estado == "ataque"
	_ver("dura lo que tiene que durar", t > 9.5 and t < 11.5, "%.1f s" % t)
	_ver("levanta las dos piernas", pies.pie_L > 2.0 and pies.pie_R > 2.0, pies)
	_ver("saluda hondo", cabeza < 3.6, cabeza)
	_ver("camina sin saltos", salto < 0.05, salto)
	_ver("sale su nombre con el tirón", nombre[0] > 8.5 and current_scene.has_node("Textos/Titulo"), nombre[0])
	_ver("queda sin delantal y en su lugar", not k.modelo.de_gala and k.global_position.distance_to(Vector3(0, 0, -4)) < 0.1, k.global_position)
	_ver("no le entraron los cortes ni pegó", k.vida.actual == k.vida.maxima and arana.vida.actual == arana.vida.maxima and not pega)
	_ver("devuelve la araña y las barras", arana.controlada and textos.visible and k.entrada == null)
	for i in int(1.05 * POR_SEGUNDO):
		await physics_frame
	_ver("la cámara volvió antes de que ataque", cam._toma == 0.0 and k.estado != "ataque", [cam._toma, k.estado])
	for i in 4 * POR_SEGUNDO:
		pega = pega or k.estado == "ataque"
		await physics_frame
	_ver("y pelea", pega)

	current_scene.al_reiniciar()
	reload_current_scene()
	await _tomar()
	t = 0.0
	_ver("al empezar de nuevo, sin delantal", not k.modelo.de_gala and arana.controlada)
	while k.estado == "saludo" and t < 20.0:
		await physics_frame
		t += 1.0 / POR_SEGUNDO
	_ver("y corta", t < 1.5, "%.1f s" % t)
	print("LISTO" if fallas == 0 else "FALLAS: %d" % fallas)
	quit(fallas)
