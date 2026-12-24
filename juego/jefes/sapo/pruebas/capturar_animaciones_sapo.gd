extends SceneTree
## Filma los movimientos del sapo en su terreno, uno atrás del otro, con el nombre escrito arriba. Con --write-movie sale un video:
## godot --path juego --fixed-fps 30 --write-movie SALIDA.avi --script res://jefes/sapo/pruebas/capturar_animaciones_sapo.gd
## Con "-- tambor", "-- salto", "-- lengua", "-- postura", "-- tragar", "-- inflar", "-- furia" o "-- vencido" filma solo esa parte.

var arana: Arana
var sapo: Sapo
var cam := Camera3D.new()
var texto := Label.new()
var _sigue := Vector3.ZERO
var _gira := 0.0


func _initialize() -> void:
	_filmar()


## De tres cuartos, siguiéndolo un poco por detrás de lo que se mueve.
func _physics_process(delta: float) -> bool:
	if sapo and cam.is_inside_tree():
		_sigue = _sigue.lerp(sapo.global_position, 1.0 - exp(-4.0 * delta))
		_gira = lerp_angle(_gira, sapo.rotation.y, 1.0 - exp(-1.5 * delta))
		cam.global_position = _sigue + Vector3(-13, 9, 22).rotated(Vector3.UP, _gira)
		cam.look_at(_sigue + Vector3(0, 5.4, 2).rotated(Vector3.UP, _gira))
	return false


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


## Un lugar visto desde el sapo: a su izquierda y hacia adelante.
func _lugar(izquierda: float, adelante: float) -> Vector3:
	return sapo.global_position + sapo.global_basis * Vector3(izquierda, 0, adelante)


func _ataque(nombre: String, lugar: Vector3, despues := 0.0) -> void:
	arana.colocar(lugar)
	arana.vida.actual = arana.vida.maxima
	await _esperar(0.4)
	sapo.atacar(nombre)
	while sapo.ataque != "":
		await physics_frame
		if sapo.estomago.adentro and sapo._t > 1.0:
			sapo._escupir()
	await _esperar(despues)


func _filmar() -> void:
	var partes := OS.get_cmdline_user_args()
	for parte: String in ["tambor", "salto", "lengua", "postura", "tragar", "inflar", "furia", "vencido"]:
		if partes.is_empty() or parte in partes:
			var e := await _empezar()
			await call("_parte_" + parte)
			e.free()
	quit()


func _empezar() -> Node3D:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await process_frame  # recién ahí están listos
	arana = e.get_node("Arana")
	sapo = e.get_node("Sapo")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	sapo._espera_tragar = INF
	for capa: CanvasLayer in e.find_children("*", "CanvasLayer", true, false):
		capa.hide()
	for tronco: Node3D in e.find_children("Colgante*", "Node3D", true, false):
		tronco.hide()  # tapan la cámara cuando salta
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 900.0
	e.add_child(cam)
	cam.make_current()
	_sigue = sapo.global_position
	_gira = sapo.rotation.y
	arana.colocar(_lugar(3, 16))
	sapo.modelo.descansar()  # la reverencia va solo en la primera parte
	sapo.modelo.animacion.advance(0.4)
	var capa := CanvasLayer.new()
	capa.layer = 50
	texto = Label.new()
	texto.position = Vector2(36, 24)
	texto.add_theme_font_size_override("font_size", 40)
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.add_theme_constant_override("outline_size", 12)
	capa.add_child(texto)
	e.add_child(capa)
	return e


func _parte_tambor() -> void:
	texto.text = "Reverencia"
	sapo.modelo.hacer("reverencia")
	await _esperar(2.1)
	texto.text = "Tambor"
	await _ataque("golpe_tambor", _lugar(0, 16))
	texto.text = "Tambor doble"
	await _ataque("golpe_doble", _lugar(0, 16))


func _parte_salto() -> void:
	texto.text = "Salto con el tambor"
	await _ataque("salto", _lugar(3, 10), 1.4)


func _parte_lengua() -> void:
	texto.text = "Lengua"
	await _ataque("lengua", _lugar(2, 17), 0.9)


func _parte_postura() -> void:
	texto.text = "Pierde la postura"
	await _esperar(0.3)
	for i in sapo.vida.postura():
		sapo.al_ser_desviado(Golpe.new(1.0, 1.0, sapo))
	await _esperar(Sapo.POSTURA_ROTA + 0.5)


func _parte_tragar() -> void:
	texto.text = "Se la traga y la escupe"
	sapo._espera_tragar = 0.0
	await _ataque("lengua", _lugar(0, 15), 2.6)


func _parte_inflar() -> void:
	texto.text = "Se infla"
	await _ataque("inflar", _lugar(0, 14), 1.4)
	texto.text = "Gira"
	arana.colocar(_lugar(14, -9))
	sapo.ataca = true
	sapo._descanso = 99.0
	await _esperar(1.5)


func _parte_furia() -> void:
	texto.text = "Se enoja"
	sapo.vida.actual = sapo.vida.maxima * Sapo.FURIA_DESDE + 1.0
	sapo.vida.recibir(Golpe.new(5.0, 1.0))
	await _esperar(1.6)
	texto.text = "Redoble, una mano y la otra"
	await _ataque("redoble", _lugar(0, 16))


func _parte_vencido() -> void:
	texto.text = "Vencido"
	await _esperar(0.3)
	sapo.vida.recibir(Golpe.new(5000.0, 1.0))
	await _esperar(4.2)
