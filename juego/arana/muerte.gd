class_name MuerteArana
extends Node
## Cómo muere la araña: el último golpe la tira para atrás, la da vuelta en el aire y cae panza arriba, sin la katana.
## Si no la mató un golpe (el ácido del sapo), se le doblan las patas y se da vuelta sola. Después las patas se le
## cierran de a una, con temblores, porque a una araña sin vida se le va la presión que las estira. Al final queda
## pálida, como la piel recién mudada. Es solo dibujo: moverse y caer lo hace arana.gd.

## Los momentos, en segundos desde que se queda sin vida. Si estaba en el aire, el vuelco espera a que caiga.
const VUELCO := 0.62
## Con un golpe: lo que tarda en darse vuelta, con cuánto sale para arriba, y entre qué velocidades sale para el costado.
const GOLPE_VUELCA := 0.46
const GOLPE_SUBE := 7.5
const GOLPE_EMPUJA := Vector2(5.0, 9.0)
## Más arriba que esto no suelta la katana hasta caer.
const SUELTA_HASTA := 3.0
const VUELCO_DURA := 0.55
const CIERRA := 1.45           # cuándo empieza a cerrar la primera pata...
const CIERRA_CADA := 0.13      # ... cada cuánto la siguiente...
const CIERRA_DURA := 1.15      # ... y cuánto tarda cada una
const PALIDA := Vector2(1.5, 4.6)
## Los últimos espasmos: cuándo, y cuánto se abren las patas.
const ESPASMOS := [Vector2(3.25, 0.20), Vector2(3.95, 0.11)]
const TERMINA := 5.0

## Altura del medio del cuerpo: hundida contra el piso, y panza arriba apoyada en el lomo.
const HUNDIDA := 0.78
const DE_ESPALDAS := 0.47
## Cuánto sube al darse vuelta, para pasar por encima de las patas de ese lado.
const PASA_POR_ENCIMA := 0.42
## Queda un poco ladeada, no perfecta.
const LADEADA := 0.16
## Lo que se encogen las patas al secarse.
const ENCOGE := 0.84
## En qué orden se cierran (las de patas.patas).
const ORDEN := [2, 5, 0, 4, 1, 3]

const KATANA_CAE := 0.12
const KATANA_DURA := 0.50
const PRENDA_DURA := 0.75

var arana: Arana
var activa := false
var _t := 0.0
var _lado := 1.0               # de qué lado le quedan la katana y lo demás
## El golpe que la mató, o null. Lo pone arana.gd.
var golpe: Golpe
var _volcada := false          # la da vuelta el golpe
var _gira := 0.0               # cuánto hace que la está dando vuelta
var _hacia := Vector3.LEFT     # para dónde se da vuelta, con los ejes de la araña
var _patas: PatasArana
var _huesos: Skeleton3D
var _desde_cuerpo := Transform3D.IDENTITY    # el cuerpo al morir, respecto del descanso
var _desde_puntas: Array[Vector3] = []       # dónde pisaba cada pata, en el mundo
var _desde_brazos: Array[Vector3] = []
var _suelta := -1.0           # hace cuánto se le cayó todo de las manos; -1, todavía no
var _katana_agarrada := Transform3D.IDENTITY # la katana respecto del cuerpo, mientras la tiene
var _katana_desde := Transform3D.IDENTITY
var _katana_hasta := Transform3D.IDENTITY
var _katana_sono := false
var _golpeo_piso := false
var _pintura: Array[ShaderMaterial] = []
var _prenda: Node3D            # lo que llevaba puesto, suelto por el piso
var _prenda_desde := Transform3D.IDENTITY
var _prenda_hasta := Transform3D.IDENTITY


## Ya no se mueve más.
func quieta() -> bool:
	return activa and _t >= TERMINA


func empezar() -> void:
	activa = true
	_t = 0.0
	_katana_sono = false
	_golpeo_piso = false
	_patas = arana.patas
	_huesos = _patas.esqueleto
	_patas.pegada = false
	# cae para el lado al que la empujaron
	_lado = -1.0 if arana.global_basis.x.dot(arana.velocity) > 0.0 else 1.0
	_hacia = Vector3.LEFT * _lado
	_volcada = golpe != null
	_gira = 0.0
	if _volcada:
		_salir_volando()
	_desde_cuerpo = _huesos.get_bone_pose(_patas._cuerpo) * _patas._desde_cuerpo
	_desde_puntas.clear()
	for p in _patas.patas:
		_desde_puntas.append(p.pos)
	_desde_brazos.clear()
	var al_cuerpo := (_huesos.global_transform * _desde_cuerpo).affine_inverse()
	for p in _patas.brazos:
		_desde_brazos.append(al_cuerpo * p.pos)
	_katana_agarrada = al_cuerpo * _patas.katana_en_mundo
	_suelta = -1.0
	_pintura.clear()
	for malla: MeshInstance3D in _patas.find_children("*", "MeshInstance3D", true, false):
		var m := malla.material_override as ShaderMaterial
		if m and m.shader == EstiloComic.COMIC and (malla.name.begins_with("pelo") or malla.name.begins_with("ojos")):
			_pintura.append(m)
	_aflojar_prenda()
	var cam := arana.get_viewport().get_camera_3d() as CamaraArana
	if cam and cam.objetivo == arana:
		cam.despedir()


## El golpe la levanta y la tira para el lado contrario al que lo dio.
func _salir_volando() -> void:
	var plano := Vector3(arana.velocity.x, 0, arana.velocity.z)
	if plano.length() < 1.0:
		plano = -arana.global_basis.z
		if is_instance_valid(golpe.autor) and golpe.autor is Node3D:
			var lejos := arana.global_position - (golpe.autor as Node3D).global_position
			if Vector2(lejos.x, lejos.z).length() > 0.1:
				plano = Vector3(lejos.x, 0, lejos.z).normalized()
	_hacia = (arana.global_basis.inverse() * plano).normalized()
	plano = plano.normalized() * clampf(plano.length(), GOLPE_EMPUJA.x, GOLPE_EMPUJA.y)
	arana.velocity = Vector3(plano.x, maxf(arana.velocity.y, GOLPE_SUBE), plano.z)
	arana.en_aire = true


## Vuelve a estar entera, parada en el mismo lugar.
func revivir() -> void:
	activa = false
	golpe = null
	_palidecer(0.0)
	for p in _patas.patas + _patas.brazos:
		_huesos.set_bone_pose_scale(p.tibia, Vector3.ONE)
	if is_instance_valid(_prenda):
		_prenda.queue_free()
	_prenda = null
	var tenia := [arana.sombrero != null, arana.tambor != null, arana.garras != null, arana.farol != null, arana.obi != null, arana.abanico != null]
	arana._dejar_prenda()
	arana.llevar_sombrero(tenia[0])
	arana.llevar_tambor(tenia[1])
	arana.llevar_garras(tenia[2])
	arana.llevar_farol(tenia[3])
	arana.llevar_obi(tenia[4])
	arana.llevar_abanico(tenia[5])
	_patas.apoyar()


func actualizar(delta: float) -> void:
	_t += delta
	if _volcada:
		_gira += delta
		var cae := VUELCO + VUELCO_DURA
		_t = minf(_t, cae) if arana.en_aire or _vuelta() < 1.0 else maxf(_t, cae)
	elif arana.en_aire:
		_t = minf(_t, VUELCO)
	if _suelta >= 0.0:
		_suelta += delta
	elif _t >= KATANA_CAE and (not arana.en_aire or (_volcada and arana.global_position.y - _patas.suelo_debajo() < SUELTA_HASTA)):
		_soltar_todo()
	_patas.transform = _patas._base
	var cuerpo := _posar_cuerpo()
	_posar_patas(cuerpo)
	_posar_brazos(cuerpo)
	_posar_katana(cuerpo)
	_caer_prenda()
	_palidecer(smoothstep(PALIDA.x, PALIDA.y, _t))


# ---- el cuerpo

## De 0 (parada) a 1 (panza arriba).
func _vuelta() -> float:
	if _volcada:  # sale de golpe y llega frenando
		return 1.0 - pow(1.0 - clampf(_gira / GOLPE_VUELCA, 0.0, 1.0), 1.5)
	var x := clampf((_t - VUELCO) / VUELCO_DURA, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## Cuánto lleva desde que apoyó el lomo.
func _de_espaldas() -> float:
	return _t - VUELCO - VUELCO_DURA


## Dónde va el cuerpo, como un movimiento desde el modelo en descanso.
func _posar_cuerpo() -> Transform3D:
	var vuelta := _vuelta()
	var cede := 0.0 if _volcada else smoothstep(0.0, VUELCO * 0.85, _t)
	var alto := lerpf(lerpf(_patas._cuerpo_quieto.origin.y, HUNDIDA, cede), DE_ESPALDAS, vuelta)
	if not _volcada:
		alto += PASA_POR_ENCIMA * sin(vuelta * PI)
	var giro := vuelta * (PI - LADEADA) + 0.22 * cede * (1.0 - vuelta) + _temblor(1.0, 31.0) * 0.035 * cede * (1.0 - vuelta)
	var s := _de_espaldas()
	if s > 0.0 and not arana.en_aire:  # se hamaca sobre el lomo y se queda
		giro += 0.30 * exp(-s * 3.2) * sin(s * 10.0)
		alto += 0.10 * exp(-s * 7.0) * absf(sin(s * 12.0))
		if not _golpeo_piso:
			_golpeo_piso = true
			Sonidos.tocar(arana, "aterriza", -3.0, 0.8)
	for e: Vector2 in ESPASMOS:
		giro += _espasmo(e) * 0.12
	var cabecea := 0.28 * cede * (1.0 - vuelta) - 0.05 * vuelta
	var girado := Basis(Vector3.UP.cross(_hacia).normalized(), giro) * Basis(Vector3.RIGHT, cabecea)
	# al girar rueda para ese lado, no gira en el lugar
	var medio := _hacia * 0.55 * vuelta + Vector3.UP * alto
	var meta := Transform3D(girado, medio) * Transform3D(Basis.IDENTITY, -_patas._cuerpo_quieto.origin)
	var cuerpo := _desde_cuerpo.interpolate_with(meta, smoothstep(0.0, 0.25, _t))
	_huesos.set_bone_pose(_patas._cuerpo, cuerpo * _patas._cuerpo_quieto)
	# panza arriba la cola se cae hacia el piso
	_patas._girar(_patas._abdomen, Basis(Vector3.RIGHT, lerpf(0.12 * cede, 0.10, vuelta) + _temblor(2.0, 23.0) * 0.03 * (1.0 - _cierre(5))))
	for i in 2:
		_patas._girar(_patas._palpos[i], Basis(Vector3.RIGHT, 0.5 * _cierre(i)))
	return cuerpo


## Un temblor que no se repite, de -1 a 1.
func _temblor(cual: float, rapidez: float) -> float:
	return sin(_t * rapidez + cual * 2.4) * 0.6 + sin(_t * rapidez * 1.73 + cual * 5.1) * 0.4


func _espasmo(e: Vector2) -> float:
	var s := _t - e.x
	return e.y * exp(-s * 7.0) * minf(s * 30.0, 1.0) if s > 0.0 else 0.0


# ---- las patas

## Cuánto se cerró esa pata, de 0 a 1. Tironea: no se cierra pareja.
func _cierre(i: int) -> float:
	var x := clampf((_t - CIERRA - CIERRA_CADA * ORDEN.find(i)) / CIERRA_DURA, 0.0, 1.0)
	return clampf(smoothstep(0.0, 1.0, x) + 0.07 * sin(x * TAU * 2.0) * (1.0 - x), 0.0, 1.0)


func _posar_patas(cuerpo: Transform3D) -> void:
	var al_modelo := _huesos.global_transform.affine_inverse()
	var piso := al_modelo.origin.y + arana.global_position.y
	var suelta := smoothstep(VUELCO - 0.12, VUELCO + VUELCO_DURA * 0.5, _t) if not arana.en_aire else smoothstep(0.0, 0.3, _t)
	for i in _patas.patas.size():
		var p := _patas.patas[i]
		var afuera := Vector3(signf(p.punta.x), 0.0, p.punta.z * 0.45).normalized()
		var cierre := _cierre(i)
		for e: Vector2 in ESPASMOS:
			cierre -= _espasmo(e) * (0.7 + 0.3 * sin(i * 2.7))
		var pisando := al_modelo * _desde_puntas[i] if not arana.en_aire else cuerpo * p.punta
		# se le abren para afuera cuando ceden
		pisando += Vector3(p.punta.x, 0, p.punta.z).normalized() * 0.22 * smoothstep(0.0, VUELCO, _t)
		# en el aire, abiertas y pataleando
		var patalea := 1.0 - smoothstep(CIERRA, CIERRA + 0.9, _t)
		var abierta := p.cadera + afuera * 1.18 + Vector3.DOWN * 0.72
		abierta += Vector3(_temblor(i, 17.0) * 0.16, _temblor(i + 3.0, 21.0) * 0.20, _temblor(i + 7.0, 15.0) * 0.16) * patalea
		# cerrada: la rodilla para afuera y la punta cruzada por encima de la panza
		var cerrada := Vector3(-signf(p.punta.x) * (0.10 + 0.05 * (i % 3)), p.cadera.y - 1.02 - 0.05 * (i % 2), p.punta.z * 0.26 + 0.05)
		cerrada += Vector3(_temblor(i, 37.0), _temblor(i + 1.0, 41.0), 0.0) * 0.022 * (1.0 - smoothstep(2.6, 4.2, _t)) * smoothstep(0.1, 0.6, cierre)
		var meta := pisando.lerp(cuerpo * abierta.lerp(cerrada, cierre), suelta)
		meta.y = maxf(meta.y, piso + 0.03)
		var codo := p.codo_natural().lerp((afuera + Vector3.DOWN * 0.55).normalized(), smoothstep(0.0, 0.7, cierre)).normalized()
		_doblar(p, cuerpo, meta, codo, lerpf(1.0, ENCOGE, clampf(cierre, 0.0, 1.0)))
		p.pos = _huesos.global_transform * p.punta_doblada


func _posar_brazos(cuerpo: Transform3D) -> void:
	for i in 2:
		var p := _patas.brazos[i]
		var x := signf(p.cadera.x)
		var suelto := p.cadera + Vector3(x * 0.55, -0.55, 0.85)
		suelto += Vector3(_temblor(i + 11.0, 18.0), _temblor(i + 13.0, 22.0), 0.0) * 0.10 * (1.0 - smoothstep(CIERRA, CIERRA + 0.9, _t))
		var cerrado := p.cadera + Vector3(-x * 0.42, -0.72, 0.30)
		var cierre := _cierre(i * 3 + 1)
		var meta := _desde_brazos[i].lerp(suelto.lerp(cerrado, cierre), smoothstep(0.0, 0.35, _suelta))
		var codo := p.codo_natural().lerp(Vector3(x, -0.4, 0.2).normalized(), cierre).normalized()
		_doblar(p, cuerpo, cuerpo * meta, codo, lerpf(1.0, ENCOGE, cierre))


func _doblar(p: PatasArana.Pata, cuerpo: Transform3D, meta: Vector3, codo: Vector3, encoge: float) -> void:
	p.doblar(cuerpo, meta, codo)
	var pose := cuerpo * _patas._cuerpo_quieto
	_huesos.set_bone_pose(p.femur, pose.affine_inverse() * p.femur_doblado)
	var tibia := p.femur_doblado.affine_inverse() * p.tibia_doblada
	_huesos.set_bone_pose(p.tibia, tibia * Transform3D(Basis.from_scale(Vector3.ONE * encoge), Vector3.ZERO))


# ---- lo que se le cae

## La katana se le va de las manos y queda acostada en el piso, del lado contrario al que cae la araña.
func _posar_katana(cuerpo: Transform3D) -> void:
	var pose := _huesos.global_transform * cuerpo
	var en_mundo := pose * _katana_agarrada
	if _suelta < 0.0:
		_katana_desde = en_mundo
	else:
		en_mundo = _cayendo(_katana_desde, _katana_hasta, _suelta / KATANA_DURA, 0.55)
		if _suelta >= KATANA_DURA and not _katana_sono:
			_katana_sono = true
			Sonidos.tocar(arana, "guardia", -9.0, 0.8)
	_huesos.set_bone_pose(_patas._katana, _patas._desde_cuerpo * pose.affine_inverse() * en_mundo * KatanaArana.agrandada() * _huesos.get_bone_global_rest(_patas._katana))
	_patas.katana_en_mundo = en_mundo
	arana.katana.despues_de_mover(en_mundo)


## Se le suelta todo: decide dónde queda cada cosa.
func _soltar_todo() -> void:
	_suelta = 0.0
	_katana_desde = _patas.katana_en_mundo
	var hoja := KatanaArana.HOJA.normalized()
	var plano := hoja.cross(KatanaArana.FILO).normalized()
	var hacia := arana.global_basis * Vector3(0.45 * _lado, 0.0, 0.9).normalized()
	var giro := _ejes(hacia, Vector3.UP) * _ejes(hoja, plano).transposed()
	_katana_hasta = Transform3D(giro, _en_el_piso(Vector3(1.55 * _lado, 0.0, 0.2)) + Vector3.UP * 0.08 - giro * KatanaArana.MANO)
	if _prenda:
		var modelo := _prenda.global_transform
		_prenda.reparent(arana.get_parent())
		_prenda_desde = modelo
		var de_pie := Basis(Vector3.UP, arana.global_rotation.y + 0.6 * _lado).scaled(modelo.basis.get_scale())
		var lugar := _en_el_piso(Vector3(-0.5 * _lado, 0.0, 2.1) if arana.sombrero else Vector3(2.7 * _lado, 0.0, -0.9))
		_prenda_hasta = Transform3D(de_pie, lugar - Vector3.UP * _lo_de_abajo(_prenda, de_pie))


static func _ejes(hacia: Vector3, arriba: Vector3) -> Basis:
	return Basis(hacia, arriba, hacia.cross(arriba))


## Un lugar al lado de la araña, sobre el piso y de este lado del vidrio.
func _en_el_piso(corrido: Vector3) -> Vector3:
	var lugar := arana._lejos_del_vidrio(arana.global_transform * corrido)
	lugar.y = _patas._suelo_en(lugar).y
	return lugar


## Qué tan abajo de su origen llega ese modelo, con ese giro.
func _lo_de_abajo(modelo: Node3D, giro: Basis) -> float:
	var abajo := INF
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		if malla.visible:
			var caja := Transform3D(giro) * modelo.global_transform.affine_inverse() * malla.global_transform * malla.get_aabb()
			abajo = minf(abajo, caja.position.y)
	return abajo if is_finite(abajo) else 0.0


## De un lugar a otro por el aire: sube un poco, cae, y rebota una vez.
func _cayendo(desde: Transform3D, hasta: Transform3D, x: float, sube: float) -> Transform3D:
	var y := clampf(x, 0.0, 1.0)
	var va := desde.interpolate_with(hasta, y)
	va.origin.y = lerpf(desde.origin.y, hasta.origin.y, y * y) + sube * 4.0 * y * (1.0 - y)
	if x > 1.0:
		va.origin.y += 0.16 * maxf(sin(minf((x - 1.0) / 0.45, 1.0) * PI), 0.0)
	return va


## El sombrero y el tambor se le caen; las garras, que son fantasmas, se apagan; el farol cae y se apaga; el obi y el cinto le quedan puestos.
func _aflojar_prenda() -> void:
	_prenda = null
	if arana.garras:
		arana.garras.arana = null
		var se_va := arana.garras.create_tween()
		se_va.tween_property(arana.garras._hoces, "scale", Vector3.ONE * 0.01, 0.7)
		se_va.tween_callback(arana.garras.hide)
	elif arana.farol:
		arana.farol.apagar()
	elif arana.sombrero or arana.tambor:
		var puesta: Node3D = arana.sombrero if arana.sombrero else arana.tambor
		_prenda = puesta.get_child(0)
		for atadura: String in ["cordones", "correas"]:
			if _prenda.has_node(atadura):
				(_prenda.get_node(atadura) as Node3D).hide()


func _caer_prenda() -> void:
	if is_instance_valid(_prenda) and _suelta >= 0.0:
		_prenda.global_transform = _cayendo(_prenda_desde, _prenda_hasta, _suelta / PRENDA_DURA, 0.9)


# ---- el color

func _palidecer(cuanto: float) -> void:
	for m in _pintura:
		m.set_shader_parameter("palidez", cuanto)
