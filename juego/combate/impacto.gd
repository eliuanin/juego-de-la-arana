class_name Impacto
extends Node3D
## Lo que se ve y se oye cuando un golpe conecta: estallido de cómic, pausa corta, sacudón y sonido.
## Cada resultado tiene lo suyo: de lleno, frenado con la guardia o desviado.

static var _pausas := 0


static func mostrar(en: Node, golpe: Golpe) -> void:
	if golpe.resultado == Golpe.Resultado.IGNORADO:
		return
	var i := Impacto.new()
	en.add_child(i)
	i.global_position = golpe.punto
	var sacudon := 0.10 * golpe.fuerza
	match golpe.resultado:
		Golpe.Resultado.DESVIADO:
			i._estallar(golpe.suena_desviado, 1.0, 0.85, [Color("1b1218"), Color("ffe45c"), Color.WHITE], 0.24)
			i._chispas(26, Color("fff3b0"), 7.0)
			i._pausar(0.08)
			sacudon = 0.12
		Golpe.Resultado.GUARDIA:
			i._estallar("guardia", 1.0, 0.45, [Color("1b1218"), Color("8d8794"), Color("cfc9d2")])
			i._chispas(7, Color("b9b2bf"), 3.0)
			sacudon = 0.05
		_ when golpe.aprieta:  # el obi apretó: jade y cobre, con hilachas que saltan
			i._estallar(golpe.suena, 1.3, 3.0, [Color("0f5b56"), Color("f08a48"), Color("d8fff2")], 0.34)
			i._chispas(26, Color("1fb8a2"), 9.0, Vector3(0.10, 0.30, 0.02))
			i._chispas(16, Color("f08a48"), 7.0, Vector3(0.10, 0.22, 0.02))
			i._pausar(0.14)
			sacudon = 0.34
		_ when golpe.duro:  # la hoja pica: gris, con esquirlas que saltan, y casi sin pausa
			i._estallar(golpe.suena, 1.0, 1.7, [Color("1b1218"), Color("5b606c"), Color("d5dae0")], 0.24)
			i._chispas(16, Color("ffe45c"), 10.0, Vector3(0.05, 0.42, 0.05))
			i._chispas(22, Color("3a3d46"), 9.0, Vector3(0.22, 0.26, 0.20))
			i._pausar(0.03)
			sacudon = 0.16
		_ when golpe.debil:  # punto débil: destello grande y claro, con una lluvia de chispas
			i._estallar(golpe.suena, sqrt(golpe.fuerza), golpe.fuerza * 1.35, [Color("ff7a14"), Color("ffe94a"), Color.WHITE], 0.3)
			i._chispas(30, Color("fff27a"), 8.0)
			i._pausar(0.06 + 0.035 * golpe.fuerza)
		_:
			i._estallar(golpe.suena, sqrt(golpe.fuerza), golpe.fuerza, [Color("1b1218"), Color("f6b52e"), Color("fff7e0")])
			i._pausar(0.045 + 0.035 * golpe.fuerza)
	en.get_tree().call_group("camara_accion", "sacudir", sacudon)


## Esquivó un golpe rojo como había que hacerlo.
static func esquive(en: Node, punto: Vector3) -> void:
	var i := Impacto.new()
	en.add_child(i)
	i.global_position = punto
	i._estallar("cargada", 1.0, 1.9, [Color("1b1218"), Color("7fdcff"), Color.WHITE], 0.2)
	i._chispas(22, Color("bff0ff"), 7.0)
	i._pausar(0.09)
	en.get_tree().call_group("camara_accion", "sacudir", 0.12)


func _pausar(segundos: float) -> void:
	_pausas += 1
	Engine.time_scale = 0.05
	await get_tree().create_timer(segundos, true, false, true).timeout
	_pausas -= 1
	if _pausas <= 0:
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	if _pausas > 0 and is_queued_for_deletion() == false:
		_pausas = 0
		Engine.time_scale = 1.0


## "hueco" es qué tan hundidos quedan los valles de la estrella: menos = puntas más finas.
func _estallar(sonido: String, grave: float, tamano: float, colores: Array, hueco := 0.48) -> void:
	Sonidos.tocar(self, sonido, 2.0 * (grave - 1.0), clampf(1.0 / grave, 0.75, 1.2))
	var semilla := randi()
	var capas := [[1.0, colores[0], 0], [0.84, colores[1], 1], [0.5, colores[2], 2]]
	var estrella := Node3D.new()
	add_child(estrella)
	for c: Array in capas:
		var m := MeshInstance3D.new()
		m.mesh = _estrella(c[0] * 0.5 * tamano, semilla, hueco)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = c[1]
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.no_depth_test = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.render_priority = 10 + c[2]
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		estrella.add_child(m)
	estrella.scale = Vector3.ONE * 0.5
	var t := create_tween()
	t.set_ignore_time_scale(true)
	t.tween_property(estrella, "scale", Vector3.ONE * 1.15, 0.06).set_ease(Tween.EASE_OUT)
	t.tween_property(estrella, "scale", Vector3.ONE, 0.05)
	t.tween_property(estrella, "scale", Vector3.ONE * 0.01, 0.10).set_ease(Tween.EASE_IN)
	t.tween_callback(estrella.hide)
	t.tween_interval(0.6)
	t.tween_callback(queue_free)


func _chispas(cuantas: int, color: Color, rapidez: float, tamano := Vector3(0.022, 0.20, 0.022)) -> void:
	var p := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = tamano
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	m.material = mat
	p.mesh = m
	p.amount = cuantas
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.35
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = rapidez * 0.4
	p.initial_velocity_max = rapidez
	p.particle_flag_align_y = true
	p.gravity = Vector3(0, -12, 0)
	add_child(p)
	p.emitting = true


func _estrella(radio: float, semilla: int, hueco: float) -> ArrayMesh:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var puntas := 9
	var v := PackedVector3Array()
	var borde := PackedVector3Array()
	for i in puntas * 2:
		var r := radio * (azar.randf_range(0.8, 1.35) if i % 2 == 0 else hueco)
		var a := TAU * i / (puntas * 2)
		borde.append(Vector3(cos(a), sin(a), 0) * r)
	for i in borde.size():
		v.append_array([Vector3.ZERO, borde[(i + 1) % borde.size()], borde[i]])
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	return m
