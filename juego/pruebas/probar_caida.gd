extends SceneTree
## El ataque en el aire se corre un poco hacia el enemigo: pega más seguido, pero no siempre.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_caida.gd [-- escorpion | sapo]

var arana: Arana
var enemigo: Node3D
var fallas := 0
var toques := 0
var trabadas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


## Cae atacando desde esa altura y a esa distancia. Devuelve qué tan lejos del centro llegó.
func _caer(alto: float, lejos: Vector3, mirando := Vector3.ZERO, aprieta := Vector2.ZERO, camina := Vector3.ZERO) -> float:
	enemigo.global_position = Vector3.ZERO
	arana.katana.cancelar()
	arana.colocar(lejos + Vector3.UP * alto)
	var hacia := mirando if mirando != Vector3.ZERO else Vector3.FORWARD
	arana.rotation.y = atan2(hacia.x, hacia.z)
	arana.direccion = aprieta
	arana.en_aire = true
	toques = 0
	await physics_frame
	arana.katana.atacar()
	var cerca := INF
	for i in 300:
		enemigo.global_position += camina / 120.0
		await physics_frame
		var d := arana.global_position - enemigo.global_position
		cerca = minf(cerca, Vector2(d.x, d.z).length())
		if not arana.en_aire and not arana.katana.atacando():
			break
	trabadas += int(arana.en_aire)
	return cerca


func _contar(jefe: String, alto: float, lejos: float, camina := Vector3.ZERO) -> int:
	var pega := 0
	for i in 6:
		var a := TAU * i / 6.0
		await _caer(alto, Vector3(cos(a), 0, sin(a)) * lejos, Vector3.ZERO, Vector2.ZERO, camina)
		pega += int(toques > 0)
		if toques > 1:
			_comprobar(false, "%s: pega una sola vez" % jefe)
	return pega


func _probar() -> void:
	var partes := OS.get_cmdline_user_args()
	for jefe: Array in [["escorpion", "Escorpion"], ["sapo", "Sapo"]]:
		if partes and not jefe[0] in partes:
			continue
		var e: Node3D = load("res://terrarios/pelea_%s.tscn" % jefe[0]).instantiate()
		root.add_child(e)
		await process_frame
		arana = e.get_node("Arana")
		arana.controlada = false
		enemigo = e.get_node(jefe[1])
		enemigo.set_physics_process(false)
		for v: Vida in enemigo.find_children("*", "Vida", true, false):
			v.inmortal = true
			v.golpeada.connect(func(_g: Golpe) -> void: toques += 1)
		for alto: float in [4.0, 9.0]:
			for lejos: float in [2.0, 4.5, 7.5]:
				arana.ayuda_caida = false
				var sin_ayuda := await _contar(jefe[0], alto, lejos)
				arana.ayuda_caida = true
				var con := await _contar(jefe[0], alto, lejos)
				var anda := await _contar(jefe[0], alto, lejos, Vector3(3, 0, 0))
				var texto := "%s, de %.0f de alto y a %.1f: pega %d de 6 sin ayuda, %d con ayuda, %d si camina" % [jefe[0], alto, lejos, sin_ayuda, con, anda]
				if lejos < 5.0:
					_comprobar(con >= 5 and con >= sin_ayuda and anda >= 5, texto)
				else:  # tan lejos ya no ayuda
					_comprobar(con <= sin_ayuda + 1, texto)
		arana.ayuda_caida = false
		var solo := await _caer(9.0, Vector3(0, 0, 4.5))
		arana.ayuda_caida = true
		var ayudada := await _caer(9.0, Vector3(0, 0, 4.5))
		var se_va := await _caer(9.0, Vector3(0, 0, 4.5), Vector3.ZERO, Vector2(0, 1))
		_comprobar(ayudada < solo and se_va >= 4.4, "se corre hacia el centro (llega a %.1f en vez de %.1f), y apretando para el otro lado no (%.1f)" % [ayudada, solo, se_va])
		_comprobar(trabadas == 0, "%s: siempre termina en el piso (%d trabadas)" % [jefe[0], trabadas])
		e.free()
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
