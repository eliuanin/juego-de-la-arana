extends SceneTree
## La entrada del escorpión: sale de la cueva sin atacar ni recibir daño, no atraviesa el portal, corre a la
## araña si se le cruza, y al empezar de nuevo va la corta.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/probar_entrada.gd

const ESCENA := "res://terrarios/pelea_escorpion.tscn"
const POR_SEGUNDO := 120.0  # pasos de física

var fallas := 0
var arana: Arana
var esc: CharacterBody3D


func _initialize() -> void:
	BajadaArana.apagada = true  # la prueba arranca con el jefe
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if bien else "FALLA", que, dato])
	fallas += int(not bien)


func _abrir() -> void:
	change_scene_to_file(ESCENA)
	await scene_changed
	await _tomar()


func _tomar() -> void:
	await physics_frame
	await physics_frame
	arana = current_scene.get_node("Arana")
	esc = current_scene.get_node("Escorpion")


## Deja pasar la entrada entera. Devuelve cuánto tardó hasta que se le puede pegar, o -1.
func _ver_entrada(cada_paso := Callable()) -> float:
	for i in int(20.0 * POR_SEGUNDO):
		if not esc._presentandose:
			return i / POR_SEGUNDO
		if cada_paso.is_valid():
			cada_paso.call()
		await physics_frame
	return -1.0


## Si algún tramo de la cola está metido en un choque del portal.
func _toca_portal() -> bool:
	var sk: Skeleton3D = esc.modelo.esqueleto
	var espacio := esc.get_world_3d().direct_space_state
	for h: String in esc.modelo.COLA:
		var t := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(h))
		for parte: float in [0.0, 0.5, 1.0]:
			var q := PhysicsShapeQueryParameters3D.new()
			var bola := SphereShape3D.new()
			bola.radius = 0.25 if h == "aguijon" and parte == 1.0 else 0.55  # lo gruesa que se ve
			q.shape = bola
			q.transform.origin = t * Vector3(0, parte, 0)
			q.collision_mask = 1
			for r in espacio.intersect_shape(q):
				if "Portal" in str(r.collider.get_path()):
					return true
	return false


func _probar() -> void:
	await physics_frame
	await _abrir()
	_ver("la araña arranca mirando a la cueva", arana.global_basis.z.z < -0.9 and absf(arana.global_position.x) < 1.0, arana.global_position)
	_ver("el escorpión arranca adentro", esc.estado == esc.Estado.ENTRANDO and esc.global_position.z < -20.0, esc.global_position)
	_ver("sin barra todavía", current_scene._barra.modulate.a == 0.0)
	var inicio := arana.global_position
	arana.controlada = false
	arana.direccion = Vector2(1, 0)
	var vistos := {"ataco": 0, "portal": 0, "ultimo": esc.global_position.z, "atras": 0, "salto": 0.0}
	esc.ataco.connect(func(_n: String) -> void: vistos.ataco += 1)
	var dura := await _ver_entrada(func() -> void:
		vistos.portal += int(_toca_portal())
		vistos.salto = maxf(vistos.salto, absf(esc.global_position.z - vistos.ultimo))
		vistos.ultimo = esc.global_position.z
		esc.vida.recibir(Golpe.new(5.0, 1.0, arana)))
	arana.direccion = Vector2.ZERO
	_ver("tarda entre 6 y 10 segundos", dura > 6.0 and dura < 10.0, dura)
	_ver("la araña se pudo mover", arana.global_position.distance_to(inicio) > 4.0, arana.global_position)
	_ver("no atacó", vistos.ataco == 0 and arana.vida.actual == arana.vida.maxima)
	_ver("los cortes le rebotaron", esc.vida.actual == esc.vida.maxima, esc.vida.actual)
	_ver("la cola no atraviesa el portal", vistos.portal == 0, vistos.portal)
	_ver("camina sin saltos", vistos.salto < 0.3, vistos.salto)
	_ver("quedó afuera, delante del portal", esc.global_position.z > -5.5, esc.global_position)
	_ver("con la cola levantada", esc.modelo.cola_tendida == 0.0)
	_ver("se ve entero", _materiales_enteros())
	_ver("derecho y apoyado", _derecho())
	_ver("con su barra", current_scene._barra.modulate.a == 1.0)
	esc.vida.recibir(Golpe.new(5.0, 1.0, arana))
	_ver("ahora sí se le puede pegar", esc.vida.actual < esc.vida.maxima)
	arana.colocar(Vector3(0, 0, 6))
	for i in int(6.0 * POR_SEGUNDO):
		await physics_frame
	_ver("y pelea", vistos.ataco > 0, vistos.ataco)
	_ver("los haces de luz volvieron", current_scene.get_node("Terrario/Luces/HazLampara").material_override == null)

	# se le para en la boca de la cueva, y después en el medio del camino
	for lugar: Vector3 in [Vector3(0, 0, -15.5), Vector3(-1.5, 0, -6)]:
		await _abrir()
		arana.controlada = false
		arana.colocar(lugar)
		dura = await _ver_entrada()
		_ver("si se le cruza en %s, sale igual" % lugar, dura > 0.0 and esc.global_position.z > -5.5, dura)
		_ver("la corre sin lastimarla", arana.global_position.distance_to(lugar) > 2.0 and arana.vida.actual == arana.vida.maxima, arana.global_position)
		_ver("y no quedan encimados", not esc._estorba(esc.global_position, esc.rotation.y, 2))

	# empezar de nuevo
	current_scene.al_reiniciar()
	reload_current_scene()
	await scene_changed
	await _tomar()
	dura = await _ver_entrada(func() -> void: vistos.portal += int(_toca_portal()))
	_ver("al empezar de nuevo es corta", dura > 0.5 and dura < 3.0, dura)
	_ver("tampoco toca el portal", vistos.portal == 0, vistos.portal)
	for i in int(1.5 * POR_SEGUNDO):
		vistos.portal += int(_toca_portal())
		await physics_frame
	_ver("ni al levantar la cola", vistos.portal == 0, vistos.portal)
	_ver("y se ve entero", _materiales_enteros())
	await _abrir()
	dura = await _ver_entrada()
	_ver("al volver a entrar es la larga", dura > 6.0, dura)

	# cortada por la mitad
	await _abrir()
	for i in 200:
		await physics_frame
	esc.colocar(Vector3(3, 0, 0))
	await physics_frame
	_ver("se puede cortar", esc.estado != esc.Estado.ENTRANDO and _materiales_enteros() and _derecho() and esc.modelo.cola_tendida == 0.0 and esc.modelo.sombrero_nodo.visible)
	await _abrir()
	esc.vida.recibir(Golpe.new(10000.0))
	await physics_frame
	_ver("y morirse adentro no rompe nada", esc.estado == esc.Estado.MUERTO and esc.global_position.z > -5.5)
	print("fallas: ", fallas)
	quit(int(fallas > 0))


## Salió del pozo del todo: ni hundido ni inclinado.
func _derecho() -> bool:
	return (esc.modelo.get_node("Malla") as Node3D).transform.is_equal_approx(Transform3D.IDENTITY)


func _materiales_enteros() -> bool:
	for m: MeshInstance3D in esc.modelo.find_children("*", "MeshInstance3D", true, false):
		var s := m.material_override as ShaderMaterial
		if s and s.shader in [EstiloComic.COMIC_CORTE, EstiloComic.TINTA_CORTE]:
			return false
	return true
