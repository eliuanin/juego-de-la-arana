extends SceneTree
## Filma el golpe fuerte contra cada jefe: por atrás, visto de costado, y después de frente con una telaraña y la cámara del juego.
## godot --path juego --fixed-fps 30 --write-movie SALIDA.avi --script res://pruebas/capturar_remate.gd -- escorpion|sapo|mantis

const LEJOS := {"escorpion": 5.0, "sapo": 9.0, "mantis": 4.0}
const ESPERA := {"escorpion": 10.0, "sapo": 12.0, "mantis": 9.0}

var arana: Arana
var jefe: Node3D
var cual := "escorpion"


func _initialize() -> void:
	_filmar()


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _romper() -> void:
	match cual:
		"sapo":
			jefe._perder_postura()
		"mantis":
			jefe._romper()
		"escorpion":
			jefe.estado = jefe.Estado.ATACANDO
			jefe.postura.gastada = jefe.vida.postura() - 1.0
			jefe.al_ser_desviado(Golpe.new(1.0, 1.0, arana))


func _filmar() -> void:
	for pide: String in OS.get_cmdline_user_args():
		cual = pide
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(e)
	arana = e.get_node("Arana")
	jefe = e.get_node(cual.capitalize())
	jefe.ataca = false
	arana.controlada = false
	RenderingServer.render_loop_enabled = false
	await _esperar(ESPERA[cual])
	arana.vida.inmortal = true
	var juego := root.get_camera_3d() as CamaraArana
	var cam := Camera3D.new()
	cam.fov = 45.0
	root.add_child(cam)
	for toma in 2:
		jefe.set("se_mueve", true)
		var lado: Vector3 = jefe.global_basis.z.rotated(Vector3.UP, 0.0 if toma else 2.3)
		arana.colocar(jefe.global_position + lado * (LEJOS[cual] + 6.0 * toma))
		arana.rotation.y = atan2(-lado.x, -lado.z)
		_romper()
		if toma == 0:
			var k := 1.7 if cual == "sapo" else 1.0
			cam.global_position = jefe.global_position + jefe.global_basis * Vector3(9.5, 5.0, 4.5) * k
			cam.look_at(jefe.global_position + Vector3.UP * (4.0 if cual == "sapo" else 1.6))
			cam.make_current()
		else:
			juego.fijar(jefe)
			juego.make_current()
			await _esperar(0.7)
			_romper()
		await _esperar(0.1)
		RenderingServer.render_loop_enabled = true
		await _esperar(0.2)
		arana.controlada = true  # así se ve la señal en el lomo
		await _esperar(0.5)
		arana.controlada = false
		if toma == 1:
			arana.tirar_telarana(jefe.lomo())
		arana.pedir_ataque()
		await _esperar(3.4)
		RenderingServer.render_loop_enabled = false
		await _esperar(2.0)
	quit()
