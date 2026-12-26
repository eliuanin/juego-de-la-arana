extends SceneTree
## Filma cómo se le contesta a un golpe rojo de cada jefe, con el nombre escrito arriba.
## godot --path juego --fixed-fps 30 --write-movie SALIDA.avi --script res://pruebas/capturar_rojos.gd -- escorpion|sapo|mantis

const TITULOS := {"escorpion": "La tenaza: dash para adelante", "sapo": "El salto: dash para salir de la sombra", "mantis": "La tijera: saltarla"}
const ESPERA := {"escorpion": 10.0, "sapo": 12.0, "mantis": 9.0}

var arana: Arana
var jefe: Node3D
var cam := Camera3D.new()
var _mira := Vector3.ZERO


func _initialize() -> void:
	_filmar()


func _esperar(segundos: float) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		await physics_frame


func _physics_process(delta: float) -> bool:
	if cam.is_inside_tree():
		var k := 2.0 if jefe is Sapo else 1.0
		_mira = _mira.lerp((jefe.global_position + arana.global_position) / 2.0, 1.0 - exp(-4.0 * delta))
		cam.global_position = _mira + Vector3(9.5, 4.5, 2.0) * k
		cam.look_at(_mira + Vector3.UP * 1.4 * k)
		cam.make_current()
	return false


func _filmar() -> void:
	var cual := OS.get_cmdline_user_args()[0]
	var e: Node3D = load("res://terrarios/pelea_%s.tscn" % cual).instantiate()
	root.add_child(e)
	await physics_frame
	arana = e.get_node("Arana")
	arana.controlada = false
	jefe = e.get_node(cual.capitalize())
	jefe.ataca = false
	RenderingServer.render_loop_enabled = false  # dibuja solo los cuadros que guarda
	await _esperar(ESPERA[cual])
	arana.vida.inmortal = true
	var capa := CanvasLayer.new()
	var texto := Label.new()
	texto.text = TITULOS[cual]
	texto.position = Vector2(400, 56)
	texto.add_theme_font_size_override("font_size", 28)
	texto.add_theme_constant_override("outline_size", 10)
	texto.add_theme_color_override("font_outline_color", Color("1b1218"))
	capa.add_child(texto)
	root.add_child(capa)
	arana.colocar(jefe.global_position + jefe.global_basis.z * {"escorpion": 6.0, "sapo": 16.0, "mantis": 3.0}[cual])
	arana.rotation.y = jefe.rotation.y + PI
	_mira = (jefe.global_position + arana.global_position) / 2.0
	root.add_child(cam)
	await _esperar(0.3)
	RenderingServer.render_loop_enabled = true
	await _esperar(0.4)
	match cual:
		"escorpion":
			jefe.atacar("tenaza")
			while jefe.cuadro < 17.5:
				await physics_frame
			arana.salto.pedir(jefe.global_position - arana.global_position)
		"mantis":
			jefe.combate.fintas = [0.0, 0.0]
			jefe.combate.finales = [0.0, 0.0]
			jefe._empezar_ataque("tijera")
			for golpe: float in [0.6, 0.9]:
				while jefe.combate.t < golpe - 0.2:
					await physics_frame
				arana.desvio.pedir()
			while jefe.combate.t < 1.72:
				await physics_frame
			arana.salto.pedir()
		"sapo":
			jefe.atacar("salto")
			while not jefe._volando:
				await physics_frame
			var a_un_lado := Vector3(0, 0, -1)
			var meta: Vector3 = jefe._cae_en + a_un_lado * 5.2
			while jefe._t - Sapo.SALTO_AVISO / jefe._ritmo < jefe._dura - 0.12:
				var falta := meta - arana.global_position
				arana.direccion = Vector2(falta.x, falta.z).limit_length(1.0) if Vector2(falta.x, falta.z).length() > 0.2 else Vector2.ZERO
				await physics_frame
			arana.direccion = Vector2.ZERO
			arana.salto.pedir(a_un_lado)
	await _esperar(0.25)
	var cerca: float = {"escorpion": 4.0, "sapo": 9.0, "mantis": 2.2}[cual]
	for i in 170:  # el jefe quedó abierto: se le acerca y le mete un combo
		var falta := jefe.global_position - arana.global_position
		var plano := Vector2(falta.x, falta.z)
		arana.direccion = plano.normalized() if plano.length() > cerca else Vector2.ZERO
		if plano.length() <= cerca + 1.0 and i % 12 == 0 and not arana.en_aire:
			arana.katana.atacar()
		await physics_frame
	arana.direccion = Vector2.ZERO
	await _esperar(0.8)
	quit()
