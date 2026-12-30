extends PuertaPared
## El portón que Yamori trancó por dentro: se cae la tranca, y las dos hojas se abren para afuera. Amanece.
## "HojaI", "HojaD" y "Tranca" salen de puesto.py; cada hoja tiene el origen en sus bisagras.

const CAE := 0.45
const TARDA := 1.5
const ABRE := 86.0


func _cerrar() -> void:
	super()
	for parte: Node3D in [$HojaI, $HojaD, $Tranca]:
		parte.show()


func _mover() -> void:
	var tranca := $Tranca as Node3D
	var t := tranca.create_tween()
	t.tween_property(tranca, "position:z", 0.75, 0.16)
	t.tween_property(tranca, "position:y", 0.62, CAE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(tranca, "rotation:z", 0.07, CAE)
	t.tween_callback(_golpe)
	t.tween_property(tranca, "rotation:z", 0.0, 0.18)
	t.tween_property(tranca, "position:x", -11.2, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)  # rueda y deja el paso
	t.parallel().tween_property(tranca, "position:z", 1.5, 0.9)
	t.parallel().tween_property(tranca, "rotation:y", 0.16, 0.9)
	for lado: float in [-1.0, 1.0]:
		var hoja := ($HojaI if lado < 0.0 else $HojaD) as Node3D
		var va := hoja.create_tween()
		va.tween_interval(0.16 + CAE + 0.1)
		va.tween_property(hoja, "rotation:y", deg_to_rad(-lado * ABRE), TARDA).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	create_tween().tween_callback(Sonidos.tocar.bind(self, "madera_cruje", 15.0, 0.7)).set_delay(0.16 + CAE + 0.2)


func _golpe() -> void:
	Sonidos.tocar(self, "golpe_paja", 2.0, 0.7)
	polvo(self, Vector3(0, 0.3, 0.8), Vector3(6.5, 0.1, 0.3), Color("8a7a70"), 36, 2.6)
