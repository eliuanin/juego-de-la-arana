extends SceneTree
## El giro del sapo: lento, con las patas clavadas en el piso y levantándolas de a una, y se le puede ganar el costado.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/sapo/pruebas/probar_giro_sapo.gd

const CENTRO := Vector3(0, 0, 6)

var fallas := 0
var arana: Arana
var sapo: Sapo
var _huesos: Skeleton3D


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _pie(lado: String) -> Vector3:
	return _huesos.global_transform * _huesos.get_bone_global_pose(_huesos.find_bone("pie_" + lado)).origin


## Mira a -Z, con la araña a tantos grados de su frente.
func _poner(grados: float, lejos := 14.0) -> void:
	sapo.ataca = false
	sapo.ataque = ""
	sapo._combo.clear()
	sapo.modelo.descansar()
	sapo.global_position = CENTRO
	sapo.rotation.y = PI
	arana.colocar(CENTRO + Vector3.BACK.rotated(Vector3.UP, PI + deg_to_rad(grados)) * lejos)
	await _esperar(0.6)


## Lo mira girar: cuánto patina la pata apoyada, cuánto suben, cuántos pasos da y cuánto tarda.
func _mirar_giro(segundos: float) -> Dictionary:
	var antes := {"L": _pie("L"), "R": _pie("R")}
	var d := {"patina": 0.0, "sube": {"L": 0.0, "R": 0.0}, "pasos": 0, "tuerce": 0.0, "tarda": -1.0, "rapido": 0.0}
	var piso := {"L": antes.L.y, "R": antes.R.y}
	var pata := -1
	var apoyadas := [0, 0]
	var giro := sapo.rotation.y
	for i in int(segundos * 120):
		await physics_frame
		var m: Node3D = sapo.modelo
		d.rapido = maxf(d.rapido, absf(angle_difference(giro, sapo.rotation.y)) * 120.0)
		giro = sapo.rotation.y
		if m._pata != pata:
			d.pasos += int(m._pata >= 0)
			pata = m._pata
		for k in 2:
			var lado: String = ["L", "R"][k]
			var p := _pie(lado)
			apoyadas[k] = 0 if m._pata == k else apoyadas[k] + 1
			if apoyadas[k] > 2:
				d.patina = maxf(d.patina, Vector2(p.x - antes[lado].x, p.z - antes[lado].z).length() * 120.0)
			d.sube[lado] = maxf(d.sube[lado], p.y - piso[lado])
			d.tuerce = maxf(d.tuerce, absf(m.torcida(k)))
			antes[lado] = p
		var falta := arana.global_position - sapo.global_position
		if d.tarda < 0.0 and absf(angle_difference(sapo.rotation.y, atan2(falta.x, falta.z))) < Sapo.DE_FRENTE:
			d.tarda = i / 120.0
	return d


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	arana = e.get_node("Arana")
	sapo = e.get_node("Sapo")
	arana.controlada = false
	arana.vida.inmortal = true
	sapo.ataca = false
	_huesos = sapo.modelo._huesos

	for grados: float in [90.0, -90.0, 170.0]:
		await _poner(grados)
		sapo.ataca = true
		sapo._descanso = 99.0
		var d := await _mirar_giro(6.0)
		var debe := (deg_to_rad(absf(grados)) - Sapo.DE_FRENTE) / Sapo.GIRO
		_ver("a %.0f grados: tarda lo que tiene que tardar" % grados, absf(d.tarda - debe) < 0.35, [d.tarda, debe])
		_ver("  con las dos patas, de a una", d.sube.L > 0.5 and d.sube.R > 0.5 and d.pasos >= 4, d)
		_ver("  y la apoyada no patina", d.patina < 0.6, d.patina)
		_ver("  termina quieto y derecho", not sapo.modelo.pisando() and absf(sapo.modelo.torcida(0)) < 0.07 and absf(sapo.modelo.torcida(1)) < 0.07 and sapo.modelo.animacion.current_animation == "reposo", [sapo.modelo.torcida(0), sapo.modelo.torcida(1)])

	# apuntando un golpe también da pasos
	await _poner(50.0)
	sapo.atacar("golpe_tambor")
	var g := await _mirar_giro(2.0)
	_ver("apuntando el tambor también da pasos y no patina", g.pasos >= 2 and g.patina < 0.6 and g.sube.L > 0.5, g)

	# lo que tira sale para adelante
	await _poner(100.0, 9.0)
	sapo.rotation.y = PI
	sapo._meta = arana.global_position
	sapo._largar(Sapo.TAMBORES.golpe_tambor, 0.0)
	var torcida := 9.0
	for n in e.get_children():
		if n is OndaRecta:
			torcida = absf(angle_difference(PI, atan2(n.direccion.x, n.direccion.z)))
			n.queue_free()
	_ver("la onda no sale de costado", torcida <= Sapo.TUERCE + 0.01, torcida)

	# corriendo alrededor, pegada, le gana el costado; caminando no
	for rapido: bool in [true, false]:
		await _poner(0.0, 9.0)
		sapo.ataca = true
		sapo._descanso = 99.0
		var angulo := PI
		var peor := 0.0
		for i in 6 * 120:
			angulo += (arana.velocidad_correr if rapido else arana.velocidad) / 9.0 / 120.0
			arana.global_position = CENTRO + Vector3.BACK.rotated(Vector3.UP, angulo) * 9.0
			await physics_frame
			peor = maxf(peor, absf(angle_difference(sapo.rotation.y, angulo)))
		_ver("corriendo alrededor le gana el costado" if rapido else "caminando no", peor > 0.7 if rapido else peor < 0.5, peor)

	# y si nunca la encuentra, salta
	await _poner(120.0, 9.0)
	sapo._combo = ["golpe_tambor", "golpe_doble"]
	sapo._combo_largo = true
	sapo._descanso = 0.0
	sapo.ataca = true
	var espera := 0.0
	while sapo.ataque == "" and espera < 5.0:
		await physics_frame
		espera += 1.0 / 120.0
		arana.global_position = sapo.global_position - sapo.global_basis.z * 9.0
	_ver("si siempre se le va atrás, al rato salta", sapo.ataque == "salto" and absf(espera - Sapo.PACIENCIA) < 0.1, [sapo.ataque, espera])
	e.free()
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
