class_name OscurasGekko
extends CombateGekko
## Los ataques de Yamori en la fase 2, ya sin farol: salta desde la oscuridad, muerde y se va. Los números, en ataques_gekko.gd.

const PANZA := 1.9
## La sombra que hace en el piso antes de dejarse caer: de cuánto a cuánto se cierra mientras la sigue. Al fijarse queda
## justo del tamaño del golpe.
const SOMBRA := Vector2(5.5, 3.6)
const LATE := 0.14

var _tramo := 0
var _desde := Vector3.ZERO
var _hasta := Vector3.ZERO
var _sube := 0.3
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
			_datos = AtaquesGekko.MORDIDA
			_corta = _datos.dura
			gekko.modelo.hacer("ronda", 0.08)
		"caida":
			gekko.modelo.hacer("acecho", 0.2)
		_:
			gekko.modelo.hacer("apunta", 0.12)
	if cual not in ["mordida", "lengua"]:  # la lengua tiene su propio aviso
		Sonidos.tocar(gekko, "escorpion_chasquido", 14.0, 1.2)  # el chasquido de siempre: ahí está


func quieta() -> void:
	super()
	_sombra.hide()
	gekko.modelo.lengua.hide()


func pasar(delta: float, arana: Arana) -> bool:
	_brillo.hide()
	gekko.modelo.ojos.peligro = 0.0
	if nombre == "mordida":
		return _en_el_piso(delta, arana) and nombre != ""
	t += delta
	var sigue := false
	match nombre:
		"cazada":
			sigue = _tirarse(arana, AtaquesGekko.CAZADA_PREPARA, AtaquesGekko.PICOTAZO_VUELA, [0.0, "boca", AtaquesGekko.CAZADA_DANO, false, AtaquesGekko.CHICO])
		"picotazo":
			sigue = _tirarse(arana, AtaquesGekko.PICOTAZO_PREPARA, AtaquesGekko.PICOTAZO_VUELA, [0.0, "boca", AtaquesGekko.PICOTAZO_DANO, false, AtaquesGekko.CHICO])
		"rebote":
			sigue = _rebotar(arana)
		"lengua":
			sigue = _lenguear(delta, arana)
		"caida":
			sigue = _dejarse_caer(delta, arana)
	return sigue and nombre != ""


# ---- de pared a pared, y en el medio cae al piso y la muerde. A la última se queda

func _rebotar(arana: Arana) -> bool:
	var sale := AtaquesGekko.PICOTAZO_PREPARA if _tramo == 0 else _empieza + AtaquesGekko.REBOTE_PAUSA
	if _tramo >= AtaquesGekko.REBOTES:
		return _tirarse(arana, sale, AtaquesGekko.REBOTE_VUELA, [0.0, "boca", AtaquesGekko.REBOTE_FINAL, false, AtaquesGekko.FUERTE])
	var vez := str(_tramo)
	if not _hecho.has("sube" + vez):
		_tirarse(arana, sale, AtaquesGekko.REBOTE_VUELA, [float(_tramo), "boca", AtaquesGekko.REBOTE_DANO, false, AtaquesGekko.CHICO], vez)
		if not _hecho.has("llega" + vez):
			return true
		var se_va := sale + _vuela + AtaquesGekko.REBOTE_PISO
		if t > se_va - Gekko.ENCOGE and _una_vez("junta" + vez):
			gekko.modelo.hacer("encoge", 0.06, 0.0, Gekko.ENCOGE)
		if t < se_va:
			return true
		_hecho["sube" + vez] = true
		_empieza = t
		_apuntar_rebote(arana)
	return _subir()


## Desde el piso, a la pared de enfrente.
func _subir() -> bool:
	var s := clampf((t - _empieza) / _sube, 0.0, 1.0)
	var va := 1.0 - pow(1.0 - s, 1.4)
	gekko.global_position = _desde.lerp(_hasta, va) + Vector3.UP * 2.2 * sin(va * PI)
	gekko.global_basis = Basis(_sale.basis.get_rotation_quaternion().slerp(_llega.basis.get_rotation_quaternion(), smoothstep(0.1, 0.9, s)))
	if s >= 1.0:
		gekko.global_transform = _llega
		gekko.cara = _normal
		gekko.collision_layer = Gekko.CAPA
		gekko.modelo.hacer("planta", 0.03)
		Sonidos.tocar(gekko, "tela_pega", 0.0, 1.1)
		get_tree().call_group("camara_accion", "sacudir", 0.07)
		_antes.clear()
		_empieza = t
		_tramo += 1
	return true


## Traza el salto: de donde está hasta la pared que ella tiene atrás.
func _apuntar_rebote(arana: Arana) -> void:
	_sale = gekko.global_transform
	_desde = _sale.origin
	var d := (arana.global_position - _desde) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 1.0 else (gekko.cara * Vector3(1, 0, 1)).normalized()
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
	_hasta = gekko.sobre(_desde + d * hasta + Vector3.UP * AtaquesGekko.REBOTE_ALTO, _normal)
	_llega = gekko.parado(_hasta, _normal, Vector3.UP)
	_sube = maxf(_hasta.distance_to(_desde) / AtaquesGekko.REBOTE_VUELA, 0.3)
	gekko.collision_layer = 0
	gekko.modelo.hacer("vuela", 0.04, 0.0, _sube)
	Sonidos.tocar(gekko, "dash", 6.0, 0.7 + 0.12 * _tramo)


# ---- la lengua, desde arriba: derecha a donde estaba ella

func _lenguear(delta: float, arana: Arana) -> bool:
	var lengua := gekko.modelo.lengua
	var vez := -1
	for i in AtaquesGekko.LENGUA.size():
		if t < AtaquesGekko.LENGUA[i] + AtaquesGekko.LENGUA_VUELVE:
			vez = i
			break
	if vez < 0:
		lengua.hide()
		return t < AtaquesGekko.LENGUA[-1] + AtaquesGekko.LENGUA_VUELVE + 0.3
	var pega: float = AtaquesGekko.LENGUA[vez]
	var boca := gekko.modelo.punto_cabeza(Vector3(0, 1.05, 3.4))
	if t < pega - AtaquesGekko.LENGUA_SALE - 0.05:
		gekko.mirar_a(arana.global_position, delta, 9.0)
		_blanco = _medio(arana)
	var g := [pega, "lengua", AtaquesGekko.LENGUA_DANO, false, AtaquesGekko.FUERTE]
	_avisar(g, (pega - t) / Gekko.RAPIDEZ)
	var fuera := clampf((t - pega + AtaquesGekko.LENGUA_SALE) / AtaquesGekko.LENGUA_SALE, 0.0, 1.0)
	fuera *= 1.0 - smoothstep(pega + 0.12, pega + AtaquesGekko.LENGUA_VUELVE, t)
	if fuera <= 0.01:
		_asomar(boca, pega)
		return true
	if _una_vez("sale %d" % vez):
		gekko.modelo.hacer("apunta", 0.03, 0.3)
		Sonidos.tocar(gekko, "sapo_lengua", 2.0, 1.3)
	_centro = boca + (_blanco - boca) * 1.12 * fuera
	_centro.y = maxf(_centro.y, 0.25)
	lengua.tirar(boca, _centro)
	if t > pega - 0.05 and t < pega + 0.12:
		_golpear("lengua %d" % vez, g, arana)
	elif _una_vez("fin lengua %d" % vez, t >= pega + 0.12):
		_antes.clear()
	return true


## Antes de tirarla le cuelga de la boca, latigueando, y le gorgotea la garganta. La guarda de golpe y ahí sale.
func _asomar(boca: Vector3, pega: float) -> void:
	var lengua := gekko.modelo.lengua
	var desde := pega - AtaquesGekko.LENGUA_AVISA
	var guarda := pega - AtaquesGekko.LENGUA_GUARDA
	if t < desde:
		lengua.hide()
		return
	if _una_vez("garganta %.2f" % pega):
		Sonidos.tocar(gekko, "gekko_lengua")
	var afuera := smoothstep(desde, desde + 0.25, t) * (1.0 - smoothstep(guarda - 0.08, guarda, t))
	if afuera <= 0.02:
		lengua.hide()
		return
	lengua.colgar(boca, (_blanco - boca).normalized(), gekko.global_basis.x, afuera, t)


# ---- la llave: se deja caer del techo

func _dejarse_caer(delta: float, arana: Arana) -> bool:
	var sale := AtaquesGekko.CAIDA_SALE
	var pega := sale + AtaquesGekko.CAIDA_CAE
	if t < sale:
		for i in 3:
			var cuando: float = AtaquesGekko.CAIDA[i]
			if t >= cuando and _una_vez("chasquido %d" % i):
				Sonidos.tocar(gekko, "escorpion_chasquido", 14.0, 1.0 + 0.16 * i)
			_brillo_en(gekko.modelo.punto_cabeza(Vector3(0, 1.75, 2.9)), ROJO, (t - cuando) / 0.3)
		if t < AtaquesGekko.CAIDA_FIJA:
			_blanco = arana.global_position * Vector3(1, 0, 1)
			gekko.seguir_en_el_techo(_blanco, delta * 2.2)
		elif _una_vez("fija"):  # al tercer chasquido ya no la sigue: cae ahí
			gekko.modelo.hacer("encoge", 0.06, 0.0, (sale - t) / Gekko.RAPIDEZ)
			Sonidos.tocar(gekko, "escorpion_amenaza", 4.0, 0.8)
	if t < pega:
		_peligro(t / sale)
		var fija := t >= AtaquesGekko.CAIDA_FIJA
		var cierra := smoothstep(0.2, AtaquesGekko.CAIDA_FIJA, t)
		var ancho := lerpf(SOMBRA.x, SOMBRA.y, cierra)
		if fija:
			ancho = lerpf(ancho, AtaquesGekko.CAIDA_ANCHO, smoothstep(0.0, LATE, t - AtaquesGekko.CAIDA_FIJA))
		_sombra.show()
		_sombra.global_transform = Transform3D(Basis.from_scale(Vector3(1, 1, 1) * ancho), Vector3(gekko.global_position.x, 0.04, gekko.global_position.z))
		((_sombra.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color = Color(0.75, 0.03, 0.02, 0.85) if fija else Color(0.42, 0.02, 0.02, lerpf(0.15, 0.4, cierra))
	if t < sale:
		return true
	if _una_vez("cae"):
		_sale = gekko.global_transform
		_llega = gekko.parado(gekko.global_position * Vector3(1, 0, 1), Vector3.UP, (arana.global_position - gekko.global_position) * Vector3(1, 0, 1))
		gekko.collision_layer = 0
		gekko.modelo.hacer("aire", 0.05)
	var s := clampf((t - sale) / AtaquesGekko.CAIDA_CAE, 0.0, 1.0)
	if s < 1.0:
		gekko.global_position = _sale.origin.lerp(_llega.origin, s * s)
		gekko.global_basis = Basis(_sale.basis.get_rotation_quaternion().slerp(_llega.basis.get_rotation_quaternion(), smoothstep(0.0, 0.9, s)))
		return true
	if _una_vez("llega"):
		_sombra.hide()
		gekko.global_transform = _llega
		gekko.cara = Vector3.UP
		gekko.collision_layer = Gekko.CAPA
		gekko.modelo.hacer("cae_mordiendo", 0.03)
		Sonidos.tocar(gekko, "sapo_cae", 2.0, 1.2)
		PisoRoto.golpear(gekko.get_parent(), _llega.origin, 3.4)
		get_tree().call_group("camara_accion", "sacudir", 0.28)
		var d := (arana.global_position - _llega.origin) * Vector3(1, 0, 1)
		var arriba := arana.global_position.y > 3.0
		var aviso := (pega - AtaquesGekko.CAIDA_FIJA) / Gekko.RAPIDEZ
		if not arriba and Respuesta.acierta(arana, Respuesta.Cual.SALIR, -d, d.length(), AtaquesGekko.CAIDA_ZAFA, aviso):
			_anotar("otra")
			gekko.contestada(arana, AtaquesGekko.FUERTE)
			gekko.caer_panza_arriba.call_deferred()
			return true
		if not arriba and d.length() < AtaquesGekko.CAIDA_ANCHO and arana.vida.actual > 0.0:
			var golpe := Golpe.new(AtaquesGekko.CAIDA_DANO, 2.0, gekko)
			golpe.desviable = false
			golpe.remata = true
			golpe.punto = _medio(arana)
			golpe.direccion = d.normalized() if d.length() > 0.1 else gekko.global_basis.z
			arana.vida.recibir(golpe)
			Impacto.mostrar(gekko.get_parent(), golpe)
		arana.salir_de_adentro(gekko)
	return t < pega + 0.7


func _filo(con: String) -> Array[Vector3]:
	if con == "lengua":
		return [gekko.modelo.punto_cabeza(Vector3(0, 1.05, 3.4)), _centro]
	return super(con)
