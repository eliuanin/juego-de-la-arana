extends SceneTree
## Que la araña no quede nunca abajo del piso ni del otro lado del vidrio:
## - el sapo le cae encima estando parada, en el aire, enganchada y arriba de él, y no la hunde;
## - si igual termina afuera, vuelve sola a un lugar libre y sigue caminando, en los dos terrarios de pelea.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_afuera.gd [-- caidas|volver]

const ESCENAS := ["res://terrarios/pelea_escorpion.tscn", "res://terrarios/pelea_sapo.tscn"]
const CAIDAS := 60

var fallas := 0
var azar := RandomNumberGenerator.new()
var arana: Arana


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _probar() -> void:
	azar.seed = 5
	var partes := OS.get_cmdline_user_args()
	for ruta: String in ESCENAS:
		var e: Node3D = load(ruta).instantiate()
		root.add_child(e)
		await _pasar(30)
		arana = e.get_node("Arana")
		arana.controlada = false
		arana.vida.inmortal = true
		print(ruta.get_file())
		if e.has_node("Sapo"):
			e.get_node("Sapo").ataca = false
			if partes.is_empty() or "caidas" in partes:
				await _caidas(e)
		else:
			e.get_node("Escorpion").process_mode = Node.PROCESS_MODE_DISABLED
		if partes.is_empty() or "volver" in partes:
			await _volver(e.get_node_or_null("Sapo") if e.has_node("Sapo") else e.get_node("Escorpion"))
		e.queue_free()
		await _pasar(5)
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


func _adentro() -> bool:
	var p := arana.global_position
	return p.y > -0.05 and Terrario.INTERIOR.grow(0.05).has_point(Vector3(p.x, 1.0, p.z))


## El sapo cae una y otra vez en un lugar al azar, con la araña debajo o encima.
func _caidas(e: Node3D) -> void:
	var sapo: Sapo = e.get_node("Sapo")
	var modos := ["parada", "salta", "cae", "enganchada", "encima"]
	var malas := {}
	for i in CAIDAS:
		var modo: String = modos[i % modos.size()]
		for n in e.get_children():
			if n is OndaRedonda:
				n.queue_free()
		var a := Vector3(azar.randf_range(-32, 32), 0, azar.randf_range(-17, 12))
		sapo.global_position = Vector3(a.x + (20.0 if a.x < 0.0 else -20.0), 0, a.z)
		sapo.rotation.y = atan2(a.x - sapo.global_position.x, 0)
		arana.colocar(Vector3(0, 0, 25))
		await _pasar(2)
		sapo.atacar("salto")
		sapo._meta = a
		sapo._t = Sapo.SALTO_AVISO
		sapo._despegar()
		await _pasar(roundi((Sapo.SALTO_VUELO - azar.randf_range(0.05, 0.4)) * 120.0))
		var lejos := azar.randf_range(0.0, 3.5 if modo == "encima" else 7.0)
		var alto := {"cae": azar.randf_range(1.0, 8.0), "encima": azar.randf_range(4.1, 10.0)}.get(modo, 0.0) as float
		arana.colocar(sapo._cae_en + Vector3.RIGHT.rotated(Vector3.UP, azar.randf() * TAU) * lejos + Vector3.UP * alto)
		arana.en_aire = alto > 0.0
		arana.direccion = Vector2.from_angle(azar.randf() * TAU) if i % 3 else Vector2.ZERO
		if modo == "salta":
			arana.salto.pedir()
		elif modo == "enganchada":
			arana.tirar_telarana(sapo._cae_en + Vector3(azar.randf_range(-4, 4), azar.randf_range(0, 7), azar.randf_range(-4, 4)))
		for k in 300:
			await physics_frame
			if not _adentro():
				malas[modo] = malas.get(modo, 0) + 1
				break
	arana.direccion = Vector2.ZERO
	_comprobar(malas.is_empty(), "%d veces que el sapo le cae encima, nunca queda abajo del piso ni afuera %s" % [CAIDAS, malas if malas else ""])


func _volver(jefe: Node3D) -> void:
	var zona := Terrario.INTERIOR
	var casos := {
		"hundida en el medio": Vector3(3, -1.8, 9),
		"hundida lejos": Vector3(-8, -30, 6),
		"hundida justo abajo del jefe": jefe.global_position + Vector3.DOWN * 2.0,
		"del otro lado del vidrio de la derecha": Vector3(zona.end.x + 3.0, 2, 0),
		"del otro lado del vidrio del fondo": Vector3(0, 6, zona.position.z - 2.0),
		"afuera y abajo, en una esquina": Vector3(zona.position.x - 5.0, -4, zona.end.z + 5.0),
	}
	for nombre: String in casos:
		arana.colocar(casos[nombre])
		await _pasar(150)
		var bien := _adentro() and not arana.en_aire
		var antes := arana.global_position
		var anduvo := 0.0
		for d: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:  # y no quedó encajada
			arana.direccion = d
			await _pasar(40)
			anduvo = maxf(anduvo, arana.global_position.distance_to(antes))
		arana.direccion = Vector2.ZERO
		_comprobar(bien and _adentro() and anduvo > 1.0, "%s: vuelve a %s y camina" % [nombre, antes.snapped(Vector3.ONE * 0.1)])
