extends SceneTree
## Yendo por la telaraña, saltar corta el viaje: sale volando con el envión, cae donde uno quiere
## y puede pegar desde el aire.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_tela_salto.gd

const DESDE := Vector3(-5, 0, -4)
const PARED := Vector3(-26, 5.5, -4)  # la pared izquierda, alta: sin saltar se queda pegada

var arana: Arana
var fallas := 0
var _pego := false


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


## Tira la telaraña y espera a que se enganche y vaya un rato por ella.
func _ir_por_la_tela(lleva := 0.25) -> bool:
	arana.colocar(DESDE)
	arana.direccion = Vector2.ZERO
	await _esperar(0.6)
	_pego = false
	arana.tirar_telarana(PARED)
	for i in 240:
		await physics_frame
		if _pego:
			break
	await _esperar(lleva)
	return arana._enganchada


## Espera a que toque el piso (o se pegue). Devuelve los segundos, o -1.
func _caer() -> float:
	for i in 480:
		await physics_frame
		if not arana.en_aire or arana.pegada:
			return i / 120.0
	return -1.0


func _probar() -> void:
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	arana.telarana.pegada.connect(func(_p: Vector3, _n: Vector3, _c: Node3D) -> void: _pego = true)
	await _esperar(0.3)

	# sin saltar, como siempre: llega a la pared alta y se queda pegada
	await _ir_por_la_tela()
	await _caer()
	_comprobar(arana.pegada, "sin saltar llega y se queda pegada a la pared")

	# saltando en el camino: corta el viaje
	_comprobar(await _ir_por_la_tela(), "va por la telaraña")
	var antes := arana.velocity
	var x0 := arana.global_position.x
	arana.salto.pedir()
	await physics_frame
	await physics_frame
	_comprobar(not arana._enganchada and arana.en_aire and arana.en_envion(), "saltar corta el viaje por la telaraña")
	_comprobar(arana.telarana._enganche == null, "el hilo se suelta")
	var plano := Vector2(arana.velocity.x, arana.velocity.z).length()
	_comprobar(plano >= Vector2(antes.x, antes.z).length() * 0.95, "sigue con el envión que traía (%.1f m/s)" % plano)
	_comprobar(arana.velocity.y > SaltoArana.IMPULSO * 0.8, "y sube como un salto (%.1f m/s)" % arana.velocity.y)
	var t := await _caer()
	var x1 := arana.global_position.x
	_comprobar(t > 0.0 and not arana.pegada, "cae al piso en vez de pegarse a la pared (%.2f s)" % t)
	_comprobar(x0 - x1 > 4.0, "sale lejos: %.1f m más allá de donde saltó" % (x0 - x1))
	_comprobar(not arana.en_envion(), "al tocar el piso se termina el envión")

	# apretando para atrás frena y cae antes: se elige dónde caer
	await _ir_por_la_tela()
	x0 = arana.global_position.x
	arana.salto.pedir()
	await physics_frame
	await physics_frame
	arana.direccion = Vector2(1, 0)  # para atrás del viaje (iba hacia -x)
	await _caer()
	arana.direccion = Vector2.ZERO
	_comprobar(x0 - arana.global_position.x < x0 - x1 - 1.5, "apretando para atrás frena (%.1f m contra %.1f)" % [x0 - arana.global_position.x, x0 - x1])

	# apretando para adelante no frena como un salto común
	await _ir_por_la_tela()
	arana.salto.pedir()
	await physics_frame
	await physics_frame
	arana.direccion = Vector2(-1, 0)
	await _esperar(0.3)
	var rapido := Vector2(arana.velocity.x, arana.velocity.z).length()
	_comprobar(rapido > arana.velocidad * SaltoArana.AVANCE * 1.5, "apretando para adelante no pierde el envión (%.1f m/s)" % rapido)
	arana.direccion = Vector2.ZERO
	await _caer()

	# y desde ese salto se pega en el aire
	await _ir_por_la_tela()
	arana.salto.pedir()
	await physics_frame
	await physics_frame
	await _esperar(0.1)
	arana.pedir_ataque()
	await physics_frame
	var golpe := arana.katana.golpe
	_comprobar(arana.en_aire and golpe in [KatanaArana.EN_CAIDA, KatanaArana.CLAVADA], "ataca desde el aire con el corte en caída (golpe %d)" % golpe)
	await _caer()
	await _esperar(1.0)

	# en el aire sin telaraña no hay doble salto
	arana.colocar(DESDE)
	await _esperar(0.5)
	arana.salto.pedir()
	await _esperar(0.2)
	var vy := arana.velocity.y
	arana.salto.pedir()
	await _esperar(0.05)
	_comprobar(arana.velocity.y < vy, "saltando común, otro salto en el aire no hace nada")
	await _caer()

	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
