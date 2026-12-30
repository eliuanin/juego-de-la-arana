extends SceneTree
## La sala de los portales no tiene huecos, se trepa, y le entran más jefes; la estatua de un jefe vencido está rota,
## con los ojos apagados, y es sólida; la madriguera se aclara cuando tapa, se trepa por afuera sin trabarse ni atravesarla, y por la boca se entra caminando.
## godot --headless --path juego --script res://pruebas/probar_cueva.gd

var fallas := 0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


## Los ojos de la estatua brillan: su material no usa luz.
func _brilla(figura: Node3D) -> bool:
	for malla: MeshInstance3D in figura.find_children("*", "MeshInstance3D", true, false):
		for i in malla.mesh.get_surface_count():
			if malla.mesh.surface_get_material(i).resource_name == "ojos":
				var m := malla.get_surface_override_material(i) as StandardMaterial3D
				if m and m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
					return true
	return false


func _las_rotas() -> void:
	for vencido: bool in [false, true]:
		var sin_estatua := PortalJefe.new()
		sin_estatua.name = "SinEstatua"
		DirAccess.remove_absolute(Progreso.archivo)
		if vencido:
			Progreso.vencer("sapo")
			Progreso.vencer("gekko")
			Progreso.vencer("serpiente")
		var cueva: Node3D = load("res://terrarios/cueva.tscn").instantiate()
		cueva.get_node("Terrario/Portales").add_child(sin_estatua)
		root.add_child(cueva)
		var arana: Arana = cueva.get_node("Arana")
		arana.controlada = false
		for i in 5:
			await physics_frame
		for p: PortalJefe in cueva.get_node("Terrario/Portales").get_children():
			if not p.estatua:  # un jefe que todavía no la tiene: el portal anda igual
				_ver("%s: portal sin estatua" % p.name, p.figura != null and p.desafio.is_inside_tree())
				continue
			if p.jefe == "":  # un jefe que todavía no pelea: la estatua entera y sin victoria que guardar
				_ver("%s: entera, con los ojos prendidos, y su portal lleva a una escena" % p.name, ResourceLoader.exists(p.destino) and p.figura.scene_file_path == p.estatua.resource_path and _brilla(p.figura))
				continue
			var pelea: Node = load(p.destino).instantiate()
			_ver("%s: su jefe es el de su pelea y tiene estatua rota" % p.name, p.jefe == pelea.trofeo and p.rota != null, p.jefe)
			pelea.free()
			var toca := vencido and p.jefe in ["sapo", "gekko", "serpiente"]
			_ver("%s: %s" % [p.name, "rota y apagada" if toca else "entera y con los ojos prendidos"],
				p.figura.scene_file_path == (p.rota if toca else p.estatua).resource_path and _brilla(p.figura) != toca)
			if not toca:
				continue
			for lado: float in [-7.0, 7.0]:  # de los dos costados, donde están los pedazos caídos
				arana.soltarse()
				arana.colocar(p.figura.to_global(Vector3(lado, 0, 1.2)))
				for i in 20:
					await physics_frame
				var d := p.figura.global_position - arana.global_position
				arana.direccion = Vector2(d.x, d.z).normalized()
				var alto := 0.0
				for i in 300:
					await physics_frame
					alto = maxf(alto, arana.global_position.y)
				arana.direccion = Vector2.ZERO
				_ver("%s: la rota se trepa (%d)" % [p.name, lado], alto > 2.5, alto)
		cueva.free()
	DirAccess.remove_absolute(Progreso.archivo)


## El aura la tiene solo el jefe que toca, en orden; ganarle a uno de más adelante no la mueve, y al final no queda ninguna.
func _el_aura() -> void:
	for pasos: Array in [[[], "escorpion"], [["gekko"], "escorpion"], [["escorpion"], "sapo"], [["sapo"], "mantis"], [["mantis"], "serpiente"], [["serpiente"], "kuroyama"], [["kuroyama"], ""]]:
		for jefe: String in pasos[0]:
			Progreso.vencer(jefe)
		var cueva: Node3D = load("res://terrarios/cueva.tscn").instantiate()
		root.add_child(cueva)
		await process_frame
		var con := cueva.get_node("Terrario/Portales").get_children().filter(func(p: PortalJefe) -> bool: return p.aura != null).map(func(p: PortalJefe) -> String: return p.jefe)
		_ver("el aura es de %s" % (pasos[1] if pasos[1] else "nadie"), con == ([pasos[1]] if pasos[1] else []), con)
		cueva.free()
	DirAccess.remove_absolute(Progreso.archivo)
	Progreso.olvidar()


func _probar() -> void:
	DirAccess.remove_absolute(Progreso.archivo)
	Progreso.olvidar()
	await _el_aura()
	await _las_rotas()
	var cueva: Node3D = load("res://terrarios/cueva.tscn").instantiate()
	var portales := cueva.get_node("Terrario/Portales")
	var original := portales.get_child(0)
	while portales.get_child_count() < Cueva.ENTRAN:  # llena, como si ya estuvieran todos los jefes
		portales.add_child(original.duplicate())
	root.add_child(cueva)
	var arana: Arana = cueva.get_node("Arana")
	arana.controlada = false
	for i in 30:
		await physics_frame
	var menor := INF
	var lista := portales.get_children()
	for i in lista.size():
		for j in i:
			menor = minf(menor, lista[i].figura.global_position.distance_to(lista[j].figura.global_position))
	_ver("entran %d jefes sin que se toquen" % Cueva.ENTRAN, menor > 7.5, menor)
	var salida: Vector3 = cueva.get_node("Salida").position
	_ver("y la salida queda libre", lista.all(func(p: PortalJefe) -> bool: return p.global_position.distance_to(salida) > 5.0 and p.figura.global_position.distance_to(salida) > 5.5))
	cueva.get_node("Salida").free()  # si no, corriendo contra la pared se iría por ahí

	var bolas: Array[RigidBody3D] = []
	var azar := RandomNumberGenerator.new()
	azar.seed = 1
	for i in 120:
		var b := RigidBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = SphereShape3D.new()
		c.shape.radius = 0.3
		b.add_child(c)
		b.continuous_cd = true
		b.position = Vector3(azar.randf_range(1, 10), azar.randf_range(1, 9), 0).rotated(Vector3.UP, azar.randf() * TAU)
		b.linear_velocity = Vector3(azar.randf_range(-20, 20), azar.randf_range(-5, 15), azar.randf_range(-20, 20))
		cueva.add_child(b)
		bolas.append(b)
	for i in 400:
		await physics_frame
	var afuera := bolas.filter(func(b: RigidBody3D) -> bool: return Vector2(b.position.x, b.position.z).length() > Cueva.RADIO + 0.3 or b.position.y < 0.2 or b.position.y > 11.0)
	_ver("de la sala no se escapa nada", afuera.is_empty(), afuera.size())
	for b in bolas:
		b.queue_free()

	for giro: float in [3.0, 100.0, 200.0, 290.0]:  # corriendo contra la pared, en varios lados
		var hacia := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(giro))
		arana.colocar(hacia * 5.0)
		arana.corriendo = true
		arana.direccion = Vector2(hacia.x, hacia.z)
		for i in 300:
			await physics_frame
		var p := arana.global_position
		_ver("la araña no atraviesa la pared (%d°)" % giro, Vector2(p.x, p.z).length() < Cueva.RADIO and p.y > -0.2 and p.y < 11.0, p)
	arana.direccion = Vector2.ZERO
	cueva.free()

	var casa: Node3D = load("res://terrarios/casa.tscn").instantiate()
	root.add_child(casa)
	arana = casa.get_node("Arana")
	arana.controlada = false
	casa.get_node("CamaraArana").set_process(false)
	var cuevita: Madriguera = casa.get_node("Madriguera")
	var ojo: Camera3D = casa.get_node("CamaraArana")
	arana.colocar(cuevita.to_global(Vector3(0, 0, 9)))
	ojo.global_position = cuevita.to_global(Vector3(0, 5, 16))
	for i in 10:
		await process_frame
	_ver("la madriguera se ve entera si no tapa", not cuevita._pieza.escondida)
	ojo.global_position = cuevita.to_global(Vector3(0, 4, -5))
	for i in 10:
		await process_frame
	_ver("y se aclara si tapa a la araña", cuevita._pieza.escondida)
	cuevita.get_node("EntradaCueva").free()
	var se_borra := []
	for giro in range(0, 360, 30):
		var hacia := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(giro))
		var desde := cuevita.to_global(hacia * 7.5)
		arana.colocar(Vector3(clampf(desde.x, -24, 24), 0, clampf(desde.z, -15, 14.6)))
		arana.direccion = Vector2.ZERO
		for i in 20:
			await physics_frame
		var d := cuevita.global_position - arana.global_position
		arana.direccion = Vector2(d.x, d.z).normalized()
		var trepo := false
		var arriba := false
		var baja := 0.0  # trepada, cuánto vuelve para atrás: si se traba en una unión, sube y baja
		var metida := false
		var antes := 0.0
		for i in 240:
			await physics_frame
			var p := cuevita.to_local(arana.global_position)
			trepo = trepo or arana.pegada
			arriba = arriba or (not arana.en_aire and p.y > 4.5)
			if arana.pegada:
				ojo.global_position = arana.global_position + Vector3(-arana.direccion.x * 7.0, 3.0, -arana.direccion.y * 7.0)
				await process_frame
				await process_frame
				if cuevita._pieza.escondida and not giro in se_borra:
					se_borra.append(giro)
				baja = maxf(baja, antes - p.y)
			antes = p.y if arana.pegada else -INF
			if absf(p.x) < 4.0 and absf(p.z) < 2.4 and p.y < 4.4 and not (absf(p.x) < 2.4 and p.z > -2.4):
				metida = true
			if arriba:
				break
		if giro in [0, 30, 330]:
			_ver("de frente entra caminando (%d°)" % giro, not trepo and cuevita.to_local(arana.global_position).length() < 1.4, cuevita.to_local(arana.global_position))
		else:
			_ver("por afuera se trepa hasta arriba (%d°)" % giro, trepo and arriba and baja < 0.05 and not metida, [trepo, arriba, baja, metida])
	_ver("trepándola no se pone translúcida", se_borra.is_empty(), se_borra)
	print("LISTO" if fallas == 0 else "%d FALLAS" % fallas)
	quit(mini(fallas, 1))
