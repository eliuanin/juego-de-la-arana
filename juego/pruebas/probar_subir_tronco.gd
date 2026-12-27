extends SceneTree
## Subirse al tronco del terrario de Kiyohime desde el piso: por los dos costados y por la punta, caminando y corriendo.
## Trepa derecho, queda parada arriba, vuelve a bajar y nunca se mete abajo del piso ni se cruza de golpe.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_subir_tronco.gd

## Lo más que se corre de una vez: el pasito de la pared a pararse encima.
const PASITO := 3.4

var fallas := 0
var arana: Arana
var rama: Node3D


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


## Aprieta hacia ahí hasta quedar parada sobre el tronco. Devuelve si subió, y el salto más grande que pegó.
func _sube(d: Vector2, tope := 6.0) -> Array:
	var antes := arana.global_position
	var salto := 0.0
	arana.direccion = d
	for i in int(tope * 120):
		await physics_frame
		salto = maxf(salto, arana.global_position.distance_to(antes))
		antes = arana.global_position
		if not arana.en_aire and rama.to_local(antes).y > 0.7:
			break
	arana.direccion = Vector2.ZERO
	for i in 40:
		await physics_frame
	var l := rama.to_local(arana.global_position)
	return [not arana.en_aire and l.y > 0.7 and absf(l.z) < 1.8 and salto < PASITO, l, salto]


func _probar() -> void:
	var e: Node3D = load("res://terrarios/pelea_serpiente.tscn").instantiate()
	root.add_child(e)
	for i in 10:
		await physics_frame
	e.get_node("Salida").free()
	var jefa: Node3D = e.get_node("Kiyohime")
	jefa.process_mode = Node.PROCESS_MODE_DISABLED
	jefa.position.y = -60.0
	arana = e.get_node("Arana")
	arana.controlada = false
	rama = e.get_node("Terrario/Modelo/Rama")
	var costado := rama.global_basis.z.normalized()

	for corre: bool in [false, true]:
		arana.corriendo = corre
		for lado: int in [1, -1]:
			var mal := {}
			var veces := 0
			for x: float in [1.5, 3.0, 5.0, 7.0, 9.0, 10.5, 11.5, 12.5]:
				var n := costado * lado
				var p := rama.to_global(Vector3(x, 0, 0))
				var desde := Vector3(p.x, 0, p.z) + n * 4.2
				if not Terrario.INTERIOR.grow(-1.6).has_point(desde + Vector3.UP * 3):
					continue
				arana.colocar(desde)
				veces += 1
				var r := await _sube(-Vector2(n.x, n.z))
				if not r[0]:
					mal[x] = r
			_ver("sube %s por el costado %d" % ["corriendo" if corre else "caminando", lado], mal.is_empty() and veces >= 3, [veces, mal])
	arana.corriendo = false

	arana.colocar(Vector3(-40.2, 0, 18.5))
	var punta := await _sube(Vector2(0, -1))
	_ver("sube por la punta de abajo", punta[0], punta)

	# Colgada del costado: para abajo vuelve al piso; para los lados sigue pegada o queda parada. Nunca abajo del piso.
	var mal := {}
	for x: float in [4.0, 8.0, 11.0]:
		for giro: float in [PI, PI * 0.5, -PI * 0.5, PI * 0.75, -PI * 0.75]:
			var n := costado
			var p := rama.to_global(Vector3(x, 0, 0))
			arana.colocar(Vector3(p.x, 0, p.z) + n * 3.4)
			arana.direccion = -Vector2(n.x, n.z)
			for i in 240:
				await physics_frame
				if arana.pegada and arana.lugar_trepada().y > rama.to_global(Vector3(x, 0.2, 0)).y:
					break
			var pegada := arana.pegada
			arana.direccion = -Vector2(n.x, n.z).rotated(giro)
			var hondo := 0.0
			var salto := 0.0
			var antes := arana.global_position
			for i in 300:
				await physics_frame
				hondo = minf(hondo, arana.global_position.y)
				salto = maxf(salto, arana.global_position.distance_to(antes))
				antes = arana.global_position
				if not arana.en_aire:
					break
			arana.direccion = Vector2.ZERO
			var bien := not arana.en_aire or arana.pegada and absf(giro) < 2.0
			if not pegada or hondo < -0.05 or salto > PASITO or not bien:
				mal[[x, giro]] = [pegada, hondo, salto, arana.global_position]
	_ver("colgada del costado baja y se corre sin meterse abajo del piso", mal.is_empty(), mal)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
