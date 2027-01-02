extends SceneTree
## La pecera de Suigetsu: la araña va de plataforma en plataforma saltando, y si cae al agua vuelve a subir; trepa los vidrios
## y se cuelga de la tapa. El pez se hunde, da vueltas, salta por encima y sale sin atravesar las plataformas, los vidrios ni el
## fondo; y en los vidrios se ve al contrario, nunca a él.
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


## Corre hasta el borde y salta para ese lado. Devuelve si cayó en esa plataforma sin mojarse.
func _salta_a(cual: int) -> bool:
	var hasta: Vector2 = ArenaSuigetsu.PLATAFORMAS[cual].centro
	var desde := arena.plataforma(arana.position)
	for i in 900:
		await physics_frame
		if arana.agarrada:
			return false
		var falta := hasta - Vector2(arana.position.x, arana.position.z)
		if arena.plataforma(arana.position) == cual and falta.length() < 1.0 and not arana.en_aire:
			arana.direccion = Vector2.ZERO
			return true
		arana.direccion = falta.normalized()
		if not arana.en_aire and arena.plataforma(arana.position) == desde:
			var f: Dictionary = ArenaSuigetsu.PLATAFORMAS[desde]
			if ((Vector2(arana.position.x, arana.position.z) - f.centro + falta.normalized() * 0.5) / f.medio).length() > 1.0:
				arana.salto.pedir()
	return false


func _engancha(a: Vector3) -> void:
	arana.colocar(Vector3(0, 0.35, 6))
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
		# el medio del cuerpo no pasa por adentro de la hoja del medio, ni sale por donde hay una hoja
		var m: Vector3 = nado._medio
		if m.y < 1.0 and ((Vector2(m.x, m.z)) / ArenaSuigetsu.PLATAFORMAS[0].medio).length() < 1.15 or m.y > -4.0 and m.y < 4.0 and arena.plataforma(Vector3(m.x, 0.5, m.z)) >= 0:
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
	arana.colocar(Vector3(-9, 0.35, 0))
	_ver("camina por la hoja del medio", await _camina(Vector3(9, 0, 0)) and absf(arana.position.y - 0.35) < 0.1, arana.position)
	for lado in 4:
		arana.colocar(Vector3(0, 0.35, 0))
		var hojas := [await _salta_a(1 + lado), await _salta_a(5 + lado), await _salta_a(1 + lado), await _salta_a(0)]
		_ver("salta a las hojas del lado %d y vuelve" % lado, not false in hojas, [hojas, arana.position])
	for caida: Vector3 in [Vector3(0, 2, 15), Vector3(-22, 2, 1), Vector3(31, 2, -8), Vector3(8, 3, -24)]:
		arana.colocar(caida)
		arana.en_aire = true
		var mojada := false
		for i in 360:
			await physics_frame
			mojada = mojada or arana.agarrada
		_ver("cae al agua en %s y vuelve a subir" % caida, mojada and not arana.agarrada and not arana.en_aire and arena.plataforma(arana.position) >= 0, arana.position)
	arana.colocar(Vector3(0, 0.35, 6))
	await physics_frame
	_ver("la telaraña no se engancha en el agua", root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 3, 12), Vector3(0, -30, 40), TelaranaArana.A_TODO)).is_empty())
	await _engancha(Vector3(2, 22, 2))
	_ver("se cuelga de la tapa", arana.pegada and arana.position.y > 18.0, arana.position)
	await _engancha(Vector3(-34, 12, 4))
	_ver("trepa el vidrio", arana.pegada and arana.position.x < -31.0, arana.position)
	arana.colocar(Vector3(6, 0.35, 4))

	var reflejo := arena.reflejo
	_ver("flotando, el contrario está abajo del agua y no en los vidrios", reflejo.contrario == null and reflejo.se_ve(0) + reflejo.se_ve(1) < 0.01 and escena.abajo.visible)
	for vez in 2:  # primero Getsu, después Sui
		var quien := String(nado.pez.name)
		escena._seguir()
		_ver(quien + " se hunde", await _hasta(NadoSuigetsu.Estado.NADA))
		_ver(quien + ": en los vidrios está el contrario", reflejo.pez == nado.pez and reflejo.contrario == escena.abajo and escena.abajo != nado.pez)
		var capas := []
		for malla: GeometryInstance3D in escena.abajo.find_children("*", "GeometryInstance3D", true, false) + nado.pez.find_children("*", "GeometryInstance3D", true, false):
			capas.append(malla.layers == (ReflejoPecera.CAPA if escena.abajo.is_ancestor_of(malla) else 1))
		_ver(quien + ": al contrario lo ven solo los vidrios, y a él los vidrios no", not false in capas)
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
		_ver(quien + " vuelve a flote", await _hasta(NadoSuigetsu.Estado.FLOTA, 12.0) and nado.pez.position.distance_to(NadoSuigetsu.en_la_vuelta(NadoSuigetsu.FONDO)) < 0.1, nado.pez.position)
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
