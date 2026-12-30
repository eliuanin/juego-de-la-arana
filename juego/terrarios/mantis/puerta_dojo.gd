extends PuertaPared
## La puerta de papel del dojo de la mantis: las dos hojas del medio se corren para los costados, por detrás de las otras.
## Las hojas las arma pared_bambu.gd, sueltas de la pared.

const TARDA := 1.1


func _mover() -> void:
	var pared := get_parent() as ParedBambu
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var hoja: Node3D = pared.hojas[i]
		var va := hoja.create_tween()
		va.tween_property(hoja, "position:z", -0.24, 0.12)
		va.tween_property(hoja, "position:x", hoja.position.x + lado * medio * 0.97, TARDA).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		va.tween_property(hoja, "position:x", hoja.position.x + lado * medio * 0.94, 0.12)  # rebota apenas contra el marco
	Sonidos.tocar(self, "madera_cruje", 12.0)
	create_tween().tween_callback(Sonidos.tocar.bind(self, "bambu", 8.0, 0.8)).set_delay(TARDA + 0.12)
