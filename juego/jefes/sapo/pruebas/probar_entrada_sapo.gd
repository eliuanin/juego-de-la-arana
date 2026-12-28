extends SceneTree
## El saludo del sapo: la cámara lo mira a él de principio a fin, no ataca ni le entran los cortes, después la
## cámara vuelve con la araña, y al empezar de nuevo va el corto.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/sapo/pruebas/probar_entrada_sapo.gd

const POR_SEGUNDO := 120.0

var fallas := 0
var arana: Arana
var sapo: Sapo
var cam: CamaraArana


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _tomar() -> void:
	await physics_frame
	await physics_frame
	arana = current_scene.get_node("Arana")
	sapo = current_scene.get_node("Sapo")
	cam = current_scene.get_node("CamaraArana")


## Lo peor que queda el sapo del centro de la pantalla, en grados.
func _desvio() -> float:
	var hacia := sapo.global_position + Vector3.UP * 4.3 - cam.global_position
	return rad_to_deg(hacia.angle_to(-cam.global_basis.z))


## Deja pasar el saludo. Devuelve [cuánto duró, lo peor que lo apuntó la cámara].
func _ver_saludo(cada_paso := Callable()) -> Vector2:
	var peor := 0.0
	for i in int(20.0 * POR_SEGUNDO):
		if not sapo.presentandose:
			return Vector2(i / POR_SEGUNDO, peor)
		if cada_paso.is_valid():
			cada_paso.call()
		if i > 2:
			peor = maxf(peor, _desvio())
		await physics_frame
	return Vector2(-1, peor)


func _probar() -> void:
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	await scene_changed
	await _tomar()
	_ver("arranca saludando", sapo.presentandose and sapo.modelo.animacion.current_animation == "saludo")
	_ver("sin barra todavía", current_scene._barra.modulate.a == 0.0)
	var nombre := [false]
	sapo.se_presento.connect(func() -> void: nombre[0] = true)
	arana.controlada = false
	arana.direccion = Vector2(1, 0)
	var inicio := arana.global_position
	var ataco := [false]
	var dura := await _ver_saludo(func() -> void:
		ataco[0] = ataco[0] or sapo.ataque != ""
		sapo.vida.recibir(Golpe.new(5.0, 1.0, arana)))
	arana.direccion = Vector2.ZERO
	_ver("dura lo que tiene que durar", absf(dura.x - Sapo.SALUDO) < 0.1, dura.x)
	_ver("la cámara lo apunta todo el tiempo, aunque la araña camine", dura.y < 4.0, dura.y)
	_ver("la araña se pudo mover", arana.global_position.distance_to(inicio) > 3.0, arana.global_position)
	_ver("no atacó", not ataco[0] and arana.vida.actual == arana.vida.maxima)
	_ver("los cortes le rebotaron", sapo.vida.actual == sapo.vida.maxima, sapo.vida.actual)
	_ver("salió su nombre", nombre[0] and current_scene.has_node("Textos/Titulo"))
	var salto := 0.0
	var antes := cam.global_position
	for i in int(1.6 * POR_SEGUNDO):
		await physics_frame
		salto = maxf(salto, cam.global_position.distance_to(antes))
		antes = cam.global_position
	_ver("la cámara vuelve con la araña sin saltos", salto < 0.3 and cam._toma == 0.0 and cam.global_position.distance_to(arana.global_position) < 11.0, salto)
	_ver("y ya se puede manejar", not cam._presentado and cam._mira.visible)
	_ver("con su barra", current_scene._barra.modulate.a == 1.0)
	sapo.vida.recibir(Golpe.new(5.0, 1.0, arana))
	_ver("ahora sí se le puede pegar", sapo.vida.actual < sapo.vida.maxima)
	for i in int(4.0 * POR_SEGUNDO):
		ataco[0] = ataco[0] or sapo.ataque != ""
		await physics_frame
	_ver("y pelea", ataco[0])

	current_scene.al_reiniciar()
	reload_current_scene()
	await scene_changed
	await _tomar()
	dura = await _ver_saludo()
	_ver("al empezar de nuevo es corto", absf(dura.x - Sapo.ARRANQUE) < 0.1, dura.x)
	_ver("también lo apunta", dura.y < 4.0, dura.y)
	print("fallas: ", fallas)
	quit(int(fallas > 0))
