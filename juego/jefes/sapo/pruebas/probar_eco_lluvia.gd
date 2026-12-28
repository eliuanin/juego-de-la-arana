extends SceneTree
## Lo nuevo del sapo: el eco del tambor (las ondas ámbar rebotan una vez en el vidrio), la lluvia de la
## segunda fase (la araña más lenta y sin telarañas) y la lengua que queda de trofeo en la casa.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/sapo/pruebas/probar_eco_lluvia.gd

const ARCHIVO := "user://progreso_eco_lluvia.cfg"
var fallas := 0


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	Progreso.archivo = ARCHIVO
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _ondas() -> Array:
	return current_scene.get_children().filter(func(n: Node) -> bool: return n is OndaRecta)


func _probar() -> void:
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	change_scene_to_file("res://terrarios/pelea_sapo.tscn")
	await _esperar(0.5)
	var sapo: Sapo = current_scene.get_node("Sapo")
	var arana: Arana = current_scene.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	sapo.vida.inmortal = false
	await _esperar(2.5)
	arana.colocar(Vector3(0, 0, -25))  # lejos de las ondas

	# ---- el eco
	var terrario: Node3D = get_first_node_in_group("terrario")
	var borde: float = terrario.global_position.x + Terrario.INTERIOR.end.x
	for eco: bool in [true, false]:
		var onda := OndaRecta.new()
		onda.ambar = eco
		onda.eco = eco
		onda.autor = sapo
		onda.direccion = Vector3.RIGHT
		onda.position = Vector3(borde - 12.0, 0.0, 12.0)
		current_scene.add_child(onda)
		await _esperar(1.0)
		var ecos := _ondas().filter(func(o: OndaRecta) -> bool: return o.es_eco)
		if eco:
			_ver("la ámbar rebota en el vidrio y vuelve", ecos.size() == 1 and ecos[0].direccion.dot(Vector3.LEFT) > 0.95, ecos.size())
			await _esperar(1.5)
			_ver("el eco no vuelve a rebotar", _ondas().is_empty(), _ondas().size())
		else:
			_ver("la celeste no hace eco", ecos.is_empty(), ecos.size())
	# el eco le pega a la araña que está atrás
	arana.colocar(Vector3(borde - 18.0, 0, 12.0 + 0.0))
	await _esperar(0.3)
	var antes := arana.vida.actual
	arana.vida.inmortal = false
	var onda := OndaRecta.new()
	onda.ambar = true
	onda.eco = true
	onda.autor = sapo
	onda.direccion = Vector3.RIGHT
	onda.position = Vector3(borde - 12.0, 0.0, 12.0)
	current_scene.add_child(onda)
	await _esperar(1.5)
	_ver("el eco le pega a la que estaba atrás", arana.vida.actual < antes, antes - arana.vida.actual)
	arana.vida.actual = arana.vida.maxima
	arana.vida.inmortal = true

	# ---- la lluvia
	arana.colocar(Vector3(0, 0, -20))
	await _esperar(0.3)
	var paso_seco := await _rapidez(arana)
	_ver("antes de enojarse no llueve", not sapo.lluvia.activa and not arana.mojada)
	sapo.vida.recibir(Golpe.new(sapo.vida.maxima * 0.55, 1.0, null))
	await _esperar(Sapo.LLUVIA_EMPIEZA + 0.3)
	_ver("con media vida se enoja, croa, toca el tambor y llueve", sapo.enojado and sapo.lluvia.activa and arana.mojada)
	arana.colocar(Vector3(0, 0, -20))
	await _esperar(0.3)
	var paso_mojado := await _rapidez(arana)
	_ver("mojada anda más lenta", absf(paso_mojado / paso_seco - Arana.MOJADA) < 0.08, "%.2f de %.2f" % [paso_mojado, paso_seco])
	var seda: float = arana.seda.actual
	arana.tirar_telarana(arana.global_position + Vector3(0, 10, 6))
	await _esperar(0.3)
	_ver("mojada no tira telarañas", arana.seda.actual >= seda and not arana._enganchada, arana.seda.actual)
	sapo.vida.recibir(Golpe.new(sapo.vida.maxima, 1.0, null))
	await _esperar(0.5)
	_ver("al vencerlo para de llover", not sapo.lluvia.activa and not arana.mojada)

	# ---- la lengua de trofeo
	_ver("vencerlo queda guardado y el cartel nombra la lengua", Progreso.vencido("sapo") and "lengua" in current_scene.cartel.text, current_scene.cartel.text)
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(0.5)
	var lengua := current_scene.get_node_or_null("LenguaSapo")
	_ver("en la casa cuelga la lengua del sapo", lengua != null and lengua.get_child_count() > 0)
	DirAccess.remove_absolute(ARCHIVO)
	Progreso.olvidar()
	change_scene_to_file("res://terrarios/casa.tscn")
	await _esperar(0.5)
	_ver("sin vencerlo no está", current_scene.get_node_or_null("LenguaSapo") == null)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Cuántos metros por segundo camina en línea recta.
func _rapidez(arana: Arana) -> float:
	arana.direccion = Vector2(1, 0)
	await _esperar(0.6)
	var desde := arana.global_position
	await _esperar(1.0)
	arana.direccion = Vector2.ZERO
	return Vector2(arana.global_position.x - desde.x, arana.global_position.z - desde.z).length()
