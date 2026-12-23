extends SceneTree
## Mide de cerca, alrededor del escorpión: qué ataques le pegan a la araña y qué cortes le entran a él.
## "Pegada" = tocándolo con el choque del cuerpo. No comprueba nada: muestra una tabla.
## godot --headless --path juego --fixed-fps 120 --script res://jefes/escorpion/pruebas/medir_cerca.gd -- [ataques|cortes]

const ANGULOS := [0, 30, 60, 90, 120, 150, 180, -30, -60, -90, -120, -150]
const SEPARACION := [0.05, 0.5, 1.0, 1.6]

var arana: Arana
var esc: CharacterBody3D
var golpes := 0
var cortes := 0


func _initialize() -> void:
	_medir()


func _medir() -> void:
	var e: Node3D = load("res://terrarios/pelea_escorpion.tscn").instantiate()
	root.add_child(e)
	await process_frame
	arana = e.get_node("Arana")
	esc = e.get_node("Escorpion")
	arana.controlada = false
	arana.vida.inmortal = true
	esc.vida.inmortal = true
	esc.ataca = false
	arana.vida.golpeada.connect(func(_g: Golpe) -> void: golpes += 1)
	esc.vida.golpeada.connect(func(_g: Golpe) -> void: cortes += 1)
	var partes := OS.get_cmdline_user_args()
	if partes.is_empty() or "ataques" in partes: await _ataques()
	if partes.is_empty() or "cortes" in partes: await _cortes()
	quit()


## La distancia más chica a la que puede estar parada en ese ángulo, más una separación.
func _lugar(angulo: float, extra: float) -> Vector3:
	var d := Vector3(sin(deg_to_rad(angulo)), 0, cos(deg_to_rad(angulo)))
	var r := 1.5
	while r < 8.0:
		var p := d * r
		var libre := true
		for f: CollisionShape3D in [esc.get_node("ChoqueCuerpo"), esc.get_node("ChoquePinzas")]:
			var m: Vector3 = f.shape.size / 2.0
			var q := Vector2(p.x - clampf(p.x, -m.x, m.x), p.z - clampf(p.z, f.position.z - m.z, f.position.z + m.z))
			libre = libre and q.length() >= 1.5
		if libre: break
		r += 0.05
	return d * (r + extra)


func _preparar(angulo: float, extra: float) -> float:
	esc.objetivo = null
	esc.colocar(Vector3.ZERO, 0.0)
	esc.get_node("ChoquePinzas").disabled = false
	var p := _lugar(angulo, extra)
	arana.colocar(p)
	arana.rotation.y = atan2(-p.x, -p.z)
	for i in 100: await physics_frame
	golpes = 0
	cortes = 0
	return p.length()


func _ataques() -> void:
	for nombre: String in esc.Ataques.LISTA:
		print("== %s: G = pega, . = falla. Columnas: separación %s" % [nombre, SEPARACION])
		for a: int in ANGULOS:
			var linea := ""
			for extra: float in SEPARACION:
				var r := await _preparar(a, extra)
				esc.objetivo = arana
				esc.atacar(nombre)
				for i in 500:
					await physics_frame
					if esc.ataque == "": break
				linea += "  %s(%.1f)" % ["G" if golpes else ".", r]
			print("  %4d°%s" % [a, linea])


func _cortes() -> void:
	for n in 3:
		print("== corte %d: C = entra, . = falla" % (n + 1))
		for a: int in ANGULOS:
			var linea := ""
			for extra: float in SEPARACION:
				var r := await _preparar(a, extra)
				arana.katana._empezar(n)
				for i in 100: await physics_frame
				linea += "  %s(%.1f)" % ["C" if cortes else ".", r]
			print("  %4d°%s" % [a, linea])
