extends SceneTree
## Los combos del muñeco: cada cuánto salen, cuántos golpes traen y que se puedan desviar todos.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_combo_muneco.gd

const R := Golpe.Resultado

var arana: Arana
var muneco: Muneco
var fallas := 0
var golpes: Array[Golpe.Resultado] = []
var momentos: Array[float] = []
var reloj := 0.0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _paso() -> void:
	await physics_frame
	reloj += 1.0 / 120


func _anotar(g: Golpe) -> void:
	golpes.append(g.resultado)
	momentos.append(reloj)


func _ubicar() -> void:
	arana.colocar(muneco.global_position + Vector3(2.4, 0, 0))
	arana.rotation.y = -PI / 2


## Deja a la araña al lado y le hace dar un combo de tantos golpes. Con "desvia", aprieta en cada destello.
## Con "se_va", se aleja después del primero.
func _combo(cuantos: int, desvia: bool, se_va := false) -> void:
	var palo := muneco.palo
	palo.activo = false
	for i in 300:
		await _paso()
	_ubicar()
	for i in 90:
		await _paso()
	golpes.clear()
	momentos.clear()
	palo.activo = true
	while palo.parte != PaloMuneco.Parte.AVISO:
		await _paso()
	palo._quedan = cuantos
	var apretado := false
	while palo.parte != PaloMuneco.Parte.VUELTA:
		await _paso()
		if palo.parte == PaloMuneco.Parte.GIRO:
			if desvia and not apretado:
				arana.desvio.pedir()
			apretado = true
		else:
			apretado = false
			if se_va and golpes.size() == 1:
				arana.colocar(muneco.global_position + Vector3(8, 0, 0))
	palo.activo = false


func _probar() -> void:
	seed(5)
	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	await process_frame
	arana = casa.get_node("Arana")
	muneco = casa.get_node("Muneco")
	arana.controlada = false
	arana.vida.golpeada.connect(_anotar)
	arana.vida.desviado.connect(_anotar)

	# cada cuánto y de cuántos
	var tandas: Array[int] = []
	for i in 400:
		muneco.palo._elegir()
		tandas.append(muneco.palo._quedan)
	var combos := tandas.filter(func(n: int) -> bool: return n > 1)
	_comprobar(tandas.slice(0, 3) == [1, 1, 1] and tandas[3] > 1, "empieza con tres sueltos y después un combo")
	_comprobar(combos.min() == 2 and combos.max() == 4 and combos.has(3), "los combos son de 2, 3 y 4")
	var seguidos := false
	for i in tandas.size() - 1:
		seguidos = seguidos or (tandas[i] > 1 and tandas[i + 1] > 1)
	_comprobar(not seguidos, "nunca dos combos pegados (%d de %d tandas son combo)" % [combos.size(), tandas.size()])

	for n in [2, 3, 4]:
		await _combo(n, true)
		_comprobar(golpes.size() == n and golpes.all(func(r: int) -> bool: return r == R.DESVIADO), "combo de %d: se desvían todos (%s)" % [n, golpes.map(func(r: int) -> String: return R.keys()[r])])
		_comprobar(muneco.palo._despedida, "  y al final queda descubierto")
	await _combo(4, false)
	_comprobar(golpes.size() == 4 and golpes.all(func(r: int) -> bool: return r == R.RECIBIDO), "sin desviar entran los 4 (%d)" % golpes.size())
	var ritmo := []
	for i in range(1, momentos.size()):
		ritmo.append(snappedf(momentos[i] - momentos[i - 1], 0.01))
	_comprobar(ritmo.size() == 3 and ritmo.min() > DesvioArana.RESPIRO, "entre golpe y golpe: %s s" % [ritmo])
	await _combo(4, true, true)
	_comprobar(golpes.size() == 1, "si la araña se va, corta el combo")
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
