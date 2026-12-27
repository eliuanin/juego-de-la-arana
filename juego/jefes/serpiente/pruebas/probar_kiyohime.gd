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
		var lado := Vector3(x.basis.z.z, 0, -x.basis.z.x).normalized()  # no el eje x: con la capucha, ahí abajo se tuerce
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


## La capucha abre y no se retuerce; se sueltan la máscara y el obi; las puntas cuelgan, pegan y vuelven.
func _fase_2(huesos: Skeleton3D) -> void:
	var se_ve := func(n: String) -> bool: return (k.find_child(n, true, false) as Node3D).visible
	_ver("en la fase 1 no hay capucha ni puntas", not se_ve.call("capucha") and not se_ve.call("puntas"))
	ver.fase_2()
	_correr(3.0)
	_revisar("cobra")
	_ver("la máscara y el obi se fueron, con su tinta", not (["antifaz", "cordon", "obi", "lazo", "cordon_obi", "antifaz_tinta", "obi_tinta", "lazo_tinta"].any(se_ve)))
	var abierta := (k.find_child("capucha", true, false) as MeshInstance3D).get_blend_shape_value(0)
	_ver("la capucha está abierta", se_ve.call("capucha") and abierta > 0.85, abierta)
	var arana: Node3D = ver.arana
	var tuerce := 0.0
	var largo := 0.0
	var piso_puntas := INF
	var tiron := 0.0
	for i in 720:
		arana.global_position = Vector3(sin(i / 360.0 * TAU), 0, cos(i / 360.0 * TAU)) * 14.0
		if i == 360:
			ver._salir()
		var antes := k.puntas_en[0].duplicate()
		ver._physics_process(PASO)
		for j in 7:
			var a := k.cuerpo.vertebras[j].basis
			var b := k.cuerpo.vertebras[j + 1].basis
			tuerce = maxf(tuerce, rad_to_deg((Quaternion(b.z, a.z) * b.x).angle_to(a.x)))
		for p in k.puntas_en:
			for j in range(1, p.size()):
				largo = maxf(largo, p[j].distance_to(p[j - 1]))
				piso_puntas = minf(piso_puntas, p[j].y)
		for j in antes.size():
			tiron = maxf(tiron, antes[j].distance_to(k.puntas_en[0][j]))
	_ver("la capucha no se retuerce", tuerce < 12.0, "%.0f grados por vértebra" % tuerce)
	_ver("las puntas no se estiran solas ni se hunden", largo < 0.8 * 1.1 and piso_puntas > 0.1, [largo, piso_puntas])
	_ver("las puntas no pegan saltos", tiron < 1.6, "%.2f por cuadro" % tiron)
	var blanco := Vector3(20, 4, 20)
	k.puntas[0] = func(u: float) -> Vector3: return k.nace_punta(0).lerp(blanco, u)
	_correr(0.3)
	var hueso := huesos.global_transform * huesos.get_bone_global_pose(huesos.find_bone("punta19_L")).origin
	_ver("el latigazo llega a donde le dicen", k.puntas_en[0][-1].distance_to(blanco) < 0.01 and k.to_local(hueso).distance_to(blanco) < k.puntas_en[0][0].distance_to(blanco) / 13.0)
	_ver("la otra sigue colgando", k.puntas_peso[1] == 0.0)
	k.puntas[0] = Callable()
	_correr(1.0)
	_ver("y vuelve a su largo", k.puntas_en[0][5].distance_to(k.puntas_en[0][6]) < 0.8 * 1.1)
	for i in 720:  # con ella dura, la tela puede terminar de caer, pero no ir y venir
		k.posar(PASO)
	var pasos := [k.puntas_en.duplicate(true)]
	for i in 120:
		k.posar(PASO)
		pasos.append(k.puntas_en.duplicate(true))
	var tiembla := 0  # cuántas veces va y viene el peor punto en un segundo; un resbalón suelto no es temblar
	for q in 2:
		for n in k.puntas_en[q].size():
			var veces := 0
			for i in range(2, pasos.size()):
				var va: Vector3 = pasos[i][q][n] - pasos[i - 1][q][n]
				if va.length() > 0.5 * PASO and va.dot(pasos[i - 1][q][n] - pasos[i - 2][q][n]) < 0.0:
					veces += 1
			tiembla = maxi(tiembla, veces)
	_ver("apoyada no tiembla", tiembla < 4, tiembla)
	var va := Time.get_ticks_usec()
	for i in 300:
		k.posar(PASO)
	print("fase 2: cuesta %.2f ms por cuadro" % ((Time.get_ticks_usec() - va) / 300000.0))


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
	_fase_2(huesos)
	print("FALLAS: ", fallas)
	quit(int(fallas > 0))
