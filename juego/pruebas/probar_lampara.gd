extends SceneTree
## La araña no puede quedar atrapada entre la lámpara y el techo del terrario del escorpión, ni salir arriba de
## la tapa. Se cuelga de la lámpara desde varios lados, camina, se suelta y tiene que terminar en el piso.
## También sin el tope de la lámpara (lo que la salva entonces es que nunca queda encajada en el aire ni
## arriba de la tapa), y puesta a mano arriba de la tapa.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_lampara.gd

const LAMPARA := Vector3(0, 16.8, 10)

var fallas := 0
var arana: Arana


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _probar() -> void:
	for con_tope: bool in [true, false]:
		var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
		root.add_child(e)
		await physics_frame
		e.get_node("Salida").free()
		if not con_tope:
			e.get_node("Terrario/Modelo/Lampara/Tope").free()
		arana = e.get_node("Arana")
		arana.controlada = false
		arana.vida.inmortal = true
		var esc: Node3D = e.get_node("Escorpion")
		esc.position = Vector3(-20, 0, -15)
		esc.process_mode = Node.PROCESS_MODE_DISABLED
		var trabadas := 0
		var arriba := 0
		var tiros := 0
		for desde: Vector3 in [Vector3(0, 0, 18), Vector3(8, 0, 10), Vector3(-8, 0, 10), Vector3(0, 0, 4), Vector3(4, 0, 14), Vector3(-5, 0, 15)]:
			for objetivo: Vector3 in [LAMPARA + Vector3(0, 0.5, 0), LAMPARA + (desde - LAMPARA) * Vector3(1, 0, 1) / Vector3(desde - LAMPARA).length() + Vector3(0, 1.2, 0)]:
				arana.colocar(desde)
				await _esperar(0.3)
				arana.tirar_telarana(objetivo)
				var alto := 0.0
				for k in 300:
					await physics_frame
					alto = alto if arana.pegada else maxf(alto, arana.global_position.y)
				for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					arana.direccion = d
					for k in 144:
						await physics_frame
						alto = alto if arana.pegada else maxf(alto, arana.global_position.y)
				arana.direccion = Vector2.ZERO
				arana.soltarse()
				for k in 360:
					await physics_frame
					alto = alto if arana.pegada else maxf(alto, arana.global_position.y)
				tiros += 1
				if arana.en_aire or arana.global_position.y > 12.0:
					trabadas += 1
					print("  quedó en ", arana.global_position, " colgándose desde ", desde)
				arriba += int(alto > Terrario.INTERIOR.end.y - 0.3)
		var como := "con el tope de la lámpara" if con_tope else "sin el tope"
		_ver("%s nunca queda trabada arriba: se suelta y cae" % como, trabadas == 0, "%d de %d" % [trabadas, tiros])
		_ver("  y suelta nunca está arriba de la tapa", arriba == 0, arriba)
		if not con_tope:
			# puesta a mano arriba de la tapa: vuelve adentro enseguida
			arana.colocar(Vector3(6, Terrario.INTERIOR.end.y + 0.6, -4))
			arana.en_aire = true
			await _esperar(0.2)
			_ver("arriba de la tapa vuelve adentro", arana.global_position.y < Terrario.INTERIOR.end.y - Arana.ALTO, arana.global_position)
			await _esperar(2.0)
			_ver("  y cae al piso", not arana.en_aire and arana.global_position.y < 1.0, arana.global_position)
		e.free()
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
