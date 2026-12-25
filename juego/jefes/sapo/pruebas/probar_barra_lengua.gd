extends SceneTree
## La barra de vida del sapo es su lengua: sale finita del tambor, se angosta en el cuello y termina en
## una punta redonda más ancha que el resto.
## godot --headless --path juego --fixed-fps 60 --script res://jefes/sapo/pruebas/probar_barra_lengua.gd

var _fallas := 0


func _initialize() -> void:
	_probar()


func _comprobar(bien: bool, que: String) -> void:
	print(("OK     " if bien else "FALLA  ") + que)
	if not bien:
		_fallas += 1


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_sapo.tscn").instantiate()
	root.add_child(e)
	for i in 10:
		await process_frame
	var barra: BarraJefe = e._barra
	_comprobar(barra.forma == BarraJefe.Forma.LENGUA, "la pelea del sapo usa la barra de lengua")
	var base := barra._borde(0.02)
	var cuerpo := barra._borde(0.6)
	var cuello := barra._borde(0.935)
	var punta := barra._borde(0.96)
	var fin := barra._borde(1.0)
	_comprobar(base.y < cuerpo.y, "sale más finita de la boca")
	_comprobar(cuello.y < punta.y and cuerpo.y < punta.y, "la punta es más ancha que el cuello y el cuerpo")
	_comprobar(absf(fin.y) < 0.5 and absf(fin.x) < 0.5, "la punta termina redonda")
	# baja la vida y se dibuja sin errores, también en la segunda fase
	e.jefe.vida.actual = e.jefe.vida.maxima * 0.4
	for i in 60:
		await process_frame
	_comprobar(is_equal_approx(barra.parte(), 0.4), "la barra sigue a la vida")
	e.free()
	print("OK" if _fallas == 0 else "FALLARON %d" % _fallas)
	quit(1 if _fallas else 0)
