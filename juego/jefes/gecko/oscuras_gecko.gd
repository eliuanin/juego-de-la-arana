class_name OscurasGecko
extends CombateGecko
## Los ataques de Yamori en la fase 2, ya sin farol: salta desde la oscuridad, muerde y se va. Los números, en ataques_gecko.gd.

const PANZA := 1.9
## La sombra que hace en el piso antes de dejarse caer: de cuánto a cuánto se cierra.
const SOMBRA := Vector2(5.5, 3.0)

var _tramo := 0
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _medio_y := 0.0
var _normal := Vector3.UP
var _empieza := 0.0
var _sombra := MeshInstance3D.new()


func _ready() -> void:
	super()
	var disco := CylinderMesh.new()
	disco.top_radius = 1.0
	disco.bottom_radius = 1.0
	disco.height = 0.01
	disco.radial_segments = 40
	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disco.material = negro
	_sombra.mesh = disco
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra.top_level = true
	add_child(_sombra)
	_sombra.hide()


func empezar(cual: String) -> void:
	super(cual)
	_tramo = 0
	_empieza = 0.0
	match cual:
		"mordida":
			_datos = AtaquesGecko.MORDIDA
			gecko.modelo.hacer("ronda", 0.08)
		"caida":
			gecko.modelo.hacer("acecho", 0.2)
		_:
			gecko.modelo.hacer("apunta", 0.12)
	if cual != "mordida":
		Sonidos.tocar(gecko, "escorpion_chasquido", 14.0, 1.2)  # el chasquido de siempre: ahí está


func quieta() -> void:
	super()
	_sombra.hide()
	gecko.modelo.lengua.hide()


func pasar(delta: float, arana: Arana) -> bool:
	_brillo.hide()
	if nombre == "mordida":
		return _en_el_piso(delta, arana) and nombre != ""
	t += delta
	var sigue := false
	match nombre:
		"picotazo":
			sigue = _tirarse(arana, AtaquesGecko.PICOTAZO_PREPARA, AtaquesGecko.PICOTAZO_VUELA, [0.0, "boca", AtaquesGecko.PICOTAZO_DANO, false, AtaquesGecko.CHICO])
		"rebote":
			sigue = _rebotar(arana)
		"lengua":
			sigue = _lenguear(delta, arana)
		"caida":
			sigue = _dejarse_caer(delta, arana)
	return sigue and nombre != ""


# ---- de pared a pared, pasándole por encima, y al final la muerde

func _rebotar(arana: Arana) -> bool:
	if _tramo >= AtaquesGecko.REBOTES:
		return _tirarse(arana, _empieza + AtaquesGecko.REBOTE_PAUSA, AtaquesGecko.REBOTE_VUELA, [0.0, "boca", AtaquesGecko.REBOTE_FINAL, false, AtaquesGecko.FUERTE])
	var sale := AtaquesGecko.PICOTAZO_PREPARA if _tramo == 0 else _empieza + AtaquesGecko.REBOTE_PAUSA
	if t < sale:
		gecko.mirar_a(arana.global_position, get_physics_process_delta_time(), 9.0)
		return true
	if _una_vez("tramo %d" % _tramo):
		_apuntar_rebote(arana)
	var s := clampf((t - sale) / _vuela, 0.0, 1.0)
	var antes := gecko.global_position
	var y := (1.0 - s) * (1.0 - s) * _desde.y + 2.0 * s * (1.0 - s) * _medio_y + s * s * _hasta.y
	gecko.global_position = _desde.lerp(_hasta, s) * Vector3(1, 0, 1) + Vector3.UP * maxf(y, 0.1)
	var va := gecko.global_position - antes
	if va.length() > 0.001 and s < 0.85:
		var volando := gecko.parado(Vector3.ZERO, (Vector3.UP - va.normalized() * va.normalized().y).normalized(), va).basis
		gecko.global_basis = Basis(gecko.global_basis.get_rotation_quaternion().slerp(volando.get_rotation_quaternion(), 0.25))
	else:
		gecko.global_basis = Basis(gecko.global_basis.get_rotation_quaternion().slerp(_llega.basis.get_rotation_quaternion(), smoothstep(0.85, 1.0, s)))
	var falta := gecko.global_position.distance_to(arana.global_position)
	var se_acerca := (arana.global_position - gecko.global_position).dot(_hasta - _desde) > 0.0
	var g := [float(_tramo), "cuerpo", AtaquesGecko.REBOTE_DANO, false, AtaquesGecko.CHICO]
	if se_acerca:
		_avisar([g[0], "boca", 0.0, false], maxf(falta - 4.0, 0.0) / AtaquesGecko.REBOTE_VUELA)
	_golpear("tramo golpe %d" % _tramo, g, arana)
	if s >= 1.0:
		gecko.global_transform = _llega
		gecko.cara = _normal
		gecko.collision_layer = Gecko.CAPA
		gecko.modelo.hacer("planta", 0.03)
		Sonidos.tocar(gecko, "tela_pega", 0.0, 1.1)
		get_tree().call_group("camara_accion", "sacudir", 0.07)
		_antes.clear()
		_empieza = t
		_tramo += 1
	return true


## Traza la pasada: de donde está, por encima de ella, hasta la pared de enfrente.
func _apuntar_rebote(arana: Arana) -> void:
	_desde = gecko.global_position
	var d := (arana.global_position - _desde) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 1.0 else (gecko.cara * Vector3(1, 0, 1)).normalized()
	var zona := Terrario.INTERIOR
	var hasta := INF
	for i: int in [0, 2]:
		if absf(d[i]) > 0.05:
			var tope := zona.end[i] if d[i] > 0.0 else zona.position[i]
			var lejos := (tope - _desde[i]) / d[i]
			if lejos > 1.0 and lejos < hasta:
				hasta = lejos
				_normal = Vector3.ZERO
				_normal[i] = -signf(d[i])
	_hasta = gecko.sobre(_desde + d * hasta, _normal)
	_llega = gecko.parado(_hasta, _normal, Vector3.UP)
	var largo := (_hasta - _desde) * Vector3(1, 0, 1)
	var s := clampf((arana.global_position - _desde).dot(largo) / maxf(largo.length_squared(), 0.01), 0.2, 0.8)
	_medio_y = (arana.global_position.y + 0.3 - (1.0 - s) * (1.0 - s) * _desde.y - s * s * _hasta.y) / (2.0 * s * (1.0 - s))
	_vuela = maxf(largo.length() / AtaquesGecko.REBOTE_VUELA, 0.3)
	gecko.collision_layer = 0
	gecko.modelo.hacer("vuela", 0.04, 0.0, _vuela)
	Sonidos.tocar(gecko, "dash", 6.0, 0.7 + 0.12 * _tramo)


# ---- la lengua, desde arriba: derecha a donde estaba ella

func _lenguear(delta: float, arana: Arana) -> bool:
	var lengua := gecko.modelo.lengua
	var vez := -1
	for i in AtaquesGecko.LENGUA.size():
		if t < AtaquesGecko.LENGUA[i] + AtaquesGecko.LENGUA_VUELVE:
			vez = i
			break
	if vez < 0:
		lengua.hide()
		return t < AtaquesGecko.LENGUA[-1] + AtaquesGecko.LENGUA_VUELVE + 0.3
	var pega: float = AtaquesGecko.LENGUA[vez]
	var boca := gecko.modelo.punto_cabeza(Vector3(0, 1.05, 3.4))
	if t < pega - AtaquesGecko.LENGUA_SALE - 0.05:
		gecko.mirar_a(arana.global_position, delta, 9.0)
		_blanco = _medio(arana)
	var g := [pega, "lengua", AtaquesGecko.LENGUA_DANO, false, AtaquesGecko.FUERTE]
	_avisar(g, (pega - t) / Gecko.RAPIDEZ)
	var fuera := clampf((t - pega + AtaquesGecko.LENGUA_SALE) / AtaquesGecko.LENGUA_SALE, 0.0, 1.0)
	fuera *= 1.0 - smoothstep(pega + 0.12, pega + AtaquesGecko.LENGUA_VUELVE, t)
	if fuera <= 0.01:
		lengua.hide()
		return true
	if _una_vez("sale %d" % vez):
		gecko.modelo.hacer("apunta", 0.03, 0.3)
		Sonidos.tocar(gecko, "sapo_lengua", 2.0, 1.3)
	_centro = boca + (_blanco - boca) * 1.12 * fuera
	_centro.y = maxf(_centro.y, 0.25)
	lengua.tirar(boca, _centro)
	if t > pega - 0.05 and t < pega + 0.12:
		_golpear("lengua %d" % vez, g, arana)
	elif _una_vez("fin lengua %d" % vez, t >= pega + 0.12):
		_antes.clear()
	return true


# ---- la llave: se deja caer del techo

func _dejarse_caer(delta: float, arana: Arana) -> bool:
	var sale := AtaquesGecko.CAIDA_SALE
	var pega := sale + AtaquesGecko.CAIDA_CAE
	if t < sale:
		for i in 3:
			var cuando: float = AtaquesGecko.CAIDA[i]
			if t >= cuando and _una_vez("chasquido %d" % i):
				Sonidos.tocar(gecko, "escorpion_chasquido", 14.0, 1.0 + 0.16 * i)
			_brillo_en(gecko.modelo.punto_cabeza(Vector3(0, 1.75, 2.9)), ROJO if i == 2 else CREMA, (t - cuando) / 0.3)
		if t < AtaquesGecko.CAIDA_FIJA:
			_blanco = arana.global_position * Vector3(1, 0, 1)
			gecko.seguir_en_el_techo(_blanco, delta * 2.2)
	if t < pega:
		var cierra := smoothstep(0.2, pega, t)
		_sombra.show()
		_sombra.global_transform = Transform3D(Basis.from_scale(Vector3(1, 1, 1) * lerpf(SOMBRA.x, SOMBRA.y, cierra)), Vector3(gecko.global_position.x, 0.04, gecko.global_position.z))
		((_sombra.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color = Color(0.01, 0.01, 0.03, lerpf(0.15, 0.75, cierra))
	if t < sale:
		return true
	if _una_vez("cae"):
		_sale = gecko.global_transform
		_llega = gecko.parado(gecko.global_position * Vector3(1, 0, 1), Vector3.UP, (arana.global_position - gecko.global_position) * Vector3(1, 0, 1))
		gecko.collision_layer = 0
		gecko.modelo.hacer("aire", 0.05)
		Sonidos.tocar(gecko, "escorpion_amenaza", 2.0, 1.7)
	var s := clampf((t - sale) / AtaquesGecko.CAIDA_CAE, 0.0, 1.0)
	if s < 1.0:
		gecko.global_position = _sale.origin.lerp(_llega.origin, s * s)
		gecko.global_basis = Basis(_sale.basis.get_rotation_quaternion().slerp(_llega.basis.get_rotation_quaternion(), smoothstep(0.0, 0.9, s)))
		return true
	if _una_vez("llega"):
		_sombra.hide()
		gecko.global_transform = _llega
		gecko.cara = Vector3.UP
		gecko.collision_layer = Gecko.CAPA
		gecko.modelo.hacer("cae_mordiendo", 0.03)
		Sonidos.tocar(gecko, "sapo_cae", 2.0, 1.2)
		PisoRoto.golpear(gecko.get_parent(), _llega.origin, 3.4)
		get_tree().call_group("camara_accion", "sacudir", 0.28)
		var d := (arana.global_position - _llega.origin) * Vector3(1, 0, 1)
		var arriba := arana.global_position.y > 3.0
		if not arriba and Respuesta.acierta(arana, Respuesta.Cual.SALIR, -d, d.length(), AtaquesGecko.CAIDA_ZAFA):
			_anotar("otra")
			gecko.contestada(arana, AtaquesGecko.FUERTE)
			gecko.caer_panza_arriba.call_deferred()
			return true
		if not arriba and d.length() < AtaquesGecko.CAIDA_ANCHO and arana.vida.actual > 0.0:
			var golpe := Golpe.new(AtaquesGecko.CAIDA_DANO, 2.0, gecko)
			golpe.desviable = false
			golpe.remata = true
			golpe.punto = _medio(arana)
			golpe.direccion = d.normalized() if d.length() > 0.1 else gecko.global_basis.z
			arana.vida.recibir(golpe)
			Impacto.mostrar(gecko.get_parent(), golpe)
		arana.salir_de_adentro(gecko)
	return t < pega + 0.7


func _filo(con: String) -> Array[Vector3]:
	if con == "lengua":
		return [gecko.modelo.punto_cabeza(Vector3(0, 1.05, 3.4)), _centro]
	return super(con)
