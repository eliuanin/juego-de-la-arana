class_name CombateKiyohime
extends Node3D
## Los combos de Kiyohime en la fase 1: qué hace en cada momento y cuándo pega. Cuál toca lo elige kiyohime.gd, y los números
## están en ataques_kiyohime.gd. Trabaja en los ejes de ella, que no se mueve ni gira: lo que va y viene es el cuerpo.

const Destello := preload("res://jefes/escorpion/destello.gd")
const CREMA := Color("fff3cf")
const ROJO := Color(1.0, 0.16, 0.12)
const AVISA := 0.34
const AVISA_ROJO := 0.55
## Qué tan gorda es la araña para que la toquen, y lo que le pega.
const ARANA := 0.8
const BOCA := 0.95
const COLA := 0.45
## La cola: cuánto antes y cuánto después de ella barre, en radianes.
const COLA_ANTES := 1.7
const COLA_DESPUES := 1.1
## Cómo se arma para morder: cuánto se echa para atrás y cuánto se levanta, en una corta y en una larga.
const ATRAS := Vector2(4.6, 6.4)
const SUBE := Vector2(3.4, 4.8)
## De la cabeza al lugar donde cierran los dientes.
const DIENTES := 2.7
## A cuánto de ella saca el cuerpo para morderla: en el piso, y colgada.
const CERCA := 10.2
const CERCA_COLGADA := 4.0
const COLGADA := 4.5
## Lo más cerca del cuerpo que echa la cabeza para atrás: más, el cuello se quiebra. Y a ras del piso, cuánto se echa.
const CUELLO_JUNTO := 7.0
const ATRAS_RAS := 3.4
const SALE_TOPE := 50.0
const ESTIRA_PISO := 1.12
const ESTIRA_TECHO := 1.85
## Al desviarle un mordisco la cabeza salta para atrás.
const REBOTE := 2.2
## Cuánto baja de más cuando le erra: el piso la frena.
const PISO_HUNDE := 1.6

var jefe: Kiyohime
var nombre := ""
var t := 0.0
## La esquivó soltándose del techo justo a tiempo: queda más rato estirada.
var de_largo := false

var _combo := {}
var _i := 0
var _ini := 0.0                    # cuándo empezó este golpe
var _hecho := {}
var _pega := {}                    # el golpe que está entrando ahora
var _cabeza := Vector3.ZERO        # dónde lleva la cabeza y hacia dónde mira
var _mira := Vector3.BACK
var _de := Vector3.ZERO            # de dónde salió este golpe
var _de_mira := Vector3.BACK
var _blanco := Vector3.ZERO
var _antes: Array[Vector3] = []
var _colgaba := false
var _rebota := 0.0
var _cola_de := 0.0                # el ángulo de la cola: de dónde sale, por dónde está ella, y a dónde va
var _cola_por := 0.0
var _cola_a := 0.0
var _cola_largo := 12.0
var _cola_alto := 0.0
var _cola := 0.0
var _cola_iba := 0.0
var _cola_lado := 1.0
var _cola_vista := -1
var _cola_nace := Vector3.LEFT * 4.6
var _cola_puntos := PackedVector3Array()
var _cola_metros := PackedFloat32Array()
var _centro := Vector2.INF         # el anillo
var _rapidez := 0.0
var _agarro := false
var _brillo := Destello.new()


func _init(de: Kiyohime) -> void:
	jefe = de
	add_child(_brillo)


func empezar(cual: String, combo: Dictionary) -> void:
	nombre = cual
	_combo = combo
	t = 0.0
	_i = 0
	_ini = 0.0
	de_largo = false
	_agarro = false
	_hecho.clear()
	_cabeza = cuerpo().cabeza_en
	_mira = cuerpo().cabeza_mira
	cuerpo().rapidez_cuello = 95.0
	cuerpo().cola = _donde_cola
	_arrancar()


## Está cerrándole el anillo alrededor, o ya la tiene.
func abrazando() -> bool:
	return _combo and _i < _combo.golpes.size() and _combo.golpes[_i].con == "abrazo"


## Deja todo quieto, haya terminado o no.
func cortar() -> void:
	nombre = ""
	_brillo.hide()
	_centro = Vector2.INF
	jefe.modelo.quietud = 0.0
	jefe.modelo.temblor = 0.0
	if _agarro:
		_agarro = false
		_soltarla(get_tree().get_first_node_in_group("aranas") as Arana)


## Un paso, con el combo empezado. Devuelve si sigue.
func pasar(delta: float, arana: Arana) -> bool:
	t += delta
	_brillo.hide()
	jefe.modelo.peligro = move_toward(jefe.modelo.peligro, 0.0, delta * 3.0)
	jefe.modelo.boca = move_toward(jefe.modelo.boca, 0.0, delta * 5.0)
	_rebota = move_toward(_rebota, 0.0, delta * 6.0)
	var g: Dictionary = _combo.golpes[_i]
	var sigue := true
	match g.con:
		"boca":
			sigue = _morder(g, delta, arana)
		"cola":
			sigue = _colear(g, delta, arana)
		"campana":
			sigue = _tocar_campana(g, delta, arana)
		"piedra":
			sigue = _apedrear(g, delta, arana)
		"abrazo":
			sigue = _abrazar(g, delta, arana)
		_:
			sigue = _otro(g, delta, arana)
	cuerpo().cola_peso = move_toward(cuerpo().cola_peso, 1.0 if g.con in ["cola", "piedra"] else 0.0, delta * 5.0)
	if nombre and not sigue:
		_i += 1
		if _i >= _combo.golpes.size():
			return false
		_arrancar()
	return nombre != ""


## Los golpes de la fase 2 (furia_kiyohime.gd).
func _otro(_g: Dictionary, _delta: float, _arana: Arana) -> bool:
	return false


func cuerpo() -> CuerpoSerpiente:
	return jefe.modelo.cuerpo


func _arrancar() -> void:
	_ini = t
	_de = _cabeza
	_de_mira = _mira
	_antes.clear()
	_pega = {}


func _medio(arana: Arana) -> Vector3:
	return jefe.to_local(arana.global_position + arana.global_basis.y * 0.95)


## Pone la cabeza. El cuello se estira solo lo que haga falta, hasta "tope".
func _llevar(donde: Vector3, mira: Vector3, tope: float, delta: float) -> void:
	var cabe := jefe.adentro(Vector2(donde.x, donde.z), 1.4)  # que no salga por el vidrio
	donde = Vector3(cabe.x, donde.y, cabe.y)
	_cabeza = donde
	_mira = mira.normalized()
	jefe.modelo.lleva = donde - _mira * REBOTE * _rebota + Vector3.UP * 0.8 * _rebota
	jefe.modelo.lleva_mira = _mira
	var hace_falta := donde.distance_to(cuerpo().vertebras[CuerpoSerpiente.AIRE].origin) / ((CuerpoSerpiente.CUELLO - CuerpoSerpiente.CABEZA) * 0.93)
	cuerpo().estira = lerpf(cuerpo().estira, clampf(hace_falta, 1.0, tope), 1.0 - exp(-22.0 * delta))


## Saca cuerpo de la rosca hasta que le quede a tiro, y llega en ese tiempo.
func _acercar(a: Vector3, cerca: float, falta: float, lejos: float, delta: float) -> void:
	var c := cuerpo()
	var meta := jefe.adentro(Vector2(a.x, a.z))
	var d := meta - c.guia
	var va := minf(d.length() - cerca, lejos - c.afuera())
	if va > 0.05:
		c.salir(delta, meta, minf(va / maxf(falta, 0.06), SALE_TOPE))
	elif d.dot(c.rumbo) < -1.0 and c.afuera() > 0.0:  # le quedó atrás
		c.volver(delta, 24.0)


# ---- la mordida

func _morder(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var fuerte: bool = g.get("fuerte", false)
	if falta > AtaquesKiyohime.FIJA:
		_blanco = _medio(arana)
		_colgaba = arana.pegada
	var tope := ESTIRA_TECHO if _blanco.y > COLGADA else ESTIRA_PISO
	if falta > AtaquesKiyohime.LANZA:
		var prepara: float = g.a - _ini - AtaquesKiyohime.LANZA
		var s := clampf((t - _ini) / maxf(prepara, 0.01), 0.0, 1.0)
		if s > 0.25:
			_acercar(_blanco, CERCA_COLGADA if _blanco.y > COLGADA else CERCA, falta - AtaquesKiyohime.LANZA, g.lejos, delta)
		var base := cuerpo().vertebras[CuerpoSerpiente.AIRE].origin
		var hacia := (_blanco - base) * Vector3(1, 0, 1)
		hacia = hacia.normalized() if hacia.length() > 0.5 else Vector3(_mira.x, 0, _mira.z).normalized()
		var alto := 1.0 if _blanco.y < COLGADA else -1.0
		var arma := _blanco - hacia * (ATRAS.y if fuerte else ATRAS.x) + Vector3.UP * alto * (SUBE.y if fuerte else SUBE.x)
		if g.get("ras", false) and alto > 0.0:
			arma = _blanco - hacia * ATRAS_RAS
			arma.y = 1.5
		arma -= hacia * 1.1 * smoothstep(0.25, 0.0, falta - AtaquesKiyohime.LANZA)  # toma envión
		arma.y = maxf(arma.y, 1.3)
		var junto := Vector2(arma.x - base.x, arma.z - base.z).length()
		if arma.distance_to(base) < CUELLO_JUNTO:
			arma.y = base.y + sqrt(maxf(CUELLO_JUNTO * CUELLO_JUNTO - junto * junto, 0.0))
		var va := smoothstep(0.0, 0.8, s)
		_llevar(_de.lerp(arma, va), _de_mira.slerp((_blanco - arma).normalized(), va), tope, delta)
		jefe.modelo.quietud = 1.0
		jefe.modelo.temblor = 1.0 if nombre == "paciencia" else 0.0
		jefe.modelo.boca = maxf(jefe.modelo.boca, smoothstep(0.55, 0.12, falta) if nombre != "paciencia" else 0.55)
		if fuerte and falta < 0.8 and _una_vez("sisea %d" % _i):
			Sonidos.tocar(jefe, "serpiente_sisea", 3.0, 1.15)
		_avisar(g, falta, boca())
		return true
	jefe.modelo.quietud = 0.0
	jefe.modelo.temblor = 0.0
	if _una_vez("lanza %d" % _i):
		_de = _cabeza
		Sonidos.tocar(jefe, "serpiente_muerde", 3.0 if fuerte else 0.0, 0.85 if fuerte else 1.0)
	var mira := (_blanco - _de).normalized()
	var llega := _blanco - mira * DIENTES
	llega.y = maxf(llega.y, 1.0)
	var s := pow(clampf(1.0 - falta / AtaquesKiyohime.LANZA, 0.0, 1.0), 1.5)
	jefe.modelo.boca = 1.0 if falta > 0.0 else 0.25
	var al_piso := falta <= 0.0 and _blanco.y < 3.0 and _rebota <= 0.0
	if al_piso and not _hecho.has("muerde %d" % _i):  # no la agarró: muerde el piso, y ahí se queda clavada
		llega.y -= PISO_HUNDE * smoothstep(0.0, -0.06, falta)
		jefe.modelo.boca = 0.55
	_llevar(_de.lerp(llega, s), mira, tope, delta)
	_avisar(g, falta, boca())
	if falta < 0.05 and falta > -0.07:
		_tocar("muerde %d" % _i, g, _filo_boca(), ARANA + BOCA, arana)
	if falta <= 0.0 and _una_vez("clava %d" % _i):
		if _colgaba and not arana.pegada and not _hecho.has("muerde %d" % _i):
			de_largo = true
		if _blanco.y < 3.0 and _rebota <= 0.0:
			get_tree().call_group("camara_accion", "sacudir", 0.16 if fuerte else 0.08)
			PisoRoto.golpear(jefe.get_parent(), jefe.to_global(_blanco * Vector3(1, 0, 1)), 2.4 if fuerte else 1.3)
	return falta > -AtaquesKiyohime.QUEDA


## La punta de la boca, en el mundo.
func boca() -> Vector3:
	return jefe.boca()


func _filo_boca() -> Array[Vector3]:
	var c := cuerpo().cabeza
	return [jefe.to_global(c.origin + c.basis.z * 0.6), jefe.to_global(c.origin + c.basis.z * 3.3)]


# ---- la cola

## El ángulo de alguien alrededor de la campana. 0 es la derecha y PI/2 adelante.
func _angulo(p: Vector3) -> float:
	var a := atan2(p.z, p.x)
	return a if a > -PI / 2 else a + TAU  # atrás está la pared


func _colear(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var ella := _medio(arana)
	if _una_vez("cola %d" % _i):
		if g.va > 0.0:  # la primera viene del lado contrario a donde está
			_cola_lado = 1.0 if _angulo(ella) > PI / 2 else -1.0
		if cuerpo().cola_peso <= 0.0:
			_tomar_cola()
		_cola_iba = _cola
	if falta > AtaquesKiyohime.FIJA:
		_cola_por = clampf(_angulo(ella), -0.25, PI + 0.25)
		_cola_largo = lerpf(_cola_largo, clampf(Vector2(ella.x, ella.z).length() + 2.2, 9.0, 19.0), 1.0 - exp(-8.0 * delta))
	_cola_de = clampf(_cola_por - COLA_ANTES * _cola_lado * g.va, -0.35, PI + 0.35)
	_cola_a = clampf(_cola_por + COLA_DESPUES * _cola_lado * g.va, -0.35, PI + 0.35)
	_cola_alto = move_toward(_cola_alto, 0.0, delta * 8.0)
	var viene := AtaquesKiyohime.COLA_VIENE
	if falta > viene:
		_cola = lerp_angle(_cola_iba, _cola_de, smoothstep(_ini, g.a - viene, t))
	elif falta > 0.0:
		_cola = lerpf(_cola_de, _cola_por, pow(1.0 - falta / viene, 1.6))
		if _una_vez("silba %d" % _i):
			Sonidos.tocar(jefe, "escorpion_latigo", 4.0, 0.6)
			Sonidos.tocar(jefe, "serpiente_escamas", 4.0, 1.2)
	else:
		var s := clampf(-falta / AtaquesKiyohime.COLA_SIGUE, 0.0, 1.0)
		_cola = lerpf(_cola_por, _cola_a, 1.0 - (1.0 - s) * (1.0 - s))
	_descansar_cabeza(delta)
	_avisar(g, falta, punta_cola())
	if falta < 0.06 and falta > -0.14:
		var filo: Array[Vector3] = []
		for i in range(CuerpoSerpiente.CUANTAS - CuerpoSerpiente.COLA + 3, CuerpoSerpiente.CUANTAS):
			filo.append(jefe.to_global(cuerpo().vertebras[i].origin))
		_tocar("cola %d pega" % _i, g, filo, ARANA + COLA, arana)
	return falta > -AtaquesKiyohime.COLA_SIGUE


## Por dónde va la cola: sale de donde quedó el final de la rosca, la rodea por afuera y se abre hasta su largo.
func _curva_cola(u: float) -> Vector3:
	var sale := _cola_nace
	var a := lerpf(PI / 2 + wrapf(atan2(sale.z, sale.x) - PI / 2, -PI, PI), _cola, smoothstep(0.0, 1.0, u * 1.1))
	a -= 2.6 * u * pow(1.0 - u, 3.0)  # arranca para donde ya iba, y después dobla
	var r := lerpf(Vector2(sale.x, sale.z).length(), _cola_largo, pow(u, 1.35))
	return Vector3(cos(a) * r, lerpf(sale.y, 0.35, smoothstep(0.0, 0.4, u)) + _cola_alto * u * u, sin(a) * r)


## Lo mismo, con los puntos repartidos parejo: si no, la piel se estira toda en un lugar.
func _donde_cola(u: float) -> Vector3:
	const PASOS := 32
	var ahora := Engine.get_physics_frames()
	if _cola_vista != ahora:
		_cola_vista = ahora
		_cola_nace = cuerpo().vertebras[CuerpoSerpiente.CUANTAS - CuerpoSerpiente.COLA - 1].origin
		_cola_puntos.clear()
		_cola_metros.clear()
		for i in PASOS + 1:
			_cola_puntos.append(_curva_cola(float(i) / PASOS))
			_cola_metros.append(_cola_metros[-1] + _cola_puntos[i].distance_to(_cola_puntos[i - 1]) if i else 0.0)
	var busca := u * _cola_metros[-1]
	var k := clampi(_cola_metros.bsearch(busca), 1, PASOS)
	return _cola_puntos[k - 1].lerp(_cola_puntos[k], inverse_lerp(_cola_metros[k - 1], _cola_metros[k], busca))


## La agarra de donde está.
func _tomar_cola() -> void:
	var punta := cuerpo().vertebras[-1].origin
	_cola = _angulo(punta)
	_cola_por = _cola
	_cola_largo = maxf(Vector2(punta.x, punta.z).length(), 6.0)
	_cola_alto = 0.0


func punta_cola() -> Vector3:
	return jefe.to_global(cuerpo().vertebras[-1].origin)


## Mientras trabaja la cola la cabeza se queda en alto, sin dignarse a mirar.
func _descansar_cabeza(delta: float) -> void:
	var va := 1.0 - exp(-4.0 * delta)
	var base := cuerpo().vertebras[CuerpoSerpiente.AIRE].origin
	var frente := Vector3(_mira.x, 0.12, _mira.z).normalized()
	_llevar(_cabeza.lerp(base + frente * 3.5 + Vector3.UP * 6.0, va), _mira.slerp(frente, va), ESTIRA_PISO, delta)


# ---- la campana

func _tocar_campana(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var arriba := Vector3(0, 11.9, 0.9)
	var abajo := Vector3(0, 9.6, 1.1)
	var mira := Vector3(0, -0.72, 0.69)
	if cuerpo().afuera() > 0.0:
		cuerpo().volver(delta, 22.0)
	if falta > 0.12:
		var va := smoothstep(0.0, 0.75, (t - _ini) / maxf(g.a - 0.12 - _ini, 0.01))
		_llevar(_de.lerp(arriba, va), _de_mira.slerp(mira, va), 1.3, delta)
	else:
		_llevar(arriba.lerp(abajo, clampf(1.0 - falta / 0.12, 0.0, 1.0)), mira, 1.3, delta)
	jefe.modelo.quietud = 1.0
	_avisar(g, falta, jefe.to_global(Vector3(0, 6.5, 2.2)))
	if falta <= 0.0 and _una_vez("campana %d" % _i):
		Sonidos.tocar(jefe, "serpiente_campana", 2.0)
		jefe.sonar_campana()
		OndaCalor.largar(jefe.get_parent(), jefe.to_global(Vector3(0, 3.0, 0)), AtaquesKiyohime.CALOR)
		get_tree().call_group("camara_accion", "sacudir", 0.2)
		var ella := _medio(arana)
		if (ella - Vector3(0, 3.0, 0)).length() < AtaquesKiyohime.CALOR + 0.4:
			var hacia := (ella * Vector3(1, 0, 1)).normalized()
			var golpe := _dar(g, arana, arana.global_position + Vector3.UP, hacia)
			if golpe.resultado != Golpe.Resultado.DESVIADO and golpe.resultado != Golpe.Resultado.IGNORADO:
				arana.velocity += hacia * AtaquesKiyohime.CALOR_EMPUJA
	return falta > -0.15


# ---- la piedra

func _apedrear(g: Dictionary, delta: float, arana: Arana) -> bool:
	if cuerpo().cola_peso <= 0.0:
		_tomar_cola()
	var falta: float = g.a - t
	var sale: float = g.a - AtaquesKiyohime.PIEDRA_VUELA
	const ESCARBA := 1.15
	_cola_largo = move_toward(_cola_largo, 11.0, delta * 20.0)
	if t < sale:
		var s := clampf((t - _ini) / (sale - _ini), 0.0, 1.0)
		var cava := smoothstep(0.35, 0.5, s)
		_cola = lerp_angle(_cola, ESCARBA + 0.10 * sin(t * 34.0) * cava, 1.0 - exp(-9.0 * delta))
		_cola_alto = move_toward(_cola_alto, 1.6 * smoothstep(0.75, 1.0, s), delta * 12.0)
		if s > 0.4 and _una_vez("cava %d" % _i):
			Sonidos.tocar(jefe, "escorpion_escarba", 6.0, 0.7)
			PisoRoto.golpear(jefe.get_parent(), punta_cola() * Vector3(1, 0, 1), 1.6)
	else:
		if _una_vez("tira %d" % _i):
			Sonidos.tocar(jefe, "corte_cargado", 3.0, 0.7)
			PiedraKiyohime.tirar(jefe, punta_cola() + Vector3.UP, arana.global_position + arana.global_basis.y * 0.95, falta, g.dano)
		var s := clampf((t - sale) / 0.16, 0.0, 1.0)
		_cola = lerpf(ESCARBA, clampf(_angulo(_medio(arana)), 0.4, PI - 0.4), s)
		_cola_alto = move_toward(_cola_alto, 6.5 if t < sale + 0.22 else 0.0, delta * 30.0)
	_descansar_cabeza(delta)
	_avisar(g, falta + AtaquesKiyohime.PIEDRA_VUELA - 0.2, punta_cola())
	return falta > 0.0


# ---- el abrazo

func _abrazar(g: Dictionary, delta: float, arana: Arana) -> bool:
	var falta: float = g.a - t
	var c := cuerpo()
	var ella := _medio(arana)
	if _una_vez("rodea"):
		_centro = jefe.para_anillo(Vector2(ella.x, ella.z))
		_rapidez = (c.guia.distance_to(_centro) + TAU * AtaquesKiyohime.ANILLO * 1.2) / (falta - AtaquesKiyohime.ANILLO_FIJO)
		Sonidos.tocar(jefe, "serpiente_escamas", 8.0, 0.9)
		Sonidos.tocar(jefe, "serpiente_sisea", 5.0, 0.7)
	jefe.modelo.peligro = maxf(jefe.modelo.peligro, smoothstep(0.0, 0.5, t - _ini)) if falta > -0.1 else jefe.modelo.peligro
	if falta > AtaquesKiyohime.ANILLO_FIJO:
		var va := jefe.para_anillo(Vector2(ella.x, ella.z)) - _centro
		va = va.limit_length(AtaquesKiyohime.ANILLO_SIGUE * delta)
		_centro += va
		if c.guia.distance_to(_centro) < AtaquesKiyohime.ANILLO + 3.0:
			c.correr(TAU * AtaquesKiyohime.ANILLO, va)
		c.rodear(delta, _centro, AtaquesKiyohime.ANILLO, _rapidez)
	elif falta > 0.0:
		c.rodear(delta, _centro, AtaquesKiyohime.ANILLO, _rapidez * 0.35)
		if _una_vez("cierra"):
			Sonidos.tocar(jefe, "chispazo", 10.0, 0.5)
	c.anillo = _centro
	if falta < 0.14:
		c.aprieta = lerpf(1.0, 0.44, smoothstep(0.14, 0.0, falta))
	var medio := Vector3(_centro.x, 0, _centro.y)
	var afuera := Vector3(c.guia.x, 0, c.guia.y) - medio
	afuera = afuera.normalized()
	var va_cabeza := 1.0 - exp(-7.0 * delta)
	var donde := medio + afuera * 2.5 + Vector3.UP * (8.0 if falta > 0.0 else 6.6)
	_llevar(_cabeza.lerp(donde, va_cabeza), _mira.slerp((medio + Vector3.UP - donde).normalized(), va_cabeza), 1.3, delta)
	_avisar(g, falta, boca())
	if falta <= 0.0 and _una_vez("abraza"):
		_cerrar_abrazo(g, arana, ella)
	if _agarro:
		if -falta < AtaquesKiyohime.APRIETA:
			arana.llevar(jefe.to_global(medio + Vector3(0.10 * sin(t * 50.0), 0.9 + 0.15 * sin(t * 9.0), 0)))
		else:
			_agarro = false
			_soltarla(arana)
	return -falta < (AtaquesKiyohime.APRIETA + 0.15 if _hecho.has("la agarro") else 0.3)


func _cerrar_abrazo(g: Dictionary, arana: Arana, ella: Vector3) -> void:
	Sonidos.tocar(jefe, "sapo_aplasta", 2.0, 1.1)
	get_tree().call_group("camara_accion", "sacudir", 0.28)
	var lejos := Vector2(ella.x, ella.z).distance_to(_centro)
	if lejos < AtaquesKiyohime.AGARRA and ella.y < 4.5 and not arana.agarrada:
		var golpe := _dar(g, arana, arana.global_position + Vector3.UP, Vector3.UP)
		if golpe.resultado != Golpe.Resultado.IGNORADO and arana.vida.actual > 0.0:
			_agarro = true
			_hecho["la agarro"] = true
			arana.agarrar()
	elif arana.vida.actual > 0.0 and arana.salto.desde_dash() < 0.55 and lejos < AtaquesKiyohime.AGARRA + 6.0:
		jefe.contestada(arana, g.postura)


## La tira para el lado que tiene más lugar.
func _soltarla(arana: Arana) -> void:
	if not arana or not arana.agarrada:
		return
	var d := (jefe.global_position + Vector3(0, 0, 14.0) - arana.global_position) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 2.0 else Vector3.RIGHT
	arana.llevar(arana.global_position + Vector3.UP * 1.6)
	arana.lanzar(d * 13.0 + Vector3.UP * 9.0, jefe)
	Sonidos.tocar(jefe, "dash", 4.0, 0.6)


# ---- pegar

## Cada golpe toca una sola vez.
func _tocar(cual: String, g: Dictionary, filo: Array[Vector3], gordo: float, arana: Arana) -> void:
	if _hecho.has(cual) or arana.vida.actual <= 0.0:
		return
	var medio := arana.global_position + arana.global_basis.y * 0.95
	var punto := Vector3.INF
	var pasos := 4 if _antes.size() == filo.size() else 1
	for k in pasos:  # de donde estaba a donde está
		var s := float(k + 1) / pasos
		for i in filo.size() - 1:
			var a := _antes[i].lerp(filo[i], s) if pasos > 1 else filo[i]
			var b := _antes[i + 1].lerp(filo[i + 1], s) if pasos > 1 else filo[i + 1]
			var p := Geometry3D.get_closest_point_to_segment(medio, a, b)
			if p.distance_to(medio) < gordo and not punto.is_finite():
				punto = p
	var va := filo[-1] - (_antes[-1] if _antes else jefe.global_position)
	_antes = filo.duplicate()
	if punto.is_finite():
		_hecho[cual] = true
		_dar(g, arana, punto.lerp(medio, 0.5), va.normalized())


func _dar(g: Dictionary, arana: Arana, punto: Vector3, direccion: Vector3) -> Golpe:
	var golpe := Golpe.new(g.dano, clampf(g.dano / 12.0, 0.7, 2.2), jefe)
	golpe.desviable = not g.get("rojo", false)
	golpe.remata = true
	golpe.punto = punto
	golpe.direccion = direccion
	_pega = g
	arana.vida.recibir(golpe)
	Impacto.mostrar(jefe.get_parent(), golpe)
	_pega = {}
	return golpe


## Lo llama kiyohime.gd cuando la araña lo desvió. Devuelve el golpe.
func anotar_desvio() -> Dictionary:
	if _pega and _pega.con in ["boca", "embestida"]:
		_rebota = 1.0
	return _pega


# ---- avisar

func _avisar(g: Dictionary, falta: float, donde: Vector3) -> void:
	var rojo: bool = g.get("rojo", false)
	var antes := AVISA_ROJO if rojo else AVISA
	if falta > 0.0 and falta < antes:
		if rojo and _una_vez("rojo %d" % _i):
			Sonidos.tocar(jefe, "chispazo", 10.0, 0.5)
		_brillo.mostrar(donde, ROJO if rojo else CREMA, 1.0 - falta / antes)


func _una_vez(que: String) -> bool:
	if _hecho.has(que):
		return false
	_hecho[que] = true
	return true
