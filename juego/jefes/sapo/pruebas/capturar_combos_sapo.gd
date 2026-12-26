extends SceneTree
## Filma las frases del sapo, uno por uno, con el nombre escrito arriba. La araña desvía los manotazos. Con --write-movie sale un video:
## godot --path juego --fixed-fps 30 --write-movie SALIDA.avi --script res://jefes/sapo/pruebas/capturar_combos_sapo.gd
## Con "-- 0", "-- 1"... filma solo esa toma.

## Título, pasos, a qué distancia arranca la araña, y si está enojado.
const TOMAS := [
	["De cerca, y termina con el doble tamborazo", ["seco", "seco", "seco", "doble"], 9.0, false],
	["A media distancia, y termina con la lengua", ["seco", "seco", "grave", "lengua"], 15.0, false],
	["De lejos", ["seco", "grave", "seco", "doble"], 22.0, false],
	["Con lluvia: el tercer golpe no llega", ["seco", "grave", "silencio", "lengua"], 14.0, true],
	["Con lluvia: redoble y lengua", ["redoble", "lengua"], 15.0, true],
	["Con lluvia: dos saltos seguidos", ["salto", "salto"], 12.0, true],
]

var arana: Arana
var sapo: Sapo
var cam := Camera3D.new()
var _sigue := Vector3.ZERO


func _initialize() -> void:
	_filmar()


func _physics_process(delta: float) -> bool:
	if sapo and cam.is_inside_tree():
		_sigue = _sigue.lerp((sapo.global_position + arana.global_position) / 2.0, 1.0 - exp(-3.0 * delta))
		cam.global_position = _sigue + Vector3(19, 11, -13)
		cam.look_at(_sigue + Vector3.UP * 2.5)
		cam.make_current()
	return false


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _filmar() -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	sapo = e.get_node("Sapo")
	arana = e.get_node("Arana")
	sapo.ataca = false
	await physics_frame
	arana.controlada = false
	arana.vida.inmortal = true
	sapo._espera_tragar = INF
	sapo._espera_inflar = INF
	for capa: CanvasLayer in e.find_children("*", "CanvasLayer", true, false):
		capa.hide()
	cam.fov = 50.0
	root.add_child(cam)
	var capa := CanvasLayer.new()
	var texto := Label.new()
	texto.position = Vector2(24, 16)
	texto.add_theme_font_size_override("font_size", 28)
	texto.add_theme_constant_override("outline_size", 10)
	texto.add_theme_color_override("font_outline_color", Color("1b1218"))
	capa.add_child(texto)
	root.add_child(capa)
	var cuales := OS.get_cmdline_user_args()
	for toma: Array in TOMAS:
		if not cuales.is_empty() and str(TOMAS.find(toma)) not in cuales:
			continue
		if toma[3] and not sapo.enojado:
			texto.text = "Con menos de media vida se enoja"
			sapo.vida.actual = sapo.vida.maxima * Sapo.FURIA_DESDE
			sapo.vida.recibir(Golpe.new(1.0))
			await _esperar(1.8)
		texto.text = toma[0]
		sapo.global_position = Vector3(0, 0, 8)
		sapo.rotation.y = PI
		await _esperar(0.05)  # que el choque llegue antes que la araña: si no, la escupe como si la tuviera adentro
		arana.colocar(Vector3(2, 0, 8.0 - toma[2]))
		arana.rotation.y = 0.0
		_sigue = (sapo.global_position + arana.global_position) / 2.0
		sapo._combo.assign(toma[1])
		sapo._combo_largo = false
		sapo._descanso = 0.6
		sapo.ataca = true
		var pidio := false
		while not sapo._combo.is_empty() or sapo.ataque != "":
			await physics_frame
			if sapo.ataque != "manotazo":
				pidio = false
			elif not pidio and not sapo._hecho and sapo._t > Sapo.MANOTAZO_PEGA / sapo._ritmo - 0.09:
				pidio = true
				arana.desvio.pedir()
			elif sapo._hecho:
				pidio = false
		sapo.ataca = false
		await _esperar(0.9)
	quit()
