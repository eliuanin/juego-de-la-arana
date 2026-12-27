extends SceneTree
## Que Kiyohime se deslice sin patinar, no se atraviese a sí misma ni a la campana, y se enrosque sola.
## godot --headless --path juego --fixed-fps 60 --script res://jefes/serpiente/pruebas/probar_kiyohime.gd

const PASO := 1.0 / 60.0

var fallas := 0
var ver: Node3D
var k: ModeloKiyohime
## Lo peor que se vio en cada tramo de la prueba.
var patina := 0.0
var se_mete := 1.0
var campana := INF
var estira := Vector2(INF, 0)
var piso := INF
var salto := 0.0
var dobla := 0.0


func _initialize() -> void:
	_probar()


func _ver(que: String, bien: bool, dato: Variant = "") -> void:
	print(("bien   " if bien else "FALLA  ") + que + "  " + str(dato))
	fallas += int(not bien)


func _paso(antes: Array[Transform3D]) -> void:
	var c := k.cuerpo
	var largo := c.cabeza.origin.distance_to(c.vertebras[0].origin)
	for i in CuerpoSerpiente.CUANTAS:
		var x := c.vertebras[i]
		piso = minf(piso, x.origin.y - c.radios[i])
		salto = maxf(salto, x.origin.distance_to(antes[i].origin))
		if i and i <= CuerpoSerpiente.AIRE:
			largo += x.origin.distance_to(c.vertebras[i - 1].origin)
		if x.origin.y < 6.5:
			campana = minf(campana, Vector2(x.origin.x, x.origin.z).length() - c.radios[i] - CampanaKiyohime.RADIO)
		if i <= CuerpoSerpiente.AIRE:
			continue
		var va := x.origin - antes[i].origin  # de costado, en el piso
		var lado := Vector3(x.basis.x.x, 0, x.basis.x.z).normalized()
		if va.length() > 0.02:
			patina = maxf(patina, absf(va.dot(lado)) / va.length())
		for j in range(i + CuerpoSerpiente.VECINAS, CuerpoSerpiente.CUANTAS):
			se_mete = minf(se_mete, x.origin.distance_to(c.vertebras[j].origin) / (c.radios[i] + c.radios[j]))
	for i in range(1, CuerpoSerpiente.AIRE):  # el doblez de cada junta del cuello, en grados
		dobla = maxf(dobla, rad_to_deg((c.vertebras[i - 1].origin - c.vertebras[i].origin).angle_to(c.vertebras[i].origin - c.vertebras[i + 1].origin)))
	estira = Vector2(minf(estira.x, largo), maxf(estira.y, largo))


func _correr(segundos: float) -> void:
	patina = 0.0
	se_mete = 1.0
	campana = INF
	estira = Vector2(INF, 0)
	piso = INF
	salto = 0.0
	dobla = 0.0
	for i in int(segundos / PASO):
		var antes: Array[Transform3D] = k.cuerpo.vertebras.duplicate()
		ver._physics_process(PASO)
		_paso(antes)


func _revisar(donde: String) -> void:
	_ver(donde + ": no patina de costado", patina < 0.2, "%.2f" % patina)
	_ver(donde + ": no se atraviesa", se_mete > 0.75, "%.2f" % se_mete)
	_ver(donde + ": no se mete en la campana", campana > -0.35, "%.2f" % campana)
	_ver(donde + ": el cuello mide siempre lo mismo", estira.x > 10.9 and estira.y < 11.9, estira)
	_ver(donde + ": el cuello no se quiebra", dobla < 32.0, "%.0f grados" % dobla)
	_ver(donde + ": no se hunde en el piso", piso > -0.05, "%.2f" % piso)
	_ver(donde + ": nada pega saltos", salto < 0.45, "%.2f por cuadro" % salto)


func _probar() -> void:
	ver = load("res://jefes/serpiente/ver_kiyohime.tscn").instantiate()
	root.add_child(ver)
	await physics_frame
	ver.set_physics_process(false)
	k = ver.kiyohime
	var huesos: Skeleton3D = k.find_children("*", "Skeleton3D", true, false)[0]
	_ver("tiene todas las vértebras", huesos.find_bone("v%02d" % (CuerpoSerpiente.CUANTAS - 1)) >= 0 and huesos.find_bone("v%02d" % CuerpoSerpiente.CUANTAS) < 0)
	_correr(10.0)
	_revisar("enroscada")
	_ver("enroscada, son tres pisos", k.cuerpo.vertebras[14].origin.y > 4.5, "%.1f" % k.cuerpo.vertebras[14].origin.y)
	ver._salir()
	_correr(8.0)
	_revisar("al salir")
	_correr(20.0)
	_revisar("paseando")
	var alto := 0.0
	for x in k.cuerpo.vertebras.slice(CuerpoSerpiente.AIRE):
		alto = maxf(alto, x.origin.y)
	_ver("la pila se desarmó", alto < 4.0, "%.1f" % alto)
	ver.paseando = false
	var tarda := 0.0
	while k.cuerpo.enroscado < CuerpoSerpiente.VUELTAS * TAU and tarda < 40.0:
		_correr(1.0)
		tarda += 1.0
		if se_mete < 0.75 or campana < -0.35 or salto > 0.45 or dobla > 32.0:
			_ver("al enroscarse, segundo %d" % tarda, false, [se_mete, campana, salto, dobla])
	_ver("se enrosca sola", tarda < 40.0, "%d s" % tarda)
	_correr(3.0)
	_revisar("enroscada otra vez")
	# la araña le da la vuelta: la sigue con la cabeza
	var arana: Node3D = ver.arana
	for i in 480:
		arana.global_position = Vector3(sin(i / 480.0 * TAU), 0, cos(i / 480.0 * TAU)) * 14.0
		if i % 60 == 0:
			_correr(1.0)
			_ver("mirando alrededor, %d grados" % (i * 0.75), estira.x > 10.5 and salto < 0.6 and dobla < 32.0, [estira, salto, dobla])
	var va := Time.get_ticks_usec()
	for i in 300:
		k.posar(PASO)
	print("cuesta %.2f ms por cuadro" % ((Time.get_ticks_usec() - va) / 300000.0))
	print("FALLAS: ", fallas)
	quit(int(fallas > 0))
