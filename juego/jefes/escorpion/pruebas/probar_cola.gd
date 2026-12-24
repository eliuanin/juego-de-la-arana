extends SceneTree
## Comprueba la cola del escorpión: nunca toca la rama, no se la puede atravesar y recibe los cortes.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_cola.gd

const HUECO := 0.2

var fallas := 0
var escena: Node3D
var arana: Arana
var esc: CharacterBody3D
var bajo_rama := 0.0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


## Lo más alto de la cola ahora, con su grosor, o de las colas látigo.
func _alto() -> float:
	var alto := 0.0
	for i in esc.modelo.COLA.size():
		if esc.fase >= 3 and i >= 3:  # se le cortó desde cola4
			break
		var t: Transform3D = esc.modelo.lugar_cola(i)
		var m: Vector2 = esc.modelo.medida_cola(i)
		alto = maxf(alto, t.origin.y + absf(t.basis.y.y) * m.y / 2.0 + m.x)
	if esc.colas:
		for l in esc.colas.latigos:
			for p: Vector3 in l.puntos:
				alto = maxf(alto, p.y)
	return alto


func _probar() -> void:
	escena = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(escena)
	await process_frame
	escena.get_node("Salida").free()  # pisar el círculo de "Volver" cambiaría de terrario
	arana = escena.get_node("Arana")
	esc = escena.get_node("Escorpion")
	arana.controlada = false
	arana.vida.inmortal = true
	arana.trepa_caminando = false  # al trepar pasa de una superficie a otra de un paso
	esc.ataca = false
	esc.azar.seed = 7
	# lo más bajo que se ve del tronco, con las ramas quebradas que le cuelgan
	var tronco: MeshInstance3D = escena.get_node("Terrario/Modelo/Rama/Vista").find_children("*", "MeshInstance3D", true, false)[0]
	bajo_rama = (tronco.global_transform * tronco.get_aabb()).position.y

	# abajo de la rama: quieto y con cada ataque
	var alto := 0.0
	esc.objetivo = null
	esc.colocar(Vector3.ZERO)
	arana.colocar(Vector3(0, 0, 15))
	await _pasar(180)
	_ver("abajo de la rama no agacha la cola", esc.modelo.cola_baja == 0.0)
	for nombre: String in ["pinzazo", "aguijonazo", "tenaza", "coletazo"]:
		esc.colocar(Vector3.ZERO)
		esc.atacar(nombre)
		for i in 240:
			await _pasar(1)
			alto = maxf(alto, _alto())
	_ver("ningún ataque le lleva la cola hasta la rama", alto < bajo_rama - HUECO, "llega a %.1f, la rama empieza en %.1f" % [alto, bajo_rama])

	# caminando contra la cola, desde atrás y desde los costados
	esc.modelo.actualizar(0.0)
	for c: Array in [["de atrás", Vector3(0, 0, -11), Vector2(0, 1)], ["de un costado", Vector3(5.5, 0, -5), Vector2(-1, 0)], ["del otro", Vector3(-5.5, 0, -5), Vector2(1, 0)]]:
		esc.colocar(Vector3.ZERO)
		arana.colocar(c[1])
		await _pasar(120)
		arana.direccion = c[2]
		await _pasar(240)
		arana.direccion = Vector2.ZERO
		var p := arana.global_position
		var paso: bool = p.z > -3.0 if c[2].y > 0 else p.x * c[1].x < 0.0 and absf(p.z + 5.0) < 2.0
		_ver("no atraviesa la cola caminando %s" % c[0], not paso, p.snapped(Vector3.ONE * 0.1))

	# los cortes en la cola
	var tocadas := {}
	arana.katana.filo.impacto.connect(func(z: ZonaGolpeable, _g: Golpe) -> void: tocadas[String(z.name)] = true)
	var bien := 0
	var lugares := [[Vector3(0, 0, -7.5), 0.0]]
	for z: float in [-4.5, -5.2, -6.0]:
		for x: float in [2.0, 2.6, 3.2]:
			lugares.append([Vector3(x, 0, z), -PI / 2.0])
			lugares.append([Vector3(-x, 0, z), PI / 2.0])
	for lugar: Array in lugares:
		esc.vida.actual = esc.vida.maxima
		esc.colocar(Vector3.ZERO)
		arana.colocar(lugar[0])
		arana.rotation.y = lugar[1]
		await _pasar(30)
		var antes: float = esc.vida.actual
		arana.katana.atacar()
		await _pasar(100)
		bien += int(esc.vida.actual < antes)
	_ver("los cortes a la cola le bajan vida", bien == lugares.size() and tocadas.keys().any(func(n: String) -> bool: return "cola" in n), "%d de %d, %s" % [bien, lugares.size(), tocadas.keys()])

	# peleando en las tres fases: la cola no llega a la rama y nadie sale empujado del terrario
	esc.objetivo = arana
	esc.ataca = true
	for fase: int in [1, 2, 3]:
		if fase == 2:
			esc._fase_dos()
		elif fase == 3:
			esc._fase_tres()
		alto = 0.0
		var adentro := true
		var salto := 0.0
		var antes := arana.global_position
		for i in 120 * 35:
			if i % 120 == 0:
				var d := esc.global_position - arana.global_position
				arana.direccion = Vector2(d.x, d.z).normalized().rotated([0.0, 1.2, -1.2, PI][i / 120 % 4])
			esc.vida.actual = esc.vida.maxima
			await _pasar(1)
			alto = maxf(alto, _alto())
			adentro = adentro and Terrario.INTERIOR.grow(0.2).has_point(arana.global_position)
			var movio := arana.global_position - antes
			if not arana.agarrada:  # en las pinzas la lleva él; y para arriba no cuenta: cae sobre un saliente y se acomoda
				salto = maxf(salto, Vector2(movio.x, movio.z).length())
			antes = arana.global_position
		_ver("fase %d: peleando, la cola no llega a la rama" % fase, alto < bajo_rama - HUECO, "llega a %.1f" % alto)
		_ver("fase %d: la cola no la saca del terrario ni la hace saltar de golpe" % fase, adentro and salto < 0.3, "lo más que se movió en un paso: %.2f" % salto)

	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
