extends SceneTree
## El escorpión ya no hace pausas: ni toma aire ni se alza a amenazar, tampoco después de cambiar de fase.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_aire.gd

const Ataques := preload("res://jefes/escorpion/ataques_escorpion.gd")

var arana: Arana
var esc: CharacterBody3D
var fallas := 0
var golpes := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, texto: String) -> void:
	print(("  bien: " if bien else "  FALLA: ") + texto)
	fallas += int(not bien)


func _pasar(pasos: int) -> void:
	for i in pasos:
		await physics_frame


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await _pasar(30)
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.trepa_caminando = false
	arana.vida.inmortal = true
	esc.azar.seed = 5
	esc._vio = true
	arana.vida.golpeada.connect(func(g: Golpe) -> void:
		golpes += 1
		if esc.estado == esc.Estado.AIRE: print("  dato: le pegó algo de %.0f de daño, de %s, a los %.2f s de descanso" % [g.dano, g.autor, Ataques.AIRE_DURA - esc._t_aire]))

	await _pelea_entera()
	print("OK" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))


## Una pelea larga: baja de fase a los 40 y a los 80 segundos, y se le pega seguido. Ya no para nunca:
## ni toma aire ni se alza a amenazar (DrSaper sacó esas pausas porque lo hacían muy fácil).
func _pelea_entera() -> void:
	esc.objetivo = arana
	esc.ataca = true
	var veces := 0
	var amenazas := 0
	var ataca_despues := 0.0
	for i in 120 * 120:
		if i == 120 * 40 or i == 120 * 80:
			var meta: float = esc.FASE2_DESDE if esc.fase == 1 else esc.FASE3_DESDE
			esc.vida.recibir(Golpe.new(esc.vida.actual - esc.vida.maxima * meta + 1.0, 1.0, arana))
			_comprobar(esc.fase == (2 if i == 120 * 40 else 3), "pasa a la fase %d" % esc.fase)
			var n := 0
			while esc.estado not in [esc.Estado.ATACANDO, esc.Estado.ESCUPIENDO, esc.Estado.LATIGANDO, esc.Estado.ENTERRANDO] and n < 120 * 8:
				await _pasar(1)
				n += 1
			ataca_despues = maxf(ataca_despues, n / 120.0)
		elif i % 60 == 0:  # tres segundos de cortes y tres sin tocarlo
			if (i / 360) % 2 == 0: esc.vida.recibir(Golpe.new(0.5, 1.0, arana))
		var estaba: bool = esc.estado == esc.Estado.AIRE
		var amenazaba: bool = esc.estado == esc.Estado.AMENAZANDO
		await _pasar(1)
		veces += int(esc.estado == esc.Estado.AIRE and not estaba)
		amenazas += int(esc.estado == esc.Estado.AMENAZANDO and not amenazaba)
	_comprobar(veces == 0, "en dos minutos de pelea no se queda quieto tomando aire (%d veces)" % veces)
	_comprobar(amenazas == 0, "ni se alza a amenazar (%d veces)" % amenazas)
	_comprobar(ataca_despues < 5.0, "después de cambiar de fase vuelve a atacar enseguida (%.1f s)" % ataca_despues)
