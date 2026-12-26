extends SceneTree
## El golpe fuerte: a un jefe que perdió la postura, atacando cerca, la araña le salta al lomo y le clava la katana.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_remate.gd

const DISTANCIA := {"escorpion": 5.0, "sapo": 9.0, "mantis": 4.0}
const DESVIOS := {"escorpion": 4, "sapo": 6, "mantis": 3}

var fallas := 0
var arana: Arana
var jefe: Node3D
var cual := ""


func _initialize() -> void:
	_probar()


func _ver(texto: String, bien: bool, valor: Variant = "") -> void:
	print(("bien: " if bien else "FALLA: ") + texto + ("" if bien else " (dio %s)" % [valor]))
	fallas += int(not bien)


func _esperar(s: float) -> void:
	for i in roundi(s * 120):
		await physics_frame


## Le saca la postura como la pierde peleando, sin pasar por los desvíos.
func _romper() -> void:
	match cual:
		"sapo":
			jefe._perder_postura()
		"mantis":
			jefe._romper()
		"escorpion":
			jefe.estado = jefe.Estado.ATACANDO
			jefe.postura.gastada = jefe.vida.postura() - 1.0
			jefe.al_ser_desviado(Golpe.new(1.0, 1.0, arana))


## "giro": en grados desde el frente del jefe; 180 es atrás.
func _acomodar(lejos: float, giro := 180.0) -> void:
	var lado := jefe.global_basis.z.rotated(Vector3.UP, deg_to_rad(giro))
	arana.colocar(jefe.global_position + lado * lejos)
	arana.rotation.y = atan2(-lado.x, -lado.z)


func _en_guardia() -> bool:
	return arana.global_basis.y.y > 0.99 and arana.aturdida() == false


## De frente y desde lejos, con una telaraña al jefe. "antes": ataca apenas la tira; si no, al caer.
func _por_tela(antes: bool) -> Dictionary:
	_acomodar(DISTANCIA[cual] + 6.0, 0.0)
	await _esperar(0.3)
	var tenia: float = jefe.vida.actual
	arana.tirar_telarana(jefe.lomo())
	if antes:
		arana.pedir_ataque()
	var salio := false
	for i in 120 * 6:
		await physics_frame
		if not salio and not antes and arana.remate.a_tiro():
			arana.pedir_ataque()
		salio = salio or arana.remate.activo()
		if salio and not arana.remate.activo():
			break
	return {"salio": salio, "saco": tenia - jefe.vida.actual}


## Aprieta y espera a que termine. Devuelve cuánto le sacó y si alguna vez le pegaron a ella.
func _rematar() -> Dictionary:
	var antes: float = jefe.vida.actual
	var clavadas := [0]
	var cuenta := func(_j: Node3D) -> void: clavadas[0] += 1
	arana.remate.clavada.connect(cuenta)
	arana.pedir_ataque()
	var salio := arana.remate.activo()
	var arriba := 0.0
	for i in 120 * 4:
		await physics_frame
		if arana.remate.activo():
			arriba = maxf(arriba, arana.global_position.y - jefe.global_position.y)
		elif not arana.en_aire:
			break
	arana.remate.clavada.disconnect(cuenta)
	return {"salio": salio, "saco": antes - jefe.vida.actual, "clavadas": clavadas[0], "arriba": arriba}


func _probar_jefe() -> void:
	print("-- ", cual)
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(e)
	arana = e.get_node("Arana")
	arana.controlada = false
	jefe = e.get_node(cual.capitalize())
	jefe.ataca = false
	await _esperar(9.0)
	var lejos: float = DISTANCIA[cual]
	_ver("aguanta %d desvíos" % DESVIOS[cual], jefe.vida.postura() == DESVIOS[cual], jefe.vida.postura())
	_acomodar(lejos)
	_ver("con la postura entera no hay remate", not arana.remate.probar())
	_romper()
	await _esperar(0.3)
	_acomodar(lejos + 12.0)
	_ver("de lejos tampoco", not arana.remate.probar())
	for giro: float in [0.0, 45.0, -45.0]:
		_acomodar(lejos, giro)
		_ver("de frente, a %d grados, no sale" % giro, not arana.remate.probar() and not arana.remate.activo())
	for giro: float in [75.0, -90.0, 130.0]:
		_acomodar(lejos, giro)
		_ver("a %d grados está a tiro" % giro, arana.remate.a_tiro() == jefe)
	_acomodar(lejos)
	var r := await _rematar()
	var toca: float = jefe.vida.maxima * RemateArana.PARTE
	_ver("sale apretando atacar", r.salio)
	_ver("clava una vez y saca %d" % toca, r.clavadas == 1 and absf(r.saco - toca) < 0.5, r)
	_ver("se le sube al lomo", r.arriba > 1.0, r.arriba)
	_ver("baja al piso, entera y suelta", not arana.en_aire and not arana.agarrada and arana.vida.actual == arana.vida.maxima, [arana.en_aire, arana.agarrada, arana.vida.actual])
	_ver("cae derecha y lista para pelear", _en_guardia(), [arana.global_basis.y, arana.aturdida()])
	var d := arana.global_position - jefe.global_position
	_ver("no queda metida en el jefe", Vector2(d.x, d.z).length() > 2.0, d)
	_ver("no se repite en el mismo descuido", not arana.remate.probar())
	await _esperar(1.5)
	_ver("el jefe se repone", not jefe.se_remata() and jefe.modelo.is_inside_tree())
	for antes: bool in [true, false]:
		await _esperar(3.0)
		_romper()
		await _esperar(0.2)
		r = await _por_tela(antes)
		_ver("de frente con telaraña sale" + (", pedido en el viaje" if antes else ", pedido al llegar"), r.salio and absf(r.saco - toca) < 0.5, r)
	await _esperar(3.0)
	_romper()
	await _esperar(0.3)
	_acomodar(lejos)
	jefe.vida.actual = 5.0
	r = await _rematar()
	_ver("nunca mata: lo deja con 1", r.clavadas == 1 and jefe.vida.actual == 1.0, [r, jefe.vida.actual])
	e.free()
	await process_frame


func _probar() -> void:
	var pide := OS.get_cmdline_user_args()
	for c: String in DISTANCIA:
		if pide.is_empty() or c in pide:
			cual = c
			await _probar_jefe()
	print("TODO BIEN" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
