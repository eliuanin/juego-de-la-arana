extends SceneTree
## La araña muere: queda panza arriba con las patas cerradas y pálida, en el piso, sola o en el aire o trepada; la
## katana y la prenda quedan en el piso; y si le devuelven la vida se para entera.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_muerte.gd

var fallas := 0
var arana: Arana
var jefe: Node3D


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, cuanto: Variant = "") -> void:
	print(("  bien: " if bien else "  FALLA: ") + que + (" (%s)" % str(cuanto) if str(cuanto) != "" else ""))
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _punta(p: PatasArana.Pata) -> Vector3:
	return arana.patas.esqueleto.global_transform * p.punta_doblada


func _revisar(como: String) -> void:
	var piso := arana.patas.suelo_debajo()
	var h := arana.patas.esqueleto
	var cuerpo := h.global_transform * h.get_bone_global_pose(arana.patas._cuerpo) * arana.patas._cuerpo_quieto.affine_inverse()
	_ver(como + ": terminó en el piso", not arana.en_aire and arana.muerte.quieta() and absf(arana.global_position.y - piso) < 0.3)
	_ver("  panza arriba", cuerpo.basis.y.y < -0.9, cuerpo.basis.y.y)
	var medio := (cuerpo * arana.patas._cuerpo_quieto.origin)
	_ver("  apoyada en el lomo", medio.y - piso > 0.3 and medio.y - piso < 0.7, medio.y - piso)
	var lejos := 0.0
	var alto := INF
	for p in arana.patas.patas:
		var d := _punta(p) - medio
		lejos = maxf(lejos, Vector2(d.x, d.z).length())
		alto = minf(alto, d.y)
	_ver("  con las patas cerradas sobre la panza", lejos < 0.9 and alto > 0.4, "%.2f de lejos, %.2f de alto" % [lejos, alto])
	_ver("  pálida", arana.muerte._pintura.size() == 2 and arana.muerte._pintura[0].get_shader_parameter("palidez") == 1.0)
	var katana := arana.patas.katana_en_mundo * KatanaArana.MANO
	_ver("  la katana quedó en el piso, al lado", absf(katana.y - arana.patas._suelo_en(katana).y) < 0.2 and katana.distance_to(arana.global_position) < 8.0, katana - arana.global_position)


func _revivir() -> void:
	arana.vida.actual = arana.vida.maxima
	await _esperar(0.6)
	var h := arana.patas.esqueleto
	_ver("  con vida otra vez, se para", not arana.muerte.activa and (h.global_basis * h.get_bone_global_pose(arana.patas._cuerpo).basis * arana.patas._cuerpo_quieto.basis.inverse()).y.y > 0.9
			and arana.muerte._pintura[0].get_shader_parameter("palidez") == 0.0)


func _matar() -> void:
	arana.vida.recibir(Golpe.new(99999.0, 1.0, jefe))


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	await _esperar(0.3)
	arana = e.arana
	jefe = e.jefe
	jefe.ataca = false
	arana.controlada = false
	arana.colocar(Vector3(0, arana.global_position.y, arana.global_position.z))
	var lugar := arana.global_position
	for prenda: String in ["", "sombrero", "tambor", "garras"]:
		if prenda:
			arana.call("llevar_" + prenda, true)
		arana.colocar(lugar)
		var lejos_antes := arana.global_position.distance_to(jefe.global_position)
		_matar()
		await _esperar(0.05)
		arana.pedir_ataque()
		arana.direccion = Vector2.RIGHT
		await _esperar(1.0)
		arana.direccion = Vector2.ZERO
		_ver("al segundo del golpe ya está panza arriba", arana.muerte._vuelta() >= 1.0 and not arana.en_aire)
		_ver("  y cayó para el lado contrario al jefe", arana.global_position.distance_to(jefe.global_position) > lejos_antes + 1.5, arana.global_position.distance_to(jefe.global_position) - lejos_antes)
		_ver("sin vida no ataca", not arana.katana.atacando())
		await _esperar(4.3)
		_revisar("parada" + (" con " + prenda if prenda else ""))
		if arana.muerte._prenda:
			var suelta := arana.muerte._prenda
			_ver("  se le cayó lo que llevaba", suelta.get_parent() == arana.get_parent() and suelta.global_position.y - arana.global_position.y < 1.5, suelta.global_position - arana.global_position)
		await _revivir()
		if prenda:
			_ver("  y lo tiene puesto de nuevo", arana.get(prenda) != null)
	arana.salto.pedir()
	await _esperar(0.25)
	_ver("saltó", arana.en_aire)
	_matar()
	await _esperar(7.0)
	_revisar("en el aire")
	await _revivir()
	arana.tirar_telarana(arana.global_position + Vector3(0, 14, 0.5))
	await _esperar(0.35)
	_ver("va por la telaraña o está pegada", arana.en_aire)
	_matar()
	await _esperar(7.0)
	_revisar("por la telaraña")
	await _revivir()
	arana.vida.actual = 0.0  # como en el estómago del sapo: sin golpe
	arana.vida.agotada.emit()
	await _esperar(5.5)
	_revisar("sin que la golpeen")
	print("OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
