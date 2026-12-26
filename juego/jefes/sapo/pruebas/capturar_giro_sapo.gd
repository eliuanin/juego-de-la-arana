extends SceneTree
## Filma al sapo girando: descansando, apuntando un golpe y saltando. Con --write-movie sale un video:
## godot --path juego --fixed-fps 30 --write-movie SALIDA.avi --script res://jefes/sapo/pruebas/capturar_giro_sapo.gd
## Con "-- descanso", "-- golpe" o "-- salto" filma solo esa parte.

var arana: Arana
var sapo: Sapo
var _textos := {"descanso": "La busca con pasos", "golpe": "Apuntando un golpe", "salto": "Salta y se da vuelta en el aire"}


func _initialize() -> void:
	_filmar()


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


## A tantos grados del frente del sapo y a esa distancia.
func _poner(grados: float, lejos: float) -> void:
	arana.colocar(sapo.global_position + sapo.global_basis.z.rotated(Vector3.UP, deg_to_rad(grados)) * lejos)


func _filmar() -> void:
	var partes := OS.get_cmdline_user_args()
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await process_frame
	arana = e.get_node("Arana")
	sapo = e.get_node("Sapo")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	sapo.modelo.descansar()
	sapo.modelo.animacion.advance(0.4)
	for capa: CanvasLayer in e.find_children("*", "CanvasLayer", true, false):
		capa.hide()
	for tronco: Node3D in e.find_children("Colgante*", "Node3D", true, false):
		tronco.hide()
	var cam := Camera3D.new()  # quieta: así se ve que las patas no patinan
	cam.fov = 40.0
	cam.far = 900.0
	e.add_child(cam)
	cam.make_current()
	cam.global_position = sapo.global_position + sapo.global_basis * Vector3(-13, 8, 22)
	cam.look_at(sapo.global_position + Vector3(0, 4.2, 0))
	var capa := CanvasLayer.new()
	var texto := Label.new()
	texto.position = Vector2(36, 24)
	texto.add_theme_font_size_override("font_size", 40)
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.add_theme_constant_override("outline_size", 12)
	capa.add_child(texto)
	e.add_child(capa)
	var frente := sapo.rotation.y
	for parte: String in _textos:
		if partes and not parte in partes:
			continue
		texto.text = _textos[parte]
		sapo.rotation.y = frente
		_poner(0.0, 14.0)
		await _esperar(0.5)
		match parte:
			"descanso":
				sapo._descanso = 99.0
				sapo.ataca = true
				_poner(95.0, 11.0)
				await _esperar(3.0)
				_poner(-100.0, 11.0)
				await _esperar(3.3)
				sapo.ataca = false
			"golpe":
				_poner(45.0, 13.0)
				sapo.atacar("golpe_tambor")
				await _esperar(2.4)
			"salto":
				_poner(150.0, 13.0)
				sapo.atacar("salto")
				await _esperar(3.6)
	quit()
