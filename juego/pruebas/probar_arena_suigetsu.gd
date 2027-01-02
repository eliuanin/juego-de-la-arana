extends SceneTree
## La pecera de Suigetsu: la araña cruza el agua caminando sin hundirse ni trabarse, trepa los vidrios y se cuelga de la tapa;
## el pez se hunde, da vueltas, salta por encima y sale sin atravesar los vidrios ni el fondo; y su reflejo va por la pared más cercana.
## godot --headless --path juego --fixed-fps 120 --script res://pruebas/probar_arena_suigetsu.gd

var fallas := 0
var escena: Variant
var arana: Arana
var arena: ArenaSuigetsu
var nado: NadoSuigetsu
var afuera := []


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _camina(hasta: Vector3) -> bool:
	for i in 2400:
		var falta := hasta - arana.position
		if Vector2(falta.x, falta.z).length() < 0.6:
			arana.direccion = Vector2.ZERO
			return true
		arana.direccion = Vector2(falta.x, falta.z).normalized()
		await physics_frame
	arana.direccion = Vector2.ZERO
	return false


func _engancha(a: Vector3) -> void:
	arana.colocar(Vector3(0, 0, 6))
	for i in 10:
		await physics_frame
	var boca := arana.global_transform * TelaranaArana.BOCA
	var r := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(boca, boca + (a - boca) * 1.2, TelaranaArana.AL_ESCENARIO))
	if not r:
		return
	arana._enganchar(r.position, r.normal, r.collider)
	for i in 400:
		await physics_frame
		if arana.pegada or not arana.en_aire:
			return


## Espera ese estado, y de paso mira que el pez no se salga.
func _hasta(estado: NadoSuigetsu.Estado, tope := 6.0) -> bool:
	for i in int(tope * 120.0):
		if nado.estado == estado:
			return true
		await physics_frame
		var p: Vector3 = nado.pez.position
		if not is_finite(p.x) or not arena.interior.grow(-3.0).has_point(Vector3(p.x, 10.0, p.z)) or p.y < -ArenaSuigetsu.HONDO + 1.0 or p.y > 8.0:
			afuera.append([NadoSuigetsu.Estado.keys()[nado.estado], p])
	return false


func _probar() -> void:
	escena = load("res://jefes/suigetsu/ver_suigetsu.tscn").instantiate()
	root.add_child(escena)
	for i in 10:
		await physics_frame
	escena.get_node("Salida").free()
	arana = escena.get_node("Arana")
	arana.controlada = false
	arana.corriendo = true
	arena = escena.get_node("Terrario")
	nado = escena.get_node("Nado")
	escena.set_physics_process(false)  # que no siga solo
	for cruce: Array in [[Vector3(-31, 0, 0), Vector3(31, 0, 0)], [Vector3(0, 0, 24), Vector3(0, 0, -24)], [Vector3(-30, 0, -23), Vector3(30, 0, 23)]]:
		arana.colocar(cruce[0])
		var llega := await _camina(cruce[1])
		_ver("camina por el agua hasta %s" % cruce[1], llega and absf(arana.position.y) < 0.05, arana.position)
	await _engancha(Vector3(2, 22, 2))
	_ver("se cuelga de la tapa", arana.pegada and arana.position.y > 18.0, arana.position)
	await _engancha(Vector3(-34, 12, 4))
	_ver("trepa el vidrio", arana.pegada and arana.position.x < -31.0, arana.position)
	arana.colocar(Vector3(6, 0, 4))

	var reflejo := arena.reflejo
	_ver("flotando en el medio no hay reflejo en los vidrios", reflejo.se_ve(0) + reflejo.se_ve(1) < 0.01)
	for vez in 2:  # primero Getsu, después Sui
		var quien := String(nado.pez.name)
		escena._seguir()
		_ver(quien + " se hunde", await _hasta(NadoSuigetsu.Estado.NADA))
		_ver(quien + ": el reflejo de abajo se rompe", not escena.abajo.visible)
		var visto := [0.0, 0.0]
		for i in 900:
			await physics_frame
			for eje in 2:
				visto[eje] = maxf(visto[eje], reflejo.se_ve(eje))
		_ver(quien + ": dando la vuelta se refleja en los dos lados", visto[0] > 0.7 and visto[1] > 0.7, visto)
		for salto in 2:
			escena._seguir()
			_ver(quien + " avisa y salta", await _hasta(NadoSuigetsu.Estado.SALTA))
			var cerca := INF
			var alto := -INF
			while nado.estado == NadoSuigetsu.Estado.SALTA:
				await physics_frame
				var p: Vector3 = nado._medio
				alto = maxf(alto, nado.pez.position.y)
				if p.y > 0.0:
					cerca = minf(cerca, Vector2(p.x - arana.position.x, p.z - arana.position.z).length())
			_ver(quien + " pasa por encima de la araña", cerca < 4.0 and alto > 4.0, [cerca, alto])
			for i in 240:
				await physics_frame
		escena._seguir()
		_ver(quien + " vuelve a flote", await _hasta(NadoSuigetsu.Estado.FLOTA) and nado.pez.position.length() < 0.1, nado.pez.position)
		for i in 120:
			await physics_frame
		_ver(quien + " mira de frente, con su reflejo abajo", nado.pez.basis.z.z > 0.98 and escena.abajo.visible, nado.pez.basis.z)
		if vez == 0:
			escena.cambiar()
			for i in 400:
				await physics_frame
			_ver("cambian de lado", nado.pez == escena.sui and arena.pez == escena.sui)
	_ver("nunca se sale de la pecera", afuera.is_empty(), afuera.slice(0, 3))
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
