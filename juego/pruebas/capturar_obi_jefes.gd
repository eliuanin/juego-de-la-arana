extends SceneTree
## El obi envolviendo a cada jefe y reventando, para ver si le queda a medida.
## godot --path juego --resolution 800x500 --fixed-fps 60 --script res://pruebas/capturar_obi_jefes.gd -- CARPETA [escorpion|sapo|mantis|gekko|serpiente|muneco]

## Escena, enemigo, y desde dónde se lo mira.
const CUALES := {
	"escorpion": ["pelea_escorpion", "Escorpion", Vector3(11, 6, 5)], "sapo": ["pelea_sapo", "Sapo", Vector3(11, 7, 15)],
	"mantis": ["pelea_mantis", "Mantis", Vector3(3.5, 2.0, 5)], "gekko": ["pelea_gekko", "Gekko", Vector3(7, 5, 5)],
	"serpiente": ["pelea_serpiente", "Kiyohime", Vector3(15, 4, 14)], "muneco": ["casa", "Muneco", Vector3(3, 2, 5)],
}


func _initialize() -> void:
	_capturar()


func _capturar() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false  # necesita --fixed-fps; sacarlo si el juego pasa a usar partículas de GPU
	var cual: Array = CUALES[args[1]]
	var escena: Node3D = load("res://terrarios/%s.tscn" % cual[0]).instantiate()
	root.add_child(escena)
	await process_frame
	var arana: Arana = escena.get_node("Arana")
	arana.controlada = false
	arana.vida.inmortal = true
	var jefe: Node3D = escena.get_node(cual[1])
	jefe.set("ataca", false)
	jefe.set("se_mueve", false)
	for i in 60:
		await process_frame
	for c: CanvasLayer in escena.find_children("*", "CanvasLayer", true, false):
		c.hide()
	arana.colocar(jefe.global_position + jefe.global_basis.z * 12.0)
	var zona: ZonaGolpeable
	for z: Node in get_nodes_in_group("objetivos"):
		if z is ZonaGolpeable and z.vida == jefe.vida and not zona:
			zona = z
	var g := Golpe.new(10.0, 1.0, arana)
	g.marca = true
	g.cierra = true
	g.punto = zona.global_position + cual[2].normalized() * 1.0
	MarcasObi.pegar(arana, zona, g)
	var m: MarcasObi = get_nodes_in_group("marcas_obi")[0]
	var camara := Camera3D.new()
	camara.fov = 50
	root.add_child(camara)
	var medio := m._envuelve.medio()
	camara.look_at_from_position(medio + jefe.global_basis * (cual[2] as Vector3), medio)
	camara.make_current()
	for i in 12:
		RenderingServer.render_loop_enabled = true
		for k in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(args[0].path_join("obi_%s_%02d.jpg" % [args[1], i]), 0.9)
		RenderingServer.render_loop_enabled = false
		for k in 3:
			await process_frame
	quit()
