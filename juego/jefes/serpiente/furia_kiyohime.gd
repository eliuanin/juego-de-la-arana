class_name FuriaKiyohime
extends CombateKiyohime
## Los combos de la fase 2: ya sin campana que cuidar, se desliza por todo el terrario y pega con lo que tenga. La picada, el
## abrazo y cómo se anotan los golpes son los de la fase 1 (combate_kiyohime.gd).

## A cuánto de la araña se arrima para cada cosa.
const ARRIMA := 9.0
const RAPIDO := 44.0
const ACELERA := 130.0
const CINTA_GORDA := 0.35
const CABEZA_GORDA := 0.95
const CUERPO_GORDO := 0.75
## Cuánto antes y cuánto después de ella barren la cinta y la cabeza, en radianes.
const BARRE := Vector2(1.9, 1.2)

var _angulo_va := 0.0
var _por := 0.0
var _lado := 1.0
var _largo := 12.0
var _alto := 1.0
var _hacia := Vector3.BACK
var _pasa := Vector2.ZERO


func cortar() -> void:
	super()
	for k in 2:
		jefe.modelo.puntas[k] = Callable()


## Suelta no tiene cuerpo que ahorrar: va a donde haga falta, y si la tiene encima se echa para atrás.
func _acercar(a: Vector3, cerca: float, falta: float, _lejos: float, delta: float) -> void:
	var c := cuerpo()
	c.ondula = move_toward(c.ondula, 0.3, delta)
	c.acelera = ACELERA
	var meta := jefe.adentro(Vector2(a.x, a.z))
	var d := meta - c.guia
	var va := d.length() - cerca
	if va > 0.05:
		c.salir(delta, meta, minf(va / maxf(falta, 0.06), RAPIDO))
	elif va < -3.5 and cerca > 6.0:
		c.retroceder(delta, 9.0)


func _otro(g: Dictionary, delta: float, arana: Arana) -> bool:
	match g.con:
		"cinta":
			return _latiguear(g, delta, arana)
		"embestida":
			return _embestir(g, delta, arana)
		"cuerpo":
			return _pegar_de_costado(g, delta, arana)
		"barre":
			return _barrer(g, delta, arana)
		"campana_vuela":
			return _tirar_campana(g, delta, arana)
		"caida":
			return _caer_encima(g, delta, arana)
	return false


func _base() -> Vector3:
	return cuerpo().vertebras[CuerpoSerpiente.AIRE].origin


func _plano(v: Vector3) -> Vector3:
	var p := v * Vector3(1, 0, 1)
	return p.normalized() if p.length() > 0.2 else Vector3(cuerpo().rumbo.x, 0, cuerpo().rumbo.y)


## Alzada como cobra, mirándola.
func _alzada(delta: float, ella: Vector3, alto := 8.5, rapidez := 7.0) -> void:
	var c := cuerpo()
	var donde := Vector3(c.guia.x, _base().y, c.guia.y) + _plano(ella - _base()) * 3.4 + Vector3.UP * alto
	var va := 1.0 - exp(-rapidez * delta)
	_llevar(_cabeza.lerp(donde, va), _mira.slerp((ella - donde).normalized(), va), ESTIRA_PISO, delta)


## El ángulo de un golpe que barre: viene de un lado, le pasa por encima cuando dice "a", y sigue de largo.
func _barrido(falta: float, viene: float, sigue: float, lado: float) -> float:
	if falta > 0.0:
		return _por - lado * BARRE.x * (1.0 - pow(clampf(1.0 - falta / viene, 0.0, 1.0), 1.5))
	var s := clampf(-falta / sigue, 0.0, 1.0)
	return _por + lado * BARRE.y * (1.0 - (1.0 - s) * (1.0 - s))


# ---- las puntas del obi

func _latiguear(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var ella := _medio(arana)
	var cual := 0 if g.va > 0.0 else 1
	var nace := jefe.modelo.nace_punta(cual)
	var punta := jefe.modelo.puntas_en[cual]
	if falta > AtaquesKiyohime.FIJA:
		_por = atan2(ella.x - nace.x, ella.z - nace.z)
		_largo = clampf(Vector2(ella.x - nace.x, ella.z - nace.z).length() + 2.0, 6.0, 19.0)
		_alto = ella.y
	if falta > 0.25:
		_acercar(ella, 13.0, falta, 99.0, delta)
	_alzada(delta, ella, 7.5)
	_angulo_va = _barrido(falta, AtaquesKiyohime.CINTA_VIENE, AtaquesKiyohime.CINTA_SIGUE, g.va)
	if falta < AtaquesKiyohime.CINTA_VIENE + 0.35:
		var lado: float = g.va
		jefe.modelo.puntas[cual] = func(u: float) -> Vector3:
			var a := _angulo_va - lado * 0.5 * u * u  # la punta llega tarde
			var s := smoothstep(0.0, 0.55, u)
			return nace + Vector3(sin(a), 0, cos(a)) * _largo * u + Vector3.UP * ((_alto - nace.y) * s + 1.2 * sin(u * PI))
	if falta < AtaquesKiyohime.CINTA_VIENE and _una_vez("latigo %d" % _i):
		Sonidos.tocar(jefe, "corte_cargado", 4.0, 1.25 if g.va > 0.0 else 1.1)
	_avisar(g, falta, jefe.modelo.to_global(punta[-1]))
	if falta < 0.07 and falta > -0.14:
		var filo: Array[Vector3] = []
		for i in range(punta.size() / 3, punta.size()):
			filo.append(jefe.modelo.to_global(punta[i]))
		_tocar("cinta %d pega" % _i, g, filo, ARANA + CINTA_GORDA, arana)
	if falta <= -AtaquesKiyohime.CINTA_SIGUE:
		jefe.modelo.puntas[cual] = Callable()
		return false
	return true


# ---- la embestida

func _embestir(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var ella := _medio(arana)
	var c := cuerpo()
	if falta > AtaquesKiyohime.FIJA:
		_blanco = ella
		_hacia = _plano(_blanco - _base())
	if falta > AtaquesKiyohime.CORRE:  # se agacha y toma carrera, deslizándose de costado
		var d := Vector2(_blanco.x, _blanco.z) - c.guia
		c.ondula = move_toward(c.ondula, 0.5, delta)
		c.acelera = ACELERA
		if d.length() < 17.0:
			c.retroceder(delta, 10.0)
		else:
			c.salir(delta, jefe.adentro(Vector2(_blanco.x, _blanco.z) + d.orthogonal().normalized() * 6.0), 9.0)
		var va := 1.0 - exp(-7.0 * delta)
		var donde := _base() + _hacia * 7.0
		donde.y = 2.4
		_llevar(_cabeza.lerp(donde, va), _mira.slerp((_blanco - donde).normalized(), va), ESTIRA_PISO, delta)
		jefe.modelo.boca = maxf(jefe.modelo.boca, 0.35)
		if falta < AtaquesKiyohime.CORRE + 0.4 and _una_vez("sisea %d" % _i):
			Sonidos.tocar(jefe, "serpiente_sisea", 5.0, 1.0)
		return true
	if _una_vez("corre %d" % _i):
		Sonidos.tocar(jefe, "serpiente_escamas", 9.0, 1.2)
		_de = _cabeza
		var lado := 1.0 if Vector2(c.rumbo).cross(Vector2(_hacia.x, _hacia.z)) > 0.0 else -1.0
		_pasa = Vector2(_hacia.z, -_hacia.x) * lado
	jefe.modelo.boca = 1.0 if falta > -0.05 else 0.3
	var en := Vector2(_blanco.x, _blanco.z)
	if falta > 0.0:
		var rem := maxf(en.distance_to(c.guia) - 10.5, 0.0)
		c.salir(delta, jefe.adentro(en + _pasa * 3.4), minf(rem / maxf(falta, 0.03), 60.0))
		var s := smoothstep(AtaquesKiyohime.CORRE, 0.0, falta)
		var llega := _blanco - _hacia * DIENTES
		llega.y = maxf(llega.y, 1.1)
		var lleva := _base() + _hacia * 7.4
		lleva.y = lerpf(2.4, llega.y, s)
		_llevar(lleva.lerp(llega, smoothstep(0.14, 0.0, falta)), _hacia, 1.35, delta)
	else:  # sigue de largo, y el cuerpo le pasa al lado
		c.salir(delta, jefe.adentro(en + _pasa * 3.4 + Vector2(_hacia.x, _hacia.z) * 16.0), 34.0)
		var lleva := _base() + Vector3(c.rumbo.x, 0, c.rumbo.y) * 7.5
		lleva.y = 2.2
		_llevar(_cabeza.lerp(lleva, 1.0 - exp(-14.0 * delta)), _mira.slerp(Vector3(c.rumbo.x, 0, c.rumbo.y), 1.0 - exp(-10.0 * delta)), 1.35, delta)
	_avisar(g, falta, boca())
	if falta < 0.05 and falta > -0.07:
		_tocar("embiste %d" % _i, g, _filo_boca(), ARANA + BOCA + 0.2, arana)
	return falta > -AtaquesKiyohime.CORRE_SIGUE


# ---- el cuerpo, de costado

func _pegar_de_costado(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var ella := _medio(arana)
	var c := cuerpo()
	var p := Vector2(ella.x, ella.z)
	if falta > AtaquesKiyohime.COSTADO_VIENE:
		c.salir(delta, jefe.adentro(p + (c.guia - p).normalized() * 14.0 + c.rumbo * 6.0), 13.0)
	if falta > AtaquesKiyohime.FIJA:
		var cual := CuerpoSerpiente.AIRE
		for i in range(CuerpoSerpiente.AIRE, CuerpoSerpiente.CUANTAS - 12):
			var x := c.vertebras[i].origin
			var y := c.vertebras[cual].origin
			if Vector2(x.x, x.z).distance_squared_to(p) < Vector2(y.x, y.z).distance_squared_to(p):
				cual = i
		var x := c.vertebras[cual].origin
		c.latigo_en = Vector2(x.x, x.z) - c.latigo_va
		_pasa = (p - c.latigo_en).limit_length(9.0)
		if _pasa.length() < 1.5:
			_pasa = c.rumbo.orthogonal() * 1.5
	if falta > AtaquesKiyohime.COSTADO_VIENE:  # se encoge para el otro lado
		c.latigo_va = c.latigo_va.lerp(-_pasa.normalized() * 1.6 * smoothstep(0.6, 0.3, falta), 1.0 - exp(-12.0 * delta))
	elif falta > 0.0:
		if _una_vez("lomo %d" % _i):
			Sonidos.tocar(jefe, "escorpion_latigo", 5.0, 0.5)
		c.latigo_va = (-_pasa.normalized() * 1.6).lerp(_pasa, pow(1.0 - falta / AtaquesKiyohime.COSTADO_VIENE, 1.5))
	else:
		c.latigo_va = _pasa + _pasa.normalized() * 2.5 * sin(clampf(-falta / 0.3, 0.0, 1.0) * PI * 0.5)
	_alzada(delta, ella, 6.5, 5.0)
	_avisar(g, falta, jefe.to_global(Vector3(c.latigo_en.x + c.latigo_va.x, 2.4, c.latigo_en.y + c.latigo_va.y)))
	if falta < 0.06 and falta > -0.13:
		var filo: Array[Vector3] = []
		for i in range(CuerpoSerpiente.AIRE, CuerpoSerpiente.CUANTAS):
			filo.append(jefe.to_global(c.vertebras[i].origin))
		_tocar("lomo %d pega" % _i, g, filo, ARANA + CUERPO_GORDO, arana)
	return falta > -0.3


# ---- la cabeza, a ras y de un lado al otro

func _barrer(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var ella := _medio(arana)
	var base := _base()
	const VIENE := 0.34
	if falta > AtaquesKiyohime.FIJA:
		_por = atan2(ella.x - base.x, ella.z - base.z)
		_largo = clampf(Vector2(ella.x - base.x, ella.z - base.z).length() - 0.8, 7.0, 11.5)
		_alto = clampf(ella.y, 1.15, 12.0)
	if falta > VIENE:
		_acercar(ella, ARRIMA, falta - VIENE, 99.0, delta)
	var a := _barrido(falta, VIENE, 0.3, g.va)
	var hacia := Vector3(sin(a), 0, cos(a))
	var donde := base + hacia * _largo
	donde.y = _alto
	var va_lado: float = g.va
	var mira := (hacia + Vector3(cos(a), 0, -sin(a)) * va_lado * 0.8).normalized()
	if falta > VIENE:
		var va := 1.0 - exp(-9.0 * delta)
		donde = _cabeza.lerp(donde, va)
		mira = _mira.slerp(mira, va)
	elif _una_vez("barre %d" % _i):
		Sonidos.tocar(jefe, "serpiente_muerde", 3.0, 0.7)
	_llevar(donde, mira, 1.3, delta)
	jefe.modelo.boca = maxf(jefe.modelo.boca, 0.5)
	_avisar(g, falta, boca())
	if falta < 0.06 and falta > -0.12:
		var c := cuerpo()
		var filo: Array[Vector3] = [jefe.to_global(c.vertebras[4].origin), jefe.to_global(c.vertebras[1].origin), jefe.to_global(c.cabeza.origin), boca()]
		_tocar("barre %d pega" % _i, g, filo, ARANA + CABEZA_GORDA, arana)
	return falta > -0.3


# ---- la campana

## Las dos cintas la agarran de donde quedó, la revolean y se la tiran.
func _tirar_campana(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var ella := _medio(arana)
	var sale: float = g.a - AtaquesKiyohime.CAMPANA_VUELA
	if t < sale:
		var s := (t - _ini) / (sale - _ini)
		var asa := jefe.campana.position + Vector3.UP * 7.6
		for k in 2:
			var nace := jefe.modelo.nace_punta(k)
			jefe.modelo.puntas[k] = func(u: float) -> Vector3:
				return nace.lerp(asa, u * smoothstep(0.0, 0.35, s)) + Vector3.DOWN * 3.0 * sin(u * PI) * smoothstep(0.7, 0.2, s)
		if s > 0.35 and _una_vez("agarra"):
			Sonidos.tocar(jefe, "tela_pega", 6.0, 0.6)
		if s > 0.4:
			jefe.campana.position.y = 2.2 * smoothstep(0.4, 0.95, s)
			jefe.campana.rotation.z = 0.25 * sin(t * 22.0) * smoothstep(0.4, 0.9, s)
		_alzada(delta, ella if s < 0.15 or s > 0.7 else asa, 8.0)
	else:
		if _una_vez("vuela"):
			for k in 2:
				jefe.modelo.puntas[k] = Callable()
			Sonidos.tocar(jefe, "serpiente_campana", 0.0, 1.3)
			Sonidos.tocar(jefe, "corte_cargado", 4.0, 0.6)
			jefe.lanzar_campana(ella - Vector3.UP * 3.0, falta, 3.5)
		_alzada(delta, ella)
	_avisar(g, falta, jefe.campana.global_position + Vector3.UP * 3.0)
	if falta <= 0.0 and _una_vez("campanazo"):
		get_tree().call_group("camara_accion", "sacudir", 0.22)
		var medio := jefe.campana.position + Vector3.UP * 3.0
		if medio.distance_to(ella) < AtaquesKiyohime.CAMPANA_TOCA and arana.vida.actual > 0.0:
			var golpe := _dar(g, arana, arana.global_position + Vector3.UP, _plano(ella - _base()))
			if golpe.resultado == Golpe.Resultado.DESVIADO:
				jefe.volver_campana()
				return true
		jefe.apoyar_campana()
	return falta > 0.0


# ---- la caída

func _caer_encima(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var ella := _medio(arana)
	var base := _base()
	if falta > AtaquesKiyohime.CAIDA_FIJA:
		_hacia = _plano(ella - base)
		if falta > 0.6:
			_acercar(ella, 9.0, falta - 0.6, 99.0, delta)
		_largo = clampf((ella - base).length() + 1.5, 11.0, 17.0)
	jefe.modelo.peligro = maxf(jefe.modelo.peligro, smoothstep(0.0, 0.5, t - _ini)) if falta > -0.1 else jefe.modelo.peligro
	jefe.modelo.boca = 1.0 if falta > 0.0 else 0.2
	if falta > AtaquesKiyohime.CAIDA_DURA:
		var va := 1.0 - exp(-5.5 * delta)
		var donde := base + Vector3.UP * (minf(AtaquesKiyohime.CAIDA_ALTO, Terrario.INTERIOR.end.y - 2.6) - base.y) - _hacia * 1.5
		_llevar(_cabeza.lerp(donde, va), _mira.slerp((ella - donde).normalized(), va), ESTIRA_TECHO, delta)
		if _una_vez("se alza"):
			Sonidos.tocar(jefe, "serpiente_sisea", 8.0, 0.7)
	else:
		if _una_vez("se deja caer"):
			_de = _cabeza - base
			Sonidos.tocar(jefe, "corte_cargado", 5.0, 0.5)
		var s := clampf(1.0 - falta / AtaquesKiyohime.CAIDA_DURA, 0.0, 1.0)
		s = s * s
		var a := s * PI * 0.5
		var donde := base + (Vector3.UP * cos(a) + _hacia * sin(a)) * lerpf(_de.length(), _largo, s)
		donde.y = maxf(donde.y, 1.05)
		_llevar(donde, (_hacia + Vector3.DOWN * sin(a * 2.0) * 0.8).normalized(), ESTIRA_TECHO, delta)
	_avisar(g, falta, boca())
	if falta <= 0.0 and _una_vez("aplasta"):
		Sonidos.tocar(jefe, "sapo_cae", 4.0, 0.8)
		get_tree().call_group("camara_accion", "sacudir", 0.4)
		for k in 3:
			PisoRoto.golpear(jefe.get_parent(), jefe.to_global((base + _hacia * _largo * (0.35 + 0.35 * k)) * Vector3(1, 0, 1)), 2.6)
		var hasta := base + _hacia * (_largo + 3.0)
		var p := Geometry3D.get_closest_point_to_segment(ella * Vector3(1, 0, 1), base * Vector3(1, 0, 1), hasta * Vector3(1, 0, 1))
		var lejos := (ella * Vector3(1, 0, 1)).distance_to(p)
		if lejos < AtaquesKiyohime.CAIDA_ANCHO and ella.y < 4.0:
			_dar(g, arana, arana.global_position + Vector3.UP, Vector3.DOWN)
			arana.salir_de_adentro.call_deferred(jefe)
		elif Respuesta.acierta(arana, Respuesta.Cual.COSTADO, -_hacia, lejos, AtaquesKiyohime.CAIDA_ANCHO + 1.5):
			jefe.contestada(arana, g.postura)
	return falta > -0.2
