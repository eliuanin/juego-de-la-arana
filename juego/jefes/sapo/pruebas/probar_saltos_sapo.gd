extends SceneTree
## Los saltos del sapo entre las cosas para trepar: en el aire no lo frena nada (pasa por los troncos colgados
## y las piedras sin caerse de golpe), pero siempre cae donde entra, no queda trabado y la onda sale igual.
## Y que la araña pueda usarlas: treparlas caminando y llegar con la telaraña.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/sapo/pruebas/probar_saltos_sapo.gd
## Con "-- planes", "-- saltos", "-- casos" o "-- trepar" corre solo esa parte.

const PENONES := ["PenonIzquierdo", "PiedraIzquierda", "PenonDerecho", "PiedraDerecha"]
const PUENTES := ["PuenteIzquierdo", "PuenteDerecho"]
const COLGANTES := ["ColganteFondo", "ColganteIzquierdo", "ColganteDerecho"]

var fallas := 0
var arana: Arana
var sapo: Sapo
var modelo: Node3D
var ondas := 0
var azar := RandomNumberGenerator.new()
var _cumbre := 0.0   # lo más alto que llegó en el último salto


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _esperar(segundos: float) -> void:
	for i in int(segundos * 120):
		await physics_frame


func _probar() -> void:
	azar.seed = 11
	var partes := OS.get_cmdline_user_args()
	for parte: String in ["planes", "saltos", "casos", "trepar"]:
		if partes.is_empty() or parte in partes:
			print("-- ", parte)
			var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
			root.add_child(e)
			await _esperar(0.3)
			arana = e.get_node("Arana")
			sapo = e.get_node("Sapo")
			modelo = e.get_node("Terrario/Modelo")
			arana.controlada = false
			arana.vida.inmortal = true
			sapo.ataca = false
			e.child_entered_tree.connect(func(n: Node) -> void: ondas += int(n is OndaRedonda))
			await call("_parte_" + parte)
			e.free()
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Si el cuerpo del sapo, tal como está ahora, se mete en algo para trepar.
func _metido() -> bool:
	for forma: CollisionShape3D in sapo.find_children("Choque*", "CollisionShape3D", false):
		if sapo._ocupado(forma.shape, forma.global_transform):
			return true
	return false


## Si ese lugar está más cerca que eso del centro de una piedra.
func _en_la_piedra(lugar: Vector3, cerca: float) -> bool:
	for nombre: String in PENONES:
		var p: Node3D = modelo.get_node(nombre)
		var d := lugar - p.global_position
		if Vector2(d.x, d.z).length() < cerca:
			return true
	return false


## Donde haya caído, puede girar entero sin tocar nada.
func _gira_libre() -> bool:
	var antes := sapo.rotation.y
	var libre := true
	for i in 24:
		sapo.rotation.y = TAU * i / 24.0
		libre = libre and not _metido()
	sapo.rotation.y = antes
	return libre


func _en_zona() -> bool:
	return Sapo.ZONA_SALTO.grow(0.01).has_point(Vector2(sapo.global_position.x, sapo.global_position.z)) and absf(sapo.global_position.y) < 0.001


## Miles de saltos encadenados, sin esperar a que pasen: cada uno sale de donde cayó el anterior.
func _parte_planes() -> void:
	var pasa := 0
	var malos := 0
	var largos := 0.0
	sapo.set_physics_process(false)
	for i in 700:
		var de := sapo.global_position
		var a := Vector3(azar.randf_range(-46, 46), 0, azar.randf_range(-30, 30))
		sapo.rotation.y = atan2(a.x - de.x, a.z - de.z)
		sapo._meta = a
		sapo._despegar()
		largos += sapo._cae_en.distance_to(de)
		var atraviesa := false  # antes, con algo en el camino se frenaba y caía ahí
		for k in range(1, 30):
			sapo.global_position = sapo._en_vuelo(sapo._dura * k / 30.0)
			atraviesa = atraviesa or _metido()
		pasa += int(atraviesa)
		# el arco entero, sin caerse antes: a mitad del salto está arriba de todo
		var bien := is_equal_approx(sapo._dura, Sapo.SALTO_VUELO) and absf(sapo._en_vuelo(Sapo.SALTO_VUELO / 2.0).y - Sapo.SALTO_ALTO) < 0.01
		sapo.global_position = sapo._en_vuelo(sapo._dura)
		sapo._volando = false
		bien = bien and not _metido() and _gira_libre() and _en_zona()
		if not bien:
			malos += 1
			print("  mal: de ", de, " a ", a, " cayó en ", sapo.global_position)
	_ver("700 saltos encadenados: vuela entero y cae donde entra", malos == 0, malos)
	_ver("  aunque haya algo en el camino", pasa > 10, "%d pasan por algo, %.1f de largo" % [pasa, largos / 700.0])


## Saltos de verdad, mirando cada cuadro.
func _parte_saltos() -> void:
	var metido := 0
	var trabado := 0
	ondas = 0
	for i in 40:
		arana.colocar(Vector3(azar.randf_range(-44, 44), 0, azar.randf_range(-28, 20)))
		sapo.atacar("salto")
		var cuadros := 0
		while sapo.ataque != "" and cuadros < 600:
			await physics_frame
			cuadros += 1
			metido += int(not sapo._volando and _metido())
		trabado += int(cuadros >= 600 or not _en_zona() or not _gira_libre())
	_ver("en 40 saltos nunca queda metido en nada en el piso", metido == 0, metido)
	_ver("  siempre termina en el piso y con lugar para girar", trabado == 0, trabado)
	_ver("  y cada uno larga su onda", ondas == 40, ondas)


func _salto(de: Vector3, a: Vector3) -> bool:
	for n in sapo.get_parent().get_children():  # la onda del salto anterior empujaría a la araña
		if n is OndaRedonda:
			n.queue_free()
	sapo.global_position = de
	sapo.rotation.y = atan2(a.x - de.x, a.z - de.z)
	await _esperar(0.1)  # recién ahí el choque del sapo está en su lugar y no empuja a la araña
	arana.colocar(a)
	await _esperar(0.2)
	sapo.atacar("salto")
	var metido := false
	_cumbre = 0.0
	while sapo.ataque != "":
		await physics_frame
		metido = metido or (not sapo._volando and _metido())
		_cumbre = maxf(_cumbre, sapo.global_position.y)
	return metido


func _parte_casos() -> void:
	var metido := await _salto(Vector3(-6, 0, -4), Vector3(-29, 0, -25))
	_ver("hacia el peñón no se frena: hace el arco entero y cae donde entra", not metido and _cumbre > Sapo.SALTO_ALTO - 0.1 and _gira_libre(), sapo.global_position)
	metido = await _salto(Vector3(3, 0, 0), Vector3(3, 0, -29))
	_ver("el tronco colgado no lo tira: llega hasta el fondo", not metido and _cumbre > Sapo.SALTO_ALTO - 0.1 and sapo.global_position.distance_to(Vector3(3, 0, Sapo.ZONA_SALTO.position.y)) < 0.4, sapo.global_position)
	_ver("  la sombra marcaba ese lugar", Vector2(sapo._sombra.global_position.x - sapo.global_position.x, sapo._sombra.global_position.z - sapo.global_position.z).length() < 0.01)
	metido = await _salto(Vector3(-10, 0, 4), Vector3(8, 0, 2))
	_ver("sin nada en el medio llega como siempre", not metido and sapo.global_position.distance_to(Vector3(8, 0, 2)) < 0.4, sapo.global_position)
	# al pie de cada peñón: cae al lado y no deja a la araña metida en la piedra
	for nombre: String in PENONES:
		var c: Vector3 = modelo.get_node(nombre).global_position
		for i in 4:
			var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + 0.4)
			if _en_la_piedra(c + d * 5.2, 4.8):  # ahí está la piedra de al lado
				continue
			metido = await _salto(Vector3(0, 0, 3), c + d * 5.2)
			await _esperar(1.0)
			_ver("araña al lado de %s" % nombre, not metido and not _en_la_piedra(arana.global_position, 2.6) and absf(arana.global_position.y) < 0.3, arana.global_position)


## Camina contra la pieza hasta quedar parada arriba.
func _parte_trepar() -> void:
	sapo.global_position = Vector3(0, 0, 0)
	for nombre: String in PENONES:
		var p: Node3D = modelo.get_node(nombre)
		var techo: float = (modelo.get_parent() as Arena).techo_de(p)
		var hacia := -p.global_position
		if nombre == "PenonDerecho":  # de los otros lados están el sapo, la piedra y el puente
			hacia = Vector3(-0.1, 0, -1)
		elif nombre == "PenonIzquierdo":
			hacia = Vector3(-0.2, 0, 1)
		hacia.y = 0.0
		hacia = hacia.normalized()
		arana.colocar(p.global_position + hacia * 6.5)
		await _esperar(0.5)
		arana.direccion = -Vector2(hacia.x, hacia.z)
		var trepo := false
		for i in 900:
			await physics_frame
			trepo = trepo or arana.pegada
			if trepo and not arana.pegada and not arana.en_aire:
				break
		arana.direccion = Vector2.ZERO
		await _esperar(0.5)
		_ver("trepa %s caminando" % nombre, trepo and absf(arana.global_position.y - techo) < 0.4, "%s, arriba %.1f" % [arana.global_position, techo])
	for nombre: String in COLGANTES + PUENTES:
		var p: Node3D = modelo.get_node(nombre)
		var desde := p.global_position + p.global_basis.x * 7.0
		desde.y = 0.0
		arana.colocar(desde)
		await _esperar(0.5)
		# al canto del tronco: se sube encima
		arana.tirar_telarana(p.to_global(Vector3(1.4, -0.12, 1.0)))
		await _esperar(2.0)
		_ver("con la telaraña se sube a %s" % nombre, not arana.en_aire and not arana.pegada and absf(arana.global_position.y - p.global_position.y) < 0.4, arana.global_position)
		# de abajo: queda colgada
		arana.colocar(desde - p.global_basis.x * 4.5)
		await _esperar(0.5)
		arana.tirar_telarana(p.to_global(Vector3(0, -1.2, 1.0)))
		await _esperar(2.0)
		_ver("  y de abajo queda colgada", arana.pegada, arana.global_position)
		arana.soltarse()
		await _esperar(1.5)
