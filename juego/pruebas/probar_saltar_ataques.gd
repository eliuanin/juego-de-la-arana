extends SceneTree
## Lo que el salto y el dash tienen que pasar: la onda redonda del sapo por arriba, y salir con un solo dash de lo que
## brota del piso (la cola enterrada del escorpión y las hoces de la mantis).
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_saltar_ataques.gd

const LIBRE := Vector3(3, 0, -1)
const LEJOS := 17.0       # a cuánto de la araña nace la onda
const BROTA := 2.1        # hasta dónde llega lo que brota: EfectoHoz.RADIO + BROTE.x (la cola enterrada, 1,8)
const MARGEN := 0.6       # cuánto más allá del borde tiene que dejarla el dash

var arana: Arana
var golpes := 0
var fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


## Le tira la onda y salta este rato antes de que llegue. Devuelve si la pasó.
func _pasa_la_onda(antes: float) -> bool:
	arana.colocar(LIBRE)
	await _esperar(0.3)
	golpes = 0
	var onda := OndaRedonda.new()
	onda.position = LIBRE + Vector3(-LEJOS, 0, 0)
	arana.get_parent().add_child(onda)
	var llega := (LEJOS - OndaRedonda.ANCHO / 2.0 - OndaRedonda.DESDE) / OndaRedonda.VELOCIDAD
	await _esperar(llega - antes)
	arana.salto.pedir()
	await _esperar(antes + 0.8)
	onda.queue_free()
	return golpes == 0


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	(casa.get_node("Muneco") as Muneco).palo.activo = false
	arana.controlada = false
	arana.vida.inmortal = true
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)

	var ventana := 0.0
	for i in 16:
		if await _pasa_la_onda(i * 0.05):
			ventana += 0.05
	_comprobar(ventana > 0.56, "la onda del sapo se pasa saltando en cualquier momento de los últimos %.2f s" % ventana)
	_comprobar(not await _pasa_la_onda(-0.2), "sin saltar a tiempo la onda le pega")

	for lado: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK]:
		arana.colocar(LIBRE)
		await _esperar(0.3)
		arana.salto.pedir(lado)
		await _esperar(SaltoArana.DURACION + 0.02)
		var d := arana.global_position - LIBRE
		_comprobar(Vector2(d.x, d.z).length() > BROTA + MARGEN, "un dash sale de lo que brota del piso (%.2f)" % Vector2(d.x, d.z).length())

	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit(fallas)
