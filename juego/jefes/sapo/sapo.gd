class_name Sapo
extends CharacterBody3D
## El sapo del tambor. Mira a la araña y elige entre sus ataques:
## - golpe_tambor: una onda recta hacia donde está parada (onda_recta.gd). Se esquiva al costado.
## - golpe_doble: tres ondas rectas en abanico. Se pasa entre dos, o saltando.
## - salto: cae sobre la sombra que marca el piso y larga una onda redonda fuerte (onda_redonda.gd). Se salta.
##   No atraviesa lo que hay para trepar: si se lo lleva por delante frena ahí y cae (_planear_salto).
## - lengua: si la agarra, la arrastra hasta él (lengua.gd). Se esquiva al costado o se desvía, y queda mareado.
##   Cada tanto, además se la traga: hay que cortar para salir de la panza (estomago_sapo.gd).
## - inflar: infla la panza y los cortes rebotan contra quien pega. Hay que esperar a que se desinfle.
## Con menos de media vida se enoja: hace todo más rápido y suma el redoble, cinco golpes de tambor seguidos,
## cada uno más rápido que el anterior.
## El origen está en el piso, en el centro del sapo, y mira a +Z.
## Las zonas que reciben golpes son las de la escena, con las mismas formas que el choque.

## Los golpes de tambor: hacia dónde sale cada onda (en grados), cuándo pega la mano y cómo son.
const TAMBORES := {
	"golpe_tambor": {"pega": 1.0, "abanico": [0.0], "dano": 10.0, "fuerza": 0.8, "color": Color("5ab8bd"),
		"sonido": "tambor"},
	"golpe_doble": {"pega": 1.4, "abanico": [-36.0, 0.0, 36.0], "dano": 12.0, "fuerza": 1.0, "color": Color("e39a35"),
		"sonido": "tambor_doble"},
}
## Cuánto antes del golpe deja de apuntar: lo que se mueva después, ya no lo sigue.
const APUNTA_HASTA := 0.25
## Dónde nace la onda, en el piso o a la altura del parche si la araña está arriba.
const TAMBOR := Vector3(0, 0, 5.9)
const PARCHE := Vector3(0, 2.4, 5.9)

## Descanso antes del primer ataque, y después de cada uno. Ahí es cuando se le puede pegar tranquilo.
const ARRANQUE := 2.0
const DESCANSO := {"golpe_tambor": 0.7, "golpe_doble": 1.0, "salto": 1.6, "lengua": 1.0,
	"inflar": 1.4, "redoble": 1.8, "tragar": 2.6}
## Cuánto gira por segundo, en radianes, y con cuánto error se conforma para atacar.
const GIRO := 1.9
const DE_FRENTE := 0.3

## Salto: se agacha, vuela y cae.
const SALTO_AVISO := 0.75
const SALTO_VUELO := 1.3
const SALTO_ALTO := 6.0
const SALTO_LEJOS := 28.0
## A quien esté a esta distancia cuando cae lo aplasta, y lo saca para el costado.
const SALTO_APLASTA := 6.2
const SALTO_DANO := 24.0
## Dónde puede caer: lejos de los faroles, el torii y las paredes.
const ZONA_SALTO := Rect2(-32, -17, 64, 29)
## Capa de choque de lo que lo frena en el aire: peñones, puentes y troncos colgados del terrario.
const CAPA_FRENA := 16
## Lugar que necesita para caer y poder girar después sin meter el tambor en nada.
const LUGAR_RADIO := 8.4
const LUGAR_ALTO := 9.6
## Volando va estirado: así de más alto.
const VUELO_ESTIRADO := 1.16
const VUELO_MARGEN := 0.25
const VUELO_PASOS := 48

const LENGUA_AVISO := 0.7
const LENGUA_APUNTA_HASTA := 0.15
const LENGUA_ALCANCE := 21.0
const LENGUA_RADIO := 1.5
const LENGUA_DANO := 12.0
## Hasta dónde arrastra a la araña: justo delante del tambor.
const LENGUA_TRAE := 10.0
const MAREADO := 1.6
## Tragarla: como mucho una vez cada tantos segundos; las otras veces solo la arrastra.
const TRAGA_CADA := 25.0
const TRAGA_SUBE := 0.35
## Cuando le cortan la panza por dentro, le duele esto.
const TRAGA_DUELE := 60.0
const PANZA := Vector3(0, -36, 0)   # dónde está el estómago, debajo del terrario

## Inflarse: tarda en llenarse (ahí todavía se le puede pegar), aguanta y se desinfla.
const INFLAR_AVISO := 0.55
const INFLAR_AGUANTA := 2.6
const INFLAR_CADA := 11.0
## Lo que rebota: una parte de lo que pegaba el corte, con un tope.
const REBOTE_PARTE := 0.6
const REBOTE_TOPE := 18.0
## Si le pegan tantas veces en este rato, se infla en cuanto puede.
const HARTO_GOLPES := 5
const HARTO_RATO := 5.0

## Enojado: desde qué parte de la vida, y cuánto más rápido hace todo.
const FURIA_DESDE := 0.5
const FURIA_RAPIDEZ := 1.25
const FURIA_DESCANSO := 0.7
const REDOBLE := [1.2, 1.45, 1.75, 2.05, 2.4]

## Si es falso, no arranca ataques solo.
@export var ataca := true

var ataque := ""           ## vacío = descansando
var azar := RandomNumberGenerator.new()
var _t := 0.0
var _descanso := ARRANQUE
var _hecho := false        # ya largó las ondas, saltó o tiró la lengua
var _meta := Vector3.ZERO  # a dónde apunta
var _desde := Vector3.ZERO
var _cae_en := Vector3.ZERO  # dónde termina el salto
var _volando := false
var _alto := SALTO_ALTO     # hasta dónde sube en este salto
var _choca := 1.0           # en qué parte del salto se choca con algo; 1 = llega
var _dura := SALTO_VUELO    # cuánto está en el aire, con la caída después del choque
var _choco := false
var _agarrada := false
var enojado := false
var inflado := false       # los cortes le rebotan
var _espera_tragar := 0.0
var _espera_inflar := 6.0
var _hartos: Array[float] = []   # cuándo le pegaron, para saber si está harto
var _reloj := 0.0
var _ritmo := 1.0          # con qué rapidez va el golpe de tambor en curso
var _numero := 0           # por qué golpe del redoble va
var _telon := ColorRect.new()
var _consejo := Label.new()
var estomago := EstomagoSapo.new()
var _golpe_lengua: Golpe
var _anteriores: Array[String] = []
var _lengua := LenguaSapo.new()
var _sombra := MeshInstance3D.new()

@onready var vida: Vida = $Vida
@onready var modelo: Node3D = $Modelo


func _ready() -> void:
	vida.agotada.connect(_vencido)
	vida.golpeada.connect(_al_golpear)
	vida.defensa = _defender
	add_child(_lengua)
	_armar_sombra()
	estomago.top_level = true
	estomago.position = PANZA
	add_child(estomago)
	estomago.cortada.connect(_escupir)
	_armar_telon()


func _physics_process(delta: float) -> void:
	if vida.actual <= 0.0 and not _volando:
		return
	_t += delta
	_reloj += delta
	_espera_tragar -= delta
	_espera_inflar -= delta
	match ataque:
		"":
			_descansar(delta)
		"salto":
			_saltar()
		"lengua":
			_lamer(delta)
		"inflar":
			_inflar()
		"redoble":
			_redoblar(delta)
		"tragar":
			_tragar()
		_:
			_tocar(delta)


func _descansar(delta: float) -> void:
	_descanso -= delta
	var arana := _rival()
	modelo.girando = false
	if not ataca or not arana:
		return
	var falta := _girar(delta, arana.global_position)
	modelo.girando = falta > 0.12
	if _descanso > 0.0:
		return
	var elegido := _elegir(arana)
	if elegido in ["salto", "inflar"] or falta < DE_FRENTE:
		atacar(elegido)


## Según la distancia: cerca prefiere saltar o la lengua; lejos, el tambor o acercarse de un salto.
func _elegir(arana: Arana) -> String:
	var lejos := _plano(arana.global_position - global_position).length()
	var pesos := {"golpe_tambor": 3.0, "golpe_doble": 2.0, "salto": 1.6}
	if lejos < 11.0:
		pesos.golpe_tambor = 1.5
		pesos.golpe_doble = 1.0
		pesos.salto = 2.5
	elif lejos > 28.0:
		pesos.salto = 4.0
	if lejos > 10.5 and lejos < LENGUA_ALCANCE - 1.0 and arana.global_position.y < 6.0:
		pesos.lengua = 2.5
	if lejos < 12.0 and _espera_inflar <= 0.0:
		pesos.inflar = 1.5
		if _hartos.filter(func(t: float) -> bool: return _reloj - t < HARTO_RATO).size() >= HARTO_GOLPES:
			return "inflar"
	if enojado:
		pesos.redoble = 3.5
	# nunca tres veces seguidas lo mismo
	if _anteriores.size() == 2 and _anteriores[0] == _anteriores[1]:
		pesos.erase(_anteriores[0])
	var suma := 0.0
	for p: float in pesos.values():
		suma += p
	var n := azar.randf() * suma
	for nombre: String in pesos:
		n -= pesos[nombre]
		if n <= 0.0:
			return nombre
	return pesos.keys().back()


## Empieza un ataque ya mismo.
func atacar(nombre: String) -> void:
	_anteriores.append(nombre)
	if _anteriores.size() > 2:
		_anteriores.pop_front()
	ataque = nombre
	_t = 0.0
	_hecho = false
	_agarrada = false
	_numero = 0
	modelo.girando = false
	var arana := _rival()
	_meta = arana.global_position if arana else to_global(Vector3(0, 0, 10))
	if nombre == "lengua" or (nombre != "inflar" and randf() < 0.5):  # croa antes, pero no siempre
		Sonidos.tocar(self, "sapo_croa", 0.0, 1.12 if enojado else 1.0)
	if TAMBORES.has(nombre):
		_ritmo = _rapidez()
		modelo.golpear(nombre, _ritmo)


func _terminar(descanso := -1.0) -> void:
	_descanso = DESCANSO[ataque] * (FURIA_DESCANSO if enojado else 1.0) if descanso < 0.0 else descanso
	ataque = ""
	modelo.boca = 0.0
	modelo.estirado = 1.0


# ---- el tambor

func _tocar(delta: float) -> void:
	var a: Dictionary = TAMBORES[ataque]
	if _t < a.pega / _ritmo - APUNTA_HASTA:
		_apuntar(delta)
	if not _hecho and _t >= a.pega / _ritmo:
		_hecho = true
		for grados: float in a.abanico:
			_largar(a, deg_to_rad(grados))
		Sonidos.tocar(self, a.sonido)
		get_tree().call_group("camara_accion", "sacudir", 0.10 * a.fuerza)
	if _t >= modelo.duracion(ataque) / _ritmo:
		_terminar()


## Un tamborazo atrás del otro, cada vez más rápido. En cada uno vuelve a apuntar.
func _redoblar(delta: float) -> void:
	var a: Dictionary = TAMBORES.golpe_tambor
	var ritmo: float = REDOBLE[mini(_numero, REDOBLE.size() - 1)]
	if _numero >= REDOBLE.size():
		if _t >= 0.9:
			_terminar()
		return
	if not _hecho:
		_hecho = true
		modelo.golpear("golpe_tambor", ritmo)
	if _t < (a.pega - APUNTA_HASTA) / ritmo:
		_apuntar(delta)
	if _t >= a.pega / ritmo:
		_largar(a, 0.0)
		Sonidos.tocar(self, a.sonido, 0.0, 1.0 + 0.06 * _numero)
		get_tree().call_group("camara_accion", "sacudir", 0.08)
		_numero += 1
		_hecho = false
		_t = 0.0 if _numero >= REDOBLE.size() else 0.25 / ritmo


func _largar(a: Dictionary, desvio: float) -> void:
	var arriba := _meta.y > 1.0
	var desde := to_global(PARCHE if arriba else TAMBOR)
	var hacia := _meta - desde
	if not arriba:
		hacia.y = 0.0
	if _plano(hacia).length() < 0.5:  # justo encima del tambor
		hacia = global_basis.z
	var onda := OndaRecta.new()
	onda.dano = a.dano
	onda.fuerza = a.fuerza
	onda.color = a.color
	onda.autor = self
	onda.direccion = hacia.normalized().rotated(Vector3.UP, desvio)
	onda.position = desde
	get_parent().add_child(onda)


# ---- el salto

func _saltar() -> void:
	if not _hecho:
		modelo.estirado = 0.78
		_apuntar(get_physics_process_delta_time())
		if _t >= SALTO_AVISO:
			_despegar()
		return
	var t := _t - SALTO_AVISO
	var s := clampf(t / _dura, 0.0, 1.0)
	if _volando:
		global_position = _en_vuelo(t)
		if not _choco and _choca < 1.0 and t >= _choca * SALTO_VUELO:
			_choco = true
			Sonidos.tocar(self, "sapo_cae", -4.0, 1.25)
			get_tree().call_group("camara_accion", "sacudir", 0.2)
		modelo.estirado = 0.9 if _choco else VUELO_ESTIRADO if s < 0.8 else 1.0
		(_sombra.material_override as ShaderMaterial).set_shader_parameter("lleno", s)
		if s >= 1.0:
			_caer()
	elif t > _dura + 0.14:
		_terminar()


func _despegar() -> void:
	_hecho = true
	_volando = true
	_desde = global_position
	var paso := _plano(_meta - _desde).limit_length(SALTO_LEJOS)
	_meta = _desde + Vector3(paso.x, 0, paso.y)
	_meta.x = clampf(_meta.x, ZONA_SALTO.position.x, ZONA_SALTO.end.x)
	_meta.z = clampf(_meta.z, ZONA_SALTO.position.y, ZONA_SALTO.end.y)
	_planear_salto()
	_chocar(false)
	_sombra.global_position = _cae_en + Vector3.UP * 0.07
	_sombra.show()
	Sonidos.tocar(self, "sapo_salta")


## Decide el salto entero antes de despegar, así la sombra marca desde el principio dónde cae de verdad.
## Si donde quiere caer no entra, cae más corto. Si en el camino hay algo, vuela hasta tocarlo, frena y cae ahí.
func _planear_salto() -> void:
	_alto = SALTO_ALTO
	_choco = false
	_apuntar_vuelo(_mas_cerca_donde_entra(_meta), 1.0)
	if _vuelo_libre(_dura):
		return
	# el último momento del salto en que todavía no tocó nada, y desde el que además puede caer sin tocar
	_meta = _cae_en
	var paso := VUELO_PASOS
	for i in VUELO_PASOS + 1:
		if _toca(_en_vuelo(SALTO_VUELO * i / VUELO_PASOS)):
			paso = i - 1
			break
	while paso > 0:
		var s := float(paso) / VUELO_PASOS
		_apuntar_vuelo(_mas_cerca_donde_entra(_desde.lerp(_meta, s)), s)
		if _vuelo_libre(_dura, _choca * SALTO_VUELO):
			return
		paso -= 1
	# pegado a algo: salta en el lugar, hasta donde haya aire
	_meta = _desde
	while _alto > 0.5:
		_apuntar_vuelo(_desde, 1.0)
		if _vuelo_libre(_dura):
			return
		_alto -= 0.5


func _apuntar_vuelo(cae_en: Vector3, choca: float) -> void:
	_cae_en = cae_en
	_choca = choca
	_dura = SALTO_VUELO
	if choca < 1.0:
		var gravedad := 8.0 * _alto / (SALTO_VUELO * SALTO_VUELO)
		_dura = choca * SALTO_VUELO + maxf(sqrt(2.0 * _altura(choca) / gravedad), 0.05)
	else:
		_meta = cae_en


func _altura(s: float) -> float:
	return _alto * 4.0 * s * (1.0 - s)


## Dónde está a los "t" segundos de despegar: el arco y, si se choca, la caída desde ahí.
func _en_vuelo(t: float) -> Vector3:
	var s := clampf(t / SALTO_VUELO, 0.0, 1.0)
	if s <= _choca:
		return _desde.lerp(_meta, s) + Vector3.UP * _altura(s)
	var c := clampf((t - _choca * SALTO_VUELO) / (_dura - _choca * SALTO_VUELO), 0.0, 1.0)
	return _desde.lerp(_meta, _choca).lerp(_cae_en, c) + Vector3.UP * _altura(_choca) * (1.0 - c * c)


func _vuelo_libre(hasta: float, desde := 0.0) -> bool:
	for i in range(1, VUELO_PASOS + 1):
		if _toca(_en_vuelo(lerpf(desde, hasta, float(i) / VUELO_PASOS))):
			return false
	return true


## Si volando por ahí, mirando para donde mira, tocaría algo de lo que lo frena.
func _toca(lugar: Vector3) -> bool:
	for forma: CollisionShape3D in find_children("Choque*", "CollisionShape3D", false):
		var t := forma.transform
		t.origin.y *= VUELO_ESTIRADO
		if _ocupado(forma.shape, Transform3D(global_basis, lugar) * t, VUELO_MARGEN):
			return true
	return false


## Volviendo de a poco hacia donde despegó, el primer lugar del piso donde entra.
func _mas_cerca_donde_entra(lugar: Vector3) -> Vector3:
	lugar.y = _desde.y
	var forma := CylinderShape3D.new()
	forma.radius = LUGAR_RADIO
	forma.height = LUGAR_ALTO
	var pasos := ceili(lugar.distance_to(_desde) / 0.5)
	for i in pasos:
		var p := lugar.lerp(_desde, float(i) / pasos)
		if not _ocupado(forma, Transform3D(Basis.IDENTITY, p + Vector3.UP * LUGAR_ALTO / 2.0)):
			return p
	return _desde


func _ocupado(forma: Shape3D, donde: Transform3D, margen := 0.0) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = donde
	q.margin = margen
	q.collision_mask = CAPA_FRENA
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## A esa distancia del sapo y para ese lado, o girando lo menos posible, donde la araña no quede metida en una piedra.
func _lugar_para_ella(lado: Vector2, lejos: float) -> Vector2:
	var forma := CylinderShape3D.new()
	forma.radius = Arana.RADIO + 0.1
	forma.height = Arana.ALTO
	for grados: float in [0.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0, 90.0, -90.0, 180.0]:
		var d := lado.rotated(deg_to_rad(grados)) * lejos
		if not _ocupado(forma, Transform3D(Basis.IDENTITY, global_position + Vector3(d.x, 0.2 + Arana.ALTO / 2.0, d.y))):
			return d
	return lado * lejos


func _caer() -> void:
	_volando = false
	global_position = _cae_en
	_chocar(true)
	_sombra.hide()
	modelo.estirado = 0.72
	Sonidos.tocar(self, "sapo_cae")
	get_tree().call_group("camara_accion", "sacudir", 0.45)
	_hacer_lugar()
	if vida.actual <= 0.0:  # lo vencieron en el aire
		_vencido()
		return
	var onda := OndaRedonda.new()
	onda.autor = self
	onda.position = global_position
	get_parent().add_child(onda)


## Aplasta a la araña si quedó abajo, y la saca a donde no quede adentro del cuerpo.
func _hacer_lugar() -> void:
	var arana := _rival()
	if not arana:
		return
	var d := _plano(arana.global_position - global_position)
	# al costado que tenga más cerca; el tambor sobresale por delante
	var lado := d.normalized() if d.length() > 0.3 else _plano(global_basis.x)
	var libre := 10.0 if lado.dot(_plano(global_basis.z)) > 0.5 else 8.0
	if d.length() > libre or arana.global_position.y > 4.0:
		return
	if vida.actual > 0.0 and d.length() <= SALTO_APLASTA:
		var golpe := Golpe.new(SALTO_DANO, 1.6, self)
		golpe.desviable = false
		golpe.direccion = Vector3.DOWN
		golpe.punto = arana.global_position + Vector3.UP * 0.6
		arana.vida.recibir(golpe)
		Impacto.mostrar(get_parent(), golpe)
	var sale := _lugar_para_ella(lado, libre)
	arana.global_position = global_position + Vector3(sale.x, arana.global_position.y - global_position.y, sale.y)


func _chocar(si: bool) -> void:
	for forma in find_children("Choque*", "CollisionShape3D", false):
		(forma as CollisionShape3D).disabled = not si


# ---- la lengua

func _lamer(delta: float) -> void:
	modelo.boca = 1.0
	if not _hecho:
		if _t < LENGUA_AVISO - LENGUA_APUNTA_HASTA:
			_apuntar(delta)
		if _t >= LENGUA_AVISO:
			_hecho = true
			_tirar_lengua()
		return
	_lengua.actualizar(delta, modelo.lugar_boca())
	var arana := _rival()
	if arana and _agarrada:
		_traer(arana)
	elif arana and _lengua.paso == LenguaSapo.Paso.SALIENDO:
		_probar_agarrar(arana)
	if ataque == "lengua" and _lengua.paso == LenguaSapo.Paso.GUARDADA:  # si la desviaron, ya terminó
		_terminar()


func _tirar_lengua() -> void:
	var boca: Vector3 = modelo.lugar_boca()
	var hacia := _meta + Vector3.UP * 0.8 - boca
	var hasta := boca + hacia.normalized() * minf(hacia.length() + 1.5, LENGUA_ALCANCE)
	hasta.y = maxf(hasta.y, 0.5)
	# un farol o una piedra en el medio la frena
	var q := PhysicsRayQueryParameters3D.create(boca, hasta, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	_lengua.tirar(boca, r.position if r else hasta)
	Sonidos.tocar(self, "sapo_lengua")


func _probar_agarrar(arana: Arana) -> void:
	var cuerpo := arana.global_position + Vector3.UP * 0.8
	var cerca := Geometry3D.get_closest_point_to_segment(cuerpo, _lengua.antes, _lengua.punta)
	if cuerpo.distance_to(cerca) > LENGUA_RADIO:
		return
	_golpe_lengua = Golpe.new(LENGUA_DANO, 0.8, self)
	_golpe_lengua.direccion = (cuerpo - modelo.lugar_boca()).normalized()
	_golpe_lengua.punto = cuerpo
	arana.vida.recibir(_golpe_lengua)
	Impacto.mostrar(get_parent(), _golpe_lengua)
	if _golpe_lengua.resultado == Golpe.Resultado.RECIBIDO:
		_agarrada = true
		Sonidos.tocar(self, "sapo_agarra")
	if _golpe_lengua.resultado != Golpe.Resultado.IGNORADO:
		_lengua.volver()


func _traer(arana: Arana) -> void:
	var d := _plano(_lengua.punta - global_position)
	if d.length() < LENGUA_TRAE:
		d = d.normalized() * LENGUA_TRAE
		_agarrada = false
		if _espera_tragar <= 0.0:
			_empezar_a_tragar(arana)
			return
	arana.global_position.x = global_position.x + d.x
	arana.global_position.z = global_position.z + d.y
	arana.velocity = Vector3.ZERO


## Solo la lengua desviada lo marea: las ondas ya salieron.
func al_ser_desviado(golpe: Golpe) -> void:
	if golpe == _golpe_lengua and ataque == "lengua":
		_lengua.guardar()
		_terminar(MAREADO)
		modelo.estirado = 0.86
		_enderezarse(MAREADO * 0.8)


func _enderezarse(espera: float) -> void:
	get_tree().create_timer(espera, false).timeout.connect(func() -> void:
		if ataque == "":
			modelo.estirado = 1.0)


# ---- tragársela

func _empezar_a_tragar(arana: Arana) -> void:
	_lengua.guardar()
	ataque = "tragar"
	_t = 0.0
	_espera_tragar = TRAGA_CADA
	_desde = arana.global_position
	modelo.boca = 1.0


## La levanta hasta la boca, y adentro. De ahí en más espera: sale cuando ella corta (_escupir).
func _tragar() -> void:
	var arana := _rival()
	if estomago.adentro:
		modelo.boca = 0.0
		modelo.estirado = 1.0 + 0.05 * sin(_t * 9.0)
		return
	if not arana:
		_terminar()
		return
	var s := clampf(_t / TRAGA_SUBE, 0.0, 1.0)
	arana.global_position = _desde.lerp(modelo.lugar_boca() - global_basis.z * 0.6, s * s)
	arana.velocity = Vector3.ZERO
	if s >= 1.0:
		_quitar_ondas()
		_tapar()
		Sonidos.tocar(self, "sapo_traga")
		estomago.entrar(arana)
		_consejo.show()


func _escupir() -> void:
	if not estomago.adentro:
		return
	var sale := _lugar_para_ella(_plano(global_basis.z), 11.0)
	var lugar := Vector3(global_position.x + sale.x, 0.0, global_position.z + sale.y)
	_tapar()
	_consejo.hide()
	estomago.salir(lugar, rotation.y + PI, self)
	Sonidos.tocar(self, "sapo_escupe")
	get_tree().call_group("camara_accion", "sacudir", 0.35)
	_terminar(DESCANSO.tragar)
	modelo.estirado = 0.86
	_enderezarse(DESCANSO.tragar * 0.8)
	var golpe := Golpe.new(TRAGA_DUELE, 2.0)
	golpe.punto = to_global(Vector3(0, 3.9, 3.6))
	vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)


## Un pantallazo oscuro que se va enseguida: disimula el cambio de lugar.
func _tapar() -> void:
	_telon.modulate.a = 1.0
	create_tween().tween_property(_telon, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)


func _armar_telon() -> void:
	var capa := CanvasLayer.new()
	capa.layer = -1
	_telon.color = Color("2a0d18")
	_telon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_telon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telon.modulate.a = 0.0
	capa.add_child(_telon)
	_consejo.text = "¡CORTÁ PARA SALIR!"
	_consejo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 90)
	_consejo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_consejo.add_theme_font_size_override("font_size", 36)
	_consejo.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	_consejo.add_theme_color_override("font_outline_color", Color("1b1218"))
	_consejo.add_theme_constant_override("outline_size", 10)
	_consejo.hide()
	capa.add_child(_consejo)
	add_child(capa)


# ---- inflarse

func _inflar() -> void:
	modelo.inflado = 1.0
	inflado = _t >= INFLAR_AVISO and _t < INFLAR_AVISO + INFLAR_AGUANTA
	if not _hecho:
		_hecho = true
		_espera_inflar = INFLAR_CADA
		_hartos.clear()
		Sonidos.tocar(self, "sapo_infla")
	if _t >= INFLAR_AVISO + INFLAR_AGUANTA:
		modelo.inflado = 0.0
		Sonidos.tocar(self, "sapo_desinfla")
		_terminar()


## Inflado, el corte rebota: a él no le hace nada y le vuelve a quien pegó.
func _defender(golpe: Golpe) -> Golpe.Resultado:
	if not inflado or not golpe.autor is Arana:
		return Golpe.Resultado.RECIBIDO
	golpe.suena_desviado = "sapo_rebota"
	_rebotar.call_deferred(golpe.autor, minf(golpe.dano * REBOTE_PARTE, REBOTE_TOPE))
	return Golpe.Resultado.DESVIADO


func _rebotar(arana: Arana, dano: float) -> void:
	modelo.temblar()
	var golpe := Golpe.new(dano, 1.6, self)
	golpe.desviable = false
	golpe.direccion = (arana.global_position - global_position).normalized()
	golpe.punto = arana.global_position + Vector3.UP * 0.8
	arana.vida.recibir(golpe)
	Impacto.mostrar(get_parent(), golpe)


# ---- enojarse

func _al_golpear(_golpe: Golpe) -> void:
	_hartos.append(_reloj)
	if _hartos.size() > HARTO_GOLPES:
		_hartos.pop_front()
	if not enojado and vida.actual > 0.0 and vida.actual <= vida.maxima * FURIA_DESDE:
		enojado = true
		modelo.enojarse()
		Sonidos.tocar(self, "sapo_furia")
		get_tree().call_group("camara_accion", "sacudir", 0.3)


func _rapidez() -> float:
	return FURIA_RAPIDEZ if enojado else 1.0


# ---- lo demás

func _rival() -> Arana:
	var arana := get_tree().get_first_node_in_group("aranas") as Arana
	return arana if arana and arana.vida.actual > 0.0 else null


func _quitar_ondas() -> void:
	for onda in get_parent().get_children():
		if onda is OndaRecta or onda is OndaRedonda:
			onda.queue_free()


func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _apuntar(delta: float) -> void:
	var arana := _rival()
	if arana:
		_meta = arana.global_position
		_girar(delta, _meta)


## Gira hacia un lugar y devuelve cuánto le falta. Con la araña encima no gira.
func _girar(delta: float, hacia: Vector3) -> float:
	var d := _plano(hacia - global_position)
	if d.length() < 1.0:
		return 0.0
	rotation.y = rotate_toward(rotation.y, atan2(d.x, d.y), GIRO * delta)
	return absf(angle_difference(rotation.y, atan2(d.x, d.y)))


func _armar_sombra() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * SALTO_APLASTA * 2.0
	_sombra.mesh = plano
	var m := ShaderMaterial.new()
	m.shader = preload("res://jefes/sapo/sombra_salto.gdshader")
	_sombra.material_override = m
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra.top_level = true
	_sombra.hide()
	add_child(_sombra)


## Vencido no ataca más, no recibe golpes ni atrae los cortes, y sus ondas desaparecen.
## Si lo vencen en el aire, primero termina de caer.
func _vencido() -> void:
	_quitar_ondas()
	inflado = false
	for zona: ZonaGolpeable in $Zonas.get_children():
		zona.collision_layer = 0
		zona.remove_from_group("objetivos")
	if _volando:
		return
	ataque = ""
	Sonidos.tocar(self, "sapo_muerte")
	_lengua.guardar()
	modelo.descansar()
