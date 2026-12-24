extends SceneTree
## Las cargas se tienen que notar desde la cámara del juego, y los cortes tienen que entrar donde se ve la cola.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_carga.gd

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")
## Más arriba que esto, peleando cerca, la punta queda afuera de la pantalla.
const ALTO_VISIBLE := 6.5
## Cuánto se tiene que apartar el arma de donde la lleva en guardia.
const SE_NOTA := 2.0

var fallos := 0
var esc: CharacterBody3D


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, que: String) -> void:
	print(("  bien: " if bien else "  FALLO: ") + que)
	fallos += int(not bien)


func _punta(hueso: String) -> Vector3:
	var sk: Skeleton3D = esc.modelo.esqueleto
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(hueso)) * Vector3(0, 1.2, 0)


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await process_frame
	esc = e.get_node("Escorpion")
	var arana: Arana = e.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	esc.ataca = false
	var zona: Node3D = esc.modelo.zonas.filter(func(z: Node) -> bool: return z.name == "zona_aguijon")[0]
	for c: Array in [["aguijonazo", "aguijon"], ["coletazo", "aguijon"], ["pinzazo", "pinza_R"], ["tenaza", "pinza_L"]]:
		esc.colocar(Vector3.ZERO, PI if c[0] == "coletazo" else 0.0)
		arana.colocar(Vector3(0, 0, 6.5))
		for i in 60: await physics_frame
		var guardia: Vector3 = esc.global_transform.affine_inverse() * _punta(c[1])
		var a: Dictionary = Ataques.LISTA[c[0]]
		var lejos := 0.0
		var alto := 0.0
		var separada := 0.0
		esc.atacar(c[0])
		while esc.ataque == c[0]:
			await physics_frame
			var punta := _punta(c[1])
			if esc.cuadro > a.fija * 0.6 and esc.cuadro < a.fija:  # ya en la pose de carga
				lejos = maxf(lejos, (esc.global_transform.affine_inverse() * punta).distance_to(guardia))
				alto = maxf(alto, punta.y)
			if c[1] == "aguijon":
				var t: Transform3D = zona.get_parent().global_transform
				separada = maxf(separada, (t * Vector3(0, 1.2, 0)).distance_to(punta))
		_comprobar(lejos > SE_NOTA, "%s: al cargar, el arma se aparta %.1f de la guardia" % [c[0], lejos])
		if c[1] == "aguijon":
			_comprobar(alto < ALTO_VISIBLE, "%s: el aguijón carga a la vista, a %.1f de alto" % [c[0], alto])
			_comprobar(separada < 0.6, "%s: lo que recibe cortes sigue a la cola (%.2f)" % [c[0], separada])
	print("RESULTADO: " + ("todo bien" if fallos == 0 else "%d fallos" % fallos))
	quit(fallos)
