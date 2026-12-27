class_name Kiyohime
extends CharacterBody3D
## Kiyohime, la serpiente enroscada sobre su campana. En la fase 1 no deja el tesoro: es de esos jefes gigantes que pelean desde un
## lugar, y lo que va y viene es la cabeza, la cola y el cuerpo que se desenrolla para llegar más lejos.
##
## Pelea en combos fijos, que se aprenden, y elige según dónde está la araña: a media distancia la muerde con desprecio; a un
## costado la barre con la cola; pegada a la campana la echa a campanazos; si se queda lejos le tira piedras; y si le
## pegaron mucho pierde la paciencia. Al terminar un combo la cabeza queda en el piso: ese es el turno de la araña. En el
## cuerpo la hoja pica. Los combos van apareciendo de a poco.
## Los movimientos están en combate_kiyohime.gd y los números en ataques_kiyohime.gd.

signal se_presento

const CAPA := 8
## La presentación: duerme con la cabeza sobre la campana, la levanta, y sisea.
const SALUDO := 2.6
const DESPIERTA := 0.7
## Cuánto espera entre un combo y otro, al principio y cuando le queda poca vida.
const ESPERA := Vector2(1.15, 0.6)
## Las distancias, desde la campana: pegada, a un costado (radianes desde el frente, y hasta dónde llega la cola), y lejos.
const PEGADA := 9.0
const COSTADO := 0.85
const COSTADO_LEJOS := 17.0
const LEJOS := 22.0
const LEJOS_RATO := 1.4
## Desde qué parte de la vida suma combos: la leyenda, y perder la paciencia. Y cuándo puede encadenar dos.
const APRENDE := 0.88
const SE_CANSA := 0.80
const ENCADENA := 0.65
const ENCADENA_CADA := 0.4
## Cuánta vida le tienen que sacar para que pierda la paciencia.
const PACIENCIA := 130.0
## Lo que entra de un corte en el cuerpo, y a cuánto de la cabeza cuenta como la cabeza.
const CUERPO_DANO := 0.08
const CERCA_CABEZA := 3.0
## Cuánto queda en el piso sin postura, y cuánto más si la mordida pasó de largo.
const POSTURA_ROTA := 3.4
const DE_LARGO := 1.1
const CAE := 0.32
## Qué tan rápido vuelve a la rosca.
const VUELVE := 28.0
const CASI := 6.0
## Con la araña lejos se calienta bajo su lámpara: la postura le vuelve más rápido.
const AL_CALOR := 2.5
## El choque de la rosca: el radio, y los tramos que quedaron afuera cuando está quieta.
const ROSCA := 5.0
const TRAMOS := 14
const TRAMO := 4
const ANCHO_REMATE := 2.4

@export var se_mueve := true
@export var ataca := true

var fase := 1
var estado := "vigila"
var azar := RandomNumberGenerator.new()
var _t := 0.0
var _dura := 1.0
var _lejos := 0.0            # cuánto hace que la araña está lejos
var _enojo := 0.0            # cuánta vida le sacaron desde la última vez que perdió la paciencia
var _ultimo := ""
var _antes_de_ese := ""
var _encadeno := false
var _rematada := false
var _acostada := Vector3.ZERO  # dónde queda la cabeza en el piso
var _mira := Vector3.BACK
var _sacude := 0.0
var _firme := false
var _choque_rosca := CollisionShape3D.new()
var _choque_tramos: Array[CollisionShape3D] = []
var _choque_cabeza := CollisionShape3D.new()
var _suena_campana := 0.0

var zonas := ZonasKiyohime.new()
var combate: CombateKiyohime

@onready var vida: Vida = $Vida
@onready var modelo: ModeloKiyohime = $Modelo
@onready var campana: CampanaKiyohime = $Campana
@onready var pecho: Marker3D = $Pecho
@onready var postura := Postura.new(vida)


func _ready() -> void:
	vida.defensa = _defender
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(_caer)
	vida.suena = "golpe_carne"
	add_child(zonas)
	zonas.armar(modelo, vida)
	combate = CombateKiyohime.new(self)
	add_child(combate)
	_armar_choques()
	_dura = ESPERA.x


func entrar(_otra_vez: bool) -> void:
	modelo.lleva = Vector3(0, 8.6, 2.4)
	modelo.lleva_mira = Vector3(0.25, -0.12, 1.0)
	_pasar("entrada", SALUDO)


func _physics_process(delta: float) -> void:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	velocity = Vector3.ZERO
	_t += delta
	_sacude = move_toward(_sacude, 0.0, delta * 5.0)
	if vida.actual > 0.0 and arana:
		var lejos := _distancia(arana) > LEJOS
		_lejos = _lejos + delta if lejos else 0.0
		postura.actualizar(delta * (AL_CALOR if lejos and estado == "vigila" else 1.0))
		modelo.mirar_a = arana.global_position + Vector3.UP * 0.9
		if estado == "ataque":
			if not combate.pasar(delta, arana) and estado == "ataque":
				_termino_combo(arana)
		else:
			_comportarse(delta, arana)
	elif estado == "ataque":
		combate.cortar()
		_acostar(0.0)
		_pasar("descanso", 1.5)
	if estado != "ataque":
		_aflojar(delta)
	modelo.posar(delta)
	zonas.pasar()
	_chocar(arana)
	_mover_campana(delta)
	# lo que mira la cámara: entre la campana y la cabeza, sin seguirle cada sacudón
	var c := modelo.cuerpo.cabeza.origin
	pecho.position = pecho.position.lerp(Vector3(c.x * 0.6, 4.4, c.z * 0.6), 1.0 - exp(-2.5 * delta))


func _comportarse(delta: float, arana: Arana) -> void:
	match estado:
		"entrada":
			modelo.quietud = 1.0 if _t < DESPIERTA else 0.0
			if _t >= DESPIERTA:
				modelo.lleva = Vector3.INF
			if _t >= 1.5:
				modelo.boca = smoothstep(0.0, 0.2, _t - 1.5) * smoothstep(1.0, 0.7, _t - 1.5)
				if _t - delta < 1.5:
					Sonidos.tocar(self, "serpiente_sisea", 8.0, 0.8)
			if _t >= _dura:
				se_presento.emit()
				_pasar("vigila", ESPERA.x)
		"vigila":
			if modelo.cuerpo.afuera() > 0.0:
				modelo.cuerpo.volver(delta, VUELVE)
				if modelo.cuerpo.afuera() > CASI:  # primero vuelve a su lugar
					_t = minf(_t, _dura - 0.4)
			if _t >= _dura and ataca and arana.vida.actual > 0.0:
				_decidir(arana)
		"descanso", "abierto", "rota":
			var va := minf(_t / CAE, 1.0)
			_bajar_cabeza(delta, 7.0 if estado == "descanso" else 13.0)
			modelo.boca = 0.0 if estado == "descanso" else 0.35 * va
			if _t >= _dura:
				modelo.lleva = Vector3.INF
				modelo.cuerpo.rapidez_cuello = 40.0
				Sonidos.tocar(self, "serpiente_escamas", 3.0)
				_pasar("vigila", lerpf(ESPERA.y, ESPERA.x, _parte()))


# ---- elegir

func _parte() -> float:
	return vida.actual / vida.maxima


func _distancia(arana: Arana) -> float:
	return ((arana.global_position - global_position) * Vector3(1, 0, 1)).length()


func _decidir(arana: Arana) -> void:
	var d := to_local(arana.global_position)
	var lejos := Vector2(d.x, d.z).length()
	var costado := absf(atan2(d.x, d.z))
	var colgada := arana.pegada and d.y > CombateKiyohime.COLGADA
	if _enojo >= PACIENCIA and _parte() < SE_CANSA and lejos > PEGADA * 0.7:
		_enojo = 0.0
		atacar("paciencia")
	elif lejos > LEJOS:
		if _lejos >= LEJOS_RATO:
			atacar("fuera")
	elif colgada:
		atacar("fuera" if _ultimo == "desprecio" and lejos > PEGADA else "desprecio")
	elif lejos < PEGADA:
		atacar("tesoro")
	elif costado > COSTADO and lejos < COSTADO_LEJOS and not (_ultimo == "bicho" and _antes_de_ese == "bicho"):
		atacar("bicho")
	elif _parte() < APRENDE and _ultimo != "leyenda" and (_antes_de_ese != "leyenda" or azar.randf() < 0.4):
		atacar("leyenda")
	else:
		atacar("desprecio")


func atacar(cual: String) -> void:
	_antes_de_ese = _ultimo
	_ultimo = cual
	_pasar("ataque", 0.0)
	combate.empezar(cual, AtaquesKiyohime.FASE1[cual])


func _termino_combo(arana: Arana) -> void:
	var descansa: float = AtaquesKiyohime.FASE1[combate.nombre].descansa
	if combate.de_largo:
		descansa += DE_LARGO
	combate.cortar()
	if _parte() < ENCADENA and not _encadeno and _ultimo in ["desprecio", "bicho", "tesoro"] and azar.randf() < ENCADENA_CADA:
		_encadeno = true
		_decidir(arana)
		if estado == "ataque":
			return
	_encadeno = false
	_acostar(0.0)
	_pasar("descanso", descansa)


# ---- la cabeza en el piso

## Elige dónde la apoya: cerca de donde la tiene, al alcance del cuello, y nunca adentro de la rosca ni del vidrio.
func _acostar(saca: float) -> void:
	var c := modelo.cuerpo
	var base := Vector2(c.guia.x, c.guia.y)
	var p := Vector2(c.cabeza.origin.x, c.cabeza.origin.z)
	var d := p - base
	d = d.normalized() if d.length() > 1.0 else c.rumbo
	p = base + d * clampf(p.distance_to(base) + saca, 6.5, 10.0)
	if p.length() < ROSCA + 4.5:
		p = (p.normalized() if p.length() > 0.5 and p.y > 0.0 else Vector2(0, 1)) * (ROSCA + 4.5)
	if c.aprieta < 1.0 and p.distance_to(c.anillo) < 6.0:  # quedó hecha un nudo: la cabeza va para afuera
		p = c.anillo + (p - c.anillo).normalized() * 7.0
	p = adentro(p)
	_acostada = Vector3(p.x, 1.05, p.y)
	var mira := Vector3(p.x - base.x, 0, p.y - base.y)
	_mira = (mira.normalized() + Vector3(0, -0.04, 0)).normalized()
	c.rapidez_cuello = 40.0


func _bajar_cabeza(delta: float, rapidez: float) -> void:
	var c := modelo.cuerpo
	var desde := modelo.lleva if modelo.lleva.is_finite() else c.cabeza_en
	var va := 1.0 - exp(-rapidez * delta)
	modelo.lleva = desde.lerp(_acostada + Vector3.UP * 0.35 * _sacude, va)
	modelo.lleva_mira = c.cabeza_mira.slerp(_mira.rotated(Vector3.UP, 0.12 * _sacude), va)
	var falta := Vector2(_acostada.x, _acostada.z).distance_to(c.guia) - 9.6
	if falta > 0.0 and c.vertebras[CuerpoSerpiente.AIRE].origin.distance_to(_acostada) > 10.4:
		c.salir(delta, Vector2(_acostada.x, _acostada.z), 14.0)


## Lo que un ataque dejó puesto se va soltando solo.
func _aflojar(delta: float) -> void:
	var c := modelo.cuerpo
	modelo.peligro = move_toward(modelo.peligro, 0.0, delta * 3.0)
	c.cola_peso = move_toward(c.cola_peso, 0.0, delta * 2.0)
	c.aprieta = move_toward(c.aprieta, 1.0, delta * (0.25 if estado != "vigila" else 1.6))
	c.estira = move_toward(c.estira, 1.0, delta * 1.2)
	if estado == "vigila":
		c.rapidez_cuello = move_toward(c.rapidez_cuello, 24.0, delta * 20.0)


# ---- que le contesten

func al_ser_desviado(golpe: Golpe) -> void:
	if golpe.de_lejos or estado != "ataque":
		return
	var g := combate.anotar_desvio()
	if g:
		gastar(g.get("postura", 1.0))


## Contestó bien el abrazo: vale como un desvío, y queda desenrollada igual.
func contestada(arana: Arana, cuanto: float) -> void:
	arana.estamina.sumar(EstaminaArana.DESVIO)
	arana.esquivo_rojo.emit(self)
	Impacto.esquive(arana.get_parent(), arana.global_position + Vector3.UP * 1.2)
	gastar(cuanto)


func le_volvio_la_piedra(donde: Vector3) -> void:
	if vida.actual <= 0.0:
		return
	var golpe := Golpe.new(AtaquesKiyohime.PIEDRA_LE_HACE, 1.4, get_tree().get_first_node_in_group("aranas"))
	golpe.de_lejos = true
	golpe.punto = donde
	vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)
	gastar(AtaquesKiyohime.PIEDRA_POSTURA)


func gastar(cuanto: float) -> void:
	if estado in ["rota", "entrada"] or vida.actual <= 0.0:
		return
	if postura.gastar(cuanto):
		_romper.call_deferred()


func _romper() -> void:
	if vida.actual <= 0.0 or estado == "rota":
		return
	combate.cortar()
	_acostar(1.0)
	_rematada = false
	_sacude = 1.0
	Sonidos.tocar(self, "golpe_caparazon", 4.0, 0.7)
	Sonidos.tocar(self, "sapo_cae", 0.0, 1.0)
	get_tree().call_group("camara_accion", "sacudir", 0.3)
	_pasar("rota", POSTURA_ROTA)


## En la cabeza entra; en lo demás la hoja pica.
func _defender(golpe: Golpe) -> Golpe.Resultado:
	if estado in ["entrada", "muda"]:
		return Golpe.Resultado.IGNORADO
	if golpe.zona and not zonas.es_cabeza(golpe.zona) and golpe.punto.distance_to(to_global(modelo.cuerpo.cabeza.origin)) > CERCA_CABEZA:
		golpe.dano *= CUERPO_DANO
		golpe.duro = true
		golpe.corta = false
		golpe.suena = "sapo_piedra"
	return Golpe.Resultado.RECIBIDO


func _al_golpear(golpe: Golpe) -> void:
	if vida.actual <= 0.0:
		return
	if not golpe.duro:
		_enojo += golpe.dano
		_sacude = 1.0
	if golpe.corta and estado == "ataque":
		_cortar_ataque.call_deferred()


func _cortar_ataque() -> void:
	if estado != "ataque":
		return
	combate.cortar()
	_acostar(0.0)
	get_tree().call_group("camara_accion", "sacudir", 0.25)
	_pasar("abierto", Golpe.CORTA_DURA)


func _caer() -> void:
	combate.cortar()
	_acostar(1.0)
	modelo.mirar_a = Vector3.INF
	modelo.quietud = 1.0
	Sonidos.tocar(self, "serpiente_sisea", 6.0, 0.6)
	Sonidos.tocar(self, "sapo_cae", 2.0, 0.9)
	get_tree().call_group("camara_accion", "sacudir", 0.3)
	_pasar("muerta", 0.0)
	var cae := create_tween()
	cae.tween_method(func(_s: float) -> void: _bajar_cabeza(get_physics_process_delta_time(), 5.0), 0.0, 1.0, 2.0)
	modelo.apagar_ojos(2.0)


# ---- el remate (arana/remate.gd)

func se_remata() -> bool:
	return estado == "rota" and not _rematada and _t > CAE and vida.actual > 1.0


## La nuca. El remate se mide desde la cabeza, no desde la campana.
func ejes_remate() -> Transform3D:
	var c := modelo.cuerpo.cabeza
	var frente := Vector3(c.basis.z.x, 0, c.basis.z.z).normalized()
	return Transform3D(Basis(Vector3.UP.cross(frente), Vector3.UP, frente), to_global(c.origin))


func lomo() -> Vector3:
	var c := modelo.cuerpo.cabeza
	return to_global(c.origin - c.basis.z * 0.5 + Vector3.UP * 1.0)


func ancho_remate() -> float:
	return ANCHO_REMATE


func salida_remate() -> float:
	return PI * 0.5


func dejarse_rematar() -> void:
	_rematada = true
	_t = CAE
	_dura = CAE + RemateArana.TOTAL + 0.2


# ---- el lugar

## El punto más cercano donde le entra el cuerpo sin tocar el vidrio. Todo en sus ejes, visto de arriba.
func adentro(p: Vector2, borde := 2.4) -> Vector2:
	var zona := Terrario.INTERIOR
	return Vector2(clampf(p.x, zona.position.x - position.x + borde, zona.end.x - position.x - borde),
			clampf(p.y, zona.position.z - position.z + borde, zona.end.z - position.z - borde))


## Dónde puede hacer el anillo: sin tocar el vidrio, ni pisar lo que queda enroscado.
func para_anillo(p: Vector2) -> Vector2:
	if p.length() < ROSCA + 7.5:
		p = (p.normalized() if p.length() > 0.5 else Vector2(0, 1)) * (ROSCA + 7.5)
	return adentro(p, AtaquesKiyohime.ANILLO + 1.4)


## La punta de la boca, en el mundo.
func boca() -> Vector3:
	var c := modelo.cuerpo.cabeza
	return to_global(c.origin + c.basis.z * 2.9)


func sonar_campana() -> void:
	_suena_campana = 1.0


func _mover_campana(delta: float) -> void:
	_suena_campana = move_toward(_suena_campana, 0.0, delta * 0.8)
	campana.calor = 1.0 + 2.5 * _suena_campana * _suena_campana
	campana.rotation.x = 0.05 * _suena_campana * sin(_t * 38.0)


func _armar_choques() -> void:
	var rosca := CylinderShape3D.new()
	rosca.radius = ROSCA
	_choque_rosca.shape = rosca
	add_child(_choque_rosca)
	for k in TRAMOS:
		var c := CollisionShape3D.new()
		var forma := CapsuleShape3D.new()
		forma.radius = 1.0
		forma.height = TRAMO + 2.0
		c.shape = forma
		c.disabled = true
		add_child(c)
		_choque_tramos.append(c)
	var cabeza := CapsuleShape3D.new()
	cabeza.radius = 1.0
	cabeza.height = 5.0
	_choque_cabeza.shape = cabeza
	_choque_cabeza.disabled = true
	add_child(_choque_cabeza)


## La rosca choca siempre, tan alta como esté; lo que sacó de ella, solo cuando está quieta: si no, empujaría a la araña.
func _chocar(arana: Arana) -> void:
	var c := modelo.cuerpo
	var alto := 0.0
	var cuantas := 0
	for i in range(CuerpoSerpiente.AIRE, CuerpoSerpiente.CUANTAS):
		var p := c.vertebras[i].origin
		if Vector2(p.x, p.z).length() < ROSCA + 0.8:
			alto = maxf(alto, p.y + c.radios[i])
			cuantas += 1
	_choque_rosca.disabled = cuantas < 12
	alto = snappedf(maxf(alto, 1.0), 0.25)
	if (_choque_rosca.shape as CylinderShape3D).height != alto:
		(_choque_rosca.shape as CylinderShape3D).height = alto
		_choque_rosca.position.y = alto / 2.0
	var firme := estado in ["descanso", "abierto", "rota", "muerta"] and _t > CAE
	for k in TRAMOS:
		var i := 4 + k * TRAMO
		var de := c.vertebras[i].origin
		var hasta := c.vertebras[i + TRAMO].origin
		var medio := (de + hasta) * 0.5
		var va := firme and Vector2(medio.x, medio.z).length() > ROSCA + 1.0 and medio.y < 4.0
		_choque_tramos[k].disabled = not va
		if va:
			_choque_tramos[k].transform = _entre(de, hasta)
	_choque_cabeza.disabled = not firme
	if firme:
		_choque_cabeza.transform = _entre(c.cabeza.origin - c.cabeza.basis.z, c.cabeza.origin + c.cabeza.basis.z * 2.0)
	if firme and not _firme and arana and not arana.agarrada:
		arana.salir_de_adentro.call_deferred(self)
	_firme = firme


func _entre(de: Vector3, hasta: Vector3) -> Transform3D:
	var y := (hasta - de).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), (de + hasta) * 0.5)


func _pasar(a: String, dura: float) -> void:
	estado = a
	_t = 0.0
	_dura = dura
