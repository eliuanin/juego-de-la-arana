extends SceneTree
## Yamori: entra, da la vuelta, trepa, pasa por el techo y baja, siempre adentro y apoyado; el farol cuelga para abajo esté
## donde esté; se le puede pegar en cualquier superficie, si le siguen pegando se va o se cae, y cae al piso.
## godot --headless --path juego --fixed-fps 60 --script res://pruebas/probar_gekko.gd

var fallas := 0


func _initialize() -> void:
	Vida.variar = false  # se cuenta el daño exacto
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print(("bien   " if bien else "FALLA  ") + que + ("" if bien else "  " + str(dato)))
	fallas += int(not bien)


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_gekko.tscn").instantiate()
	root.add_child(e)
	await physics_frame
	var arana: Arana = e.get_node("Arana")
	var gekko: Gekko = e.get_node("Gekko")
	arana.controlada = false
	gekko.ataca = false
	gekko.azar.seed = 3
	var presento := [false]
	gekko.se_presento.connect(func() -> void: presento[0] = true)
	gekko.entrar(false)
	_ver("arranca en la pared", absf(gekko.global_basis.y.y) < 0.01)
	var vistas := {}
	var afuera := 0
	var torcido := 0
	var farol_arriba := 0
	var farol_afuera := 0
	var salto := 0.0
	var antes := gekko.global_position
	var zona := Terrario.INTERIOR.grow(0.05)
	for i in 60 * 60:
		await physics_frame
		vistas[[gekko.estado, gekko.cara]] = true
		afuera += int(not zona.has_point(gekko.global_position))
		torcido += int(gekko.estado != "salto" and gekko.global_basis.y.distance_to(gekko.cara) > 0.01)
		salto = maxf(salto, gekko.global_position.distance_to(antes))
		antes = gekko.global_position
		var f := gekko.modelo.farol
		farol_arriba += int(gekko.estado in ["techo", "pared"] and gekko._t > 0.8 and f.hacia().y > 0.0)
		farol_afuera += int(not zona.grow(0.4).has_point(f.fondo()))
	_ver("se presenta", presento[0])
	for par: Array in [["ronda", Vector3.UP], ["techo", Vector3.DOWN]]:
		_ver("pasa por %s" % par[0], vistas.has(par), vistas.keys())
	_ver("y por alguna pared", vistas.keys().any(func(k: Array) -> bool: return k[0] == "pared"))
	_ver("nunca se sale", afuera == 0, afuera)
	_ver("ni queda torcido", torcido == 0, torcido)
	_ver("ni pega saltos raros", salto < 1.2, salto)
	_ver("el farol cuelga para abajo aunque él esté trepado", farol_arriba < 90, farol_arriba)
	_ver("y no atraviesa las paredes", farol_afuera == 0, farol_afuera)
	for superficie: String in ["ronda", "techo"]:
		for i in 60 * 30:
			if gekko.estado == superficie and gekko._t > 0.3:
				break
			await physics_frame
		var antes_vida := gekko.vida.actual
		for i in (4 if superficie == "ronda" else 2):
			gekko.vida.recibir(Golpe.new(10.0, 1.0, arana))
			await physics_frame
		await physics_frame
		_ver("en %s se le puede pegar" % superficie, is_equal_approx(antes_vida - gekko.vida.actual, 40.0 if superficie == "ronda" else 20.0))
		_ver("y si le seguís pegando se va o se cae", gekko.estado in ["encoge", "tirado"], gekko.estado)
	for i in 60 * 30:
		if gekko.estado == "techo":
			break
		await physics_frame
	gekko.vida.recibir(Golpe.new(9999.0, 1.0, arana))
	for i in 90:
		await physics_frame
	_ver("si muere en el techo, cae al piso", gekko.global_position.y < 0.05 and gekko.global_basis.y.y > 0.95, gekko.global_transform)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
