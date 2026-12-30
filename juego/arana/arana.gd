class_name Arana
extends CharacterBody3D
## La araña: recibe hacia dónde ir, se mueve y gira. Las patas se resuelven solas en patas.gd.
## El choque del cuerpo no toca el piso: la altura sale de medir el suelo, así las lomitas no la traban.

@export var velocidad := 4.5
@export var velocidad_correr := 7.5
## Bajo la lluvia del sapo (jefes/sapo/lluvia_sapo.gd): camina, corre y trepa a esta parte de su velocidad, y no
## puede tirar telarañas (la seda mojada no pega).
var mojada := false
const MOJADA := 0.85
@export var aceleracion := 40.0
@export var giro := 11.0
## Si es falso, no lee el teclado: la mueve otro código escribiendo en "direccion".
@export var controlada := true
## En la casa se practica: los golpes se sienten, pero no sacan vida.
@export var practica := false
## Caminando contra una pared se trepa.
@export var trepa_caminando := true
## La ayuda para apuntar el ataque en el aire (AYUDA_CAIDA).
@export var ayuda_caida := true

## Esquivó un golpe rojo de este jefe como había que hacerlo (combate/respuesta.gd).
signal esquivo_rojo(jefe: Node)

## Hacia dónde ir en el mundo (x, z), largo de 0 a 1.
var direccion := Vector2.ZERO
## Quiere correr (dash mantenido: Shift o B; o L3). Corre de verdad mientras le quede estamina: ver _corre().
var corriendo := false
## El enemigo que tiene fijado la cámara, o null. Lo pone camara_arana.gd.
## Mientras haya uno, camina mirándolo; si corre, mira hacia donde corre.
var fijado: Node3D
## Volando enganchada de una telaraña, o cayendo.
var en_aire := false
## Pegada a una pared o al techo, con las patas contra la superficie, después de una telaraña.
## Se suelta con Espacio, con otra telaraña o si la golpean.
var pegada := false
## En las pinzas de alguien, que la lleva (ver agarrar). No hace nada ni recibe golpes hasta que la tiran.
var agarrada := false
var _lanzada := false          # la tiraron: hasta que cae o se engancha no le pegan
var _con_mando := false
## El sombrero del escorpión, si lo lleva puesto.
var sombrero: SombreroArana
## El tambor del sapo, si lo lleva atado a la cola. Se lleva una sola prenda por vez.
var tambor: TamborArana
## Las garras fantasma de la mantis, si las lleva en la espalda. Tampoco van con las otras dos.
var garras: GarrasArana
## El farol del gekko, si lo lleva a la rastra, encadenado al lomo. Va solo, como las otras tres.
var farol: FarolArana
## El obi de Kiyohime, si lo lleva enrollado en el abdomen.
var obi: ObiArana
## El abanico y el cinto de Kuroyama, si los lleva. La katana se vuelve abanico solo al cargar.
var abanico: AbanicoArana

## Frenar y doblar cortan más rápido que arrancar: así al soltar la tecla se queda donde uno quiere.
const FRENADO := 70.0
## Lo que frena cuando no se mueve ella: el envión de un corte, un empujón, la guardia. Más bajo, para
## que el envión y el empujón lleguen igual de lejos que siempre.
const FRENADO_EMPUJE := 22.0
## Si queda apenas metida en algo, sale a lo sumo a esta velocidad, además de la suya (ver _moverse).
const SALIR_DE_ADENTRO := 6.0
## Qué tan rápido gira hacia el fijado o hacia donde pega.
const GIRO_MIRANDO := 16.0
## Recién pasada de un borde, todavía puede saltar por este rato.
const GRACIA_BORDE := 0.10
const VELOCIDAD_ENGANCHE := 18.0
const ACELERACION_ENGANCHE := 130.0
## Yendo por la telaraña, saltar corta el viaje: sigue de largo con el envión que traía (por esta parte),
## sube como un salto (un poco más si iba subiendo, hasta este tope) y en el aire se maneja sin perder
## el envión: apretando para adelante no frena, para atrás frena y vuelve (así cae donde uno quiere).
const ENVION_TELA := 1.1
const ALTO_TELA := 16.0
const CONTROL_ENVION := 12.0
## Hasta cuánto después de caer cuenta que la trajo una telaraña (para el remate de frente).
const CAYO_DE_TELA := 0.4
const FRENO_ENVION := 26.0
## En el aire se puede tirar un dash (uno por vez en el aire; vuelve al tocar el piso, pegarse a una pared o
## engancharse con una telaraña). Gasta estamina como en el piso. Mientras dura no cae, y al terminar sigue
## para ese lado a esta velocidad (o a la que traía, si era más) y empieza a caer.
const SALIDA_DASH_AIRE := 6.0
## Enganchada y tocando algo: si en este rato no se acercó al menos esto, algo le corta el paso y el hilo
## se rompe. No alcanza con mirar la velocidad: contra una repisa vibra rápido sin avanzar.
const HILO_TRABADO := 0.12
## Lo mismo si solo roza algo de costado: más rato, porque dar la vuelta contra una pared también tarda.
const HILO_ROZANDO := 0.35
## Con un bicho grande así de cerca, de su cuerpo al de ella, la tela se le pega pero no la tira: no hay a dónde ir.
const HILO_AL_LADO := 0.9
## Hasta acá, y parada más abajo que donde pegó, la tela la arrima por el piso en vez de subírsela al lomo.
const HILO_ARRIMA := 4.0
const AVANCE_MINIMO := 0.3
const GRAVEDAD := 26.0
## Cuánto pierde de envión por segundo en el aire, si nadie la empuja.
const FRENO_AIRE := 9.0
## Cuánto queda sin poder hacer nada después de un golpe de lleno.
const ATURDIDA := 0.5
## Con la katana levantada camina a esta parte de su velocidad.
const PASO_EN_GUARDIA := 0.3
## Lo mismo mientras carga el ataque.
const PASO_CARGANDO := 0.35
## Comiendo una mosca camina lento y torpe: a esta parte de su velocidad, y arranca, frena y gira a esta otra.
const PASO_COMIENDO := 0.28
const TORPE_COMIENDO := 0.25
## Lo que gasta correr, por segundo: con la barra llena corre unos cinco segundos y medio.
const ESTAMINA_CORRER := 18.0
## El botón del dash (Shift o B): un toque más corto que esto es un dash; mantenido es correr.
const TOQUE_DASH := 0.22
## Con menos que esto no arranca a correr.
const ESTAMINA_ARRANCAR := 10.0
## Radio y alto del choque del cuerpo, para frenar justo antes de la pared o el techo.
const RADIO := 1.55
const ALTO := 2.35
## Si la telaraña pega de costado en algo que termina hasta esta altura más arriba, se sube.
const SUBIDA := 2.0
## Qué tan adentro del borde queda parada.
const ADENTRO := 1.2
## Si el piso queda más abajo que esto, se cae en vez de acomodarse.
const ESCALON := 0.9
## Con qué velocidad se despega del borde al caer.
const SOLTARSE := 6.0
## Cayendo con la katana en alto: por dónde pasa la hoja (ejes de la araña) y a qué distancia
## de ahí tiene que haber alguien para bajar el corte. Si no hay nadie, lo baja al llegar al piso.
const HOJA_CAIDA := Vector3(0, 0.6, 1.9)
const ALCANCE_CAIDA := 1.3
## Lo mismo para clavar al que está abajo: qué tan al costado y qué tan abajo puede estar.
const ANCHO_CLAVADA := 1.5
const ALTO_CLAVADA := 1.2
## Atacando en el aire se corre sola hacia el centro del enemigo que tenga más cerca (o del fijado, un poco
## más lejos). Ayuda, pero no hace todo: solo desde esta distancia de costado, hasta esta velocidad y
## cambiando de a poco. Apretando para el lado contrario no ayuda.
const AYUDA_CAIDA := 5.0
const AYUDA_CAIDA_FIJADO := 7.0
const AYUDA_VELOCIDAD := 8.0
const AYUDA_ACELERACION := 34.0
## A qué distancia adelante del cuerpo baja la hoja al clavar: eso es lo que lleva al centro.
const HOJA_CLAVADA := 1.2
## Si queda trabada encima de un bicho este rato, lo atraviesa hasta tocar el piso.
const TRABADA := 0.12
## Uno largo, en vez de eso, se la sacude de encima: hasta tantas veces.
const SACUDIDAS := 4
## Ayuda para apuntar la telaraña: si en la mira no engancha, prueba a estas distancias de ella
## (en partes del alto de la pantalla).
const AYUDA_MIRA := [0.03, 0.06, 0.1]
## Se queda pegada a paredes y techos si el punto de la telaraña está al menos así de alto sobre el piso.
## Más abajo, llega y cae al piso como antes.
const ALTURA_PEGARSE := 2.0
## Con qué velocidad se despega al soltarse.
const DESPEGUE := 3.0
## Caminando contra una pared (o algo alto), se trepa después de empujar este rato. Pegada, camina por
## la pared y el techo a esta parte de su velocidad: hacia la pared sube, para atrás baja, de costado va
## de costado. En el techo camina como en el piso, dada vuelta.
const EMPUJAR_PARED := 0.12
const TREPAR := 0.8
## Qué tan de frente tiene que ir para treparse (1 es derecho a la pared): hasta unos 37 grados. Más de
## costado se desliza, así no se trepa sin querer peleando cerca de la pared.
const DE_FRENTE := 0.8
## A qué altura del piso agarra la pared al empezar a trepar, y a qué altura la suelta al bajar.
const AGARRA := 1.6
const SUELTA := 1.2
## Colgada pelea como en el piso, sin soltarse (pedido de DrSaper): corta, desvía y hace el dash por la superficie. Para eso
## gira hacia el enemigo que tenga a esta distancia, y se queda así este rato.
const ALCANCE_COLGADA := 7.0
const MIRA_COLGADA := 0.35
## El corte cayendo pega más cuanto más alto venía: a partir de esta altura sobre el piso empieza a
## sumar (un salto común no llega), cada metro más suma esto, y como mucho multiplica por TOPE_CAIDA
## (desde los 7,6 metros).
const CAIDA_DESDE := 2.6
const CAIDA_POR_METRO := 0.2
const TOPE_CAIDA := 2.0
## Encajada: en el aire, queriendo caer, y sin moverse más que esto en este tiempo. Ahí se la saca a un lugar libre.
const ENCAJADA_TIEMPO := 0.45
const ENCAJADA_PASO := 0.06
## Cuánto tiene que pasarse del piso o del vidrio para volver adentro, y hasta dónde se le busca un lugar libre.
const AFUERA := 0.4
const VOLVER_HASTA := 14.0

var _enganchada := false
var _tela_hace := INF           # cuánto lleva en el piso desde que la trajo una telaraña
var _saltando := false
var _envion := false            # saltó en medio de una telaraña: vuela con ese envión hasta caer
var _dash_aire := true          # le queda el dash del aire
var _en_dash_aire := false      # está haciendo el dash del aire
var _antes_del_dash := Vector3.ZERO
var _meta_vuelo := Vector3.ZERO
var _arriba := Vector3.INF      # a dónde pasa después de llegar al borde
var _t_vuelo := 0.0
var _borde := 0.0               # cuánto le queda para saltar después de pasarse de un borde
## Enganchada a un bicho: cuál, y dónde estaba al engancharlo. Si se mueve, la tela se suelta sola.
var _contra: Node3D
var _contra_desde := Vector3.ZERO
var _hueco := Vector3.ZERO      # para qué lado se cae del borde
var _frenada := 0.0
var _cerca := INF               # lo más cerca que estuvo de donde va, y hace cuánto que no se acerca más
var _sin_avanzar := 0.0
var _toco := false              # desde que dejó de acercarse, tocó algo...
var _choco := false             # ... o le chocó de frente
var _trabada := 0.0
var _sacudidas := 0
var _atraviesa: CharacterBody3D  # el bicho en el que se había trabado, hasta caer al piso
var _ayuda_lista := false       # ya pegó o ya tocó a alguien en esta caída: no se corre más
var _pegable := false           # este enganche termina pegada a la superficie
var _cima := 0.0                # lo más alto que estuvo desde que dejó el piso (o la pared)
var _pared := Transform3D.IDENTITY  # dónde quedan las patas: el medio del cuerpo en el punto, panza contra la superficie
var _punto_pared := Vector3.ZERO   # el medio del cuerpo sobre la superficie donde está pegada
var _normal_pared := Vector3.UP
var _empuje := 0.0                 # cuánto hace que camina contra una pared
var _sigue_dir := Vector3.ZERO      # al pasar de una superficie a otra, hacia dónde sigue
var _sigue_entrada := Vector2.ZERO  # ... mientras se apriete esta misma dirección
## En la pared, con la cabeza para abajo: entró bajando desde el techo. Ahí adelante es bajar.
var _cabeza_abajo := false
var _frente_colgada := Vector3.ZERO  # peleando colgada, para dónde mira sobre la superficie
var _mirando_colgada := 0.0          # cuánto le queda mirando para ahí

@onready var patas: PatasArana = $Patas
@onready var katana: KatanaArana = $Katana
@onready var telarana: TelaranaArana = $Telarana
@onready var desvio: DesvioArana = $Desvio
@onready var salto: SaltoArana = $Salto
@onready var vida: Vida = $Vida
@onready var estamina: EstaminaArana = $Estamina
@onready var seda: SedaArana = $Seda
@onready var moscas: MoscasArana = $Moscas
## El golpe fuerte contra un jefe que perdió la postura.
var remate := RemateArana.new()
## Lo que hace al quedarse sin vida.
var muerte := MuerteArana.new()

var _mira := Vector2.ZERO      # hacia dónde sale el golpe o la telaraña
var _mirando := 0.0            # cuánto falta para volver a mirar hacia donde camina
var _aturdida := 0.0
var _corriendo := false        # está corriendo de verdad
var _dash_lleva := -1.0       # cuánto lleva apretado el botón del dash, -1 si está suelto
var _dash_ya := false          # este toque del dash ya salió (en el aire, al apretar)
var _giro_ataque := INF       # hacia dónde girar de golpe para el próximo ataque (ver _apuntar_ataque)
var _giro_ataque_vence := 0.0
var _sin_aire := false         # se quedó sin estamina corriendo: hasta que suelte no vuelve a correr
var _quieta_en_aire := 0.0     # cuánto hace que está en el aire sin poder moverse (encajada)
var _lugar_en_aire := Vector3.ZERO
var _aviso_inmortal: Label     # solo la que maneja el jugador: abajo a la derecha, para no olvidarse de que está prendido
var _choque_piso: CylinderShape3D
var _choque_aire := ConvexPolygonShape3D.new()


func _ready() -> void:
	add_to_group("aranas")
	add_child(remate)
	muerte.arana = self
	add_child(muerte)
	_armar_choque_aire()
	katana.cortando.connect(_impulsar)
	katana.filo.impacto.connect(func(_z: ZonaGolpeable, _g: Golpe) -> void: _ayuda_lista = true)
	telarana.pegada.connect(_enganchar)
	vida.defensa = _defender
	desvio.desvio.connect(func(_g: Golpe) -> void: estamina.sumar(EstaminaArana.DESVIO))  # el parry da aire
	desvio.desvio.connect(func(_g: Golpe) -> void: katana.juntar_viento())
	salto.salto.connect(_saltar)
	salto.esquive.connect(_esquivar)
	salto.estamina = estamina
	katana.estamina = estamina
	if controlada:
		_poner_barra()
	actualizar_inmortal()
	if controlada:
		llevar_sombrero(Progreso.sombrero_puesto())
		llevar_tambor(Progreso.tambor_puesto())
		llevar_garras(Progreso.garras_puestas())
		llevar_farol(Progreso.farol_puesto())
		llevar_obi(Progreso.obi_puesto())
		llevar_abanico(Progreso.abanico_puesto())
	vida.suena = "golpe_arana"
	vida.golpeada.connect(_al_golpear)
	vida.agotada.connect(func() -> void: Sonidos.tocar(self, "muerte_arana"))


func _physics_process(delta: float) -> void:
	if controlada:
		_leer_controles()
	if agarrada:
		if remate.activo():
			remate.actualizar(delta)
		if agarrada:
			_estar_agarrada(delta)
			return
	if vida.actual <= 0.0:
		_estar_muerta(delta)
		return
	if muerte.activa:  # le devolvieron la vida
		muerte.revivir()
	remate.esperar(delta)
	if agarrada:
		return
	if _enganchada:
		_tela_hace = 0.0
	elif pegada:
		_tela_hace = INF
	elif not en_aire:
		_tela_hace += delta
	_lanzada = _lanzada and en_aire and not _enganchada and not pegada
	var d := direccion.limit_length(1.0)
	_aturdida -= delta
	_borde -= delta
	if pegada and not aturdida():
		_moverse_colgada(delta, d)
	elif trepa_caminando and not en_aire and not aturdida() and not salto.esquivando() and not katana.atacando() and not moscas.comiendo():
		_probar_trepar(delta, d)
	else:
		_empuje = 0.0
	estamina.actualizar(delta)
	seda.actualizar(delta)
	salto.actualizar(delta, not aturdida() and (not en_aire or ((_borde > 0.0 or _enganchada) and salto.quiere_saltar()) or _puede_dash_aire() or pegada and salto.quiere_esquivar()) and not katana.en_corte() and not moscas.comiendo())
	var esquivando := salto.esquivando()
	if _en_dash_aire and not esquivando:
		_terminar_dash_aire()
	desvio.actualizar(delta, not aturdida() and (not en_aire or pegada) and not esquivando and not moscas.comiendo())
	moscas.actualizar(delta, not aturdida() and (not en_aire or pegada) and not esquivando and not katana.atacando() and not desvio.ocupado())
	var comiendo := moscas.comiendo()
	katana.bloqueada = desvio.ocupado() or aturdida() or esquivando or comiendo
	var cae := en_aire and not pegada
	katana.colgada = pegada
	katana.en_aire = cae
	_cima = maxf(_cima, global_position.y) if cae else global_position.y
	katana.fuerza_caida = fuerza_de_caida()
	katana.hacia_abajo = cae and katana.atacando() and _alguien_abajo()
	katana.esperar = cae and not katana.hacia_abajo and not _llega_el_corte()
	katana.actualizar(delta)
	if katana.atacando():
		if not en_aire:
			d *= PASO_CARGANDO if katana.cargando else 0.2
		desvio.bajar()
		if katana.golpe == KatanaArana.RETUMBO:  # se inclina adelante con la cola en alto, y al pegar se sienta
			patas.perfilar(0.0, -0.22 * katana.cola(), 0.06)
		elif katana.golpe == KatanaArana.FAROLAZO:  # acompaña el coletazo con todo el cuerpo, agachada
			patas.perfilar(0.28 * katana.coletazo(), 0.10, 0.16)
		elif katana.golpe == KatanaArana.DESATA:  # se agacha, y se estira para arriba mientras la tela la rodea
			patas.perfilar(0.0, 0.16 - 0.34 * katana.alzada(), 0.22 - 0.34 * katana.alzada())
		elif katana.golpe == KatanaArana.VENDAVAL:  # plantada en cuclillas, como él; al soltar se estira con el abanicazo
			patas.perfilar(0.0, 0.16 - 0.22 * katana.abanicazo(), 0.30 - 0.18 * katana.abanicazo())
		elif katana.cargando:  # se agazapa a medida que junta fuerza
			patas.perfilar(0.0, 0.20 * katana.carga(), 0.05 + 0.20 * katana.carga())
		else:
			patas.enderezar()
	elif aturdida() or esquivando or pegada:
		d = Vector2.ZERO
	elif comiendo:
		d *= PASO_COMIENDO
	elif desvio.activo():
		d *= PASO_EN_GUARDIA
	if not pegada:  # trepada lo ve _trepar()
		_corriendo = _corre(delta, d)
	var meta := Vector3(d.x, 0, d.y) * (velocidad_correr if _corriendo else velocidad) * (MOJADA if mojada else 1.0)
	if pegada:
		velocity = Vector3.ZERO
	elif _en_dash_aire:
		velocity = _base_dash_aire() + salto.velocidad()  # sin caer, sumado a lo que traía
	elif en_aire:
		_volar(delta, meta)
	elif esquivando:
		velocity = salto.velocidad()
	else:
		velocity = Vector3(velocity.x, 0, velocity.z).move_toward(meta, _cambio(meta) * delta)
	_giro_ataque_vence -= delta
	if _giro_ataque != INF and not katana.en_corte() and vida.actual > 0.0:
		rotation.y = _giro_ataque
		mirar_hacia(Vector2(sin(_giro_ataque), cos(_giro_ataque)))
		_giro_ataque = INF
	elif _giro_ataque_vence <= 0.0:
		_giro_ataque = INF
	_mirando -= delta
	if (not katana.atacando() or katana.cargando) and _mirando <= 0.0:
		_mira = Vector2.ZERO
		if is_instance_valid(fijado) and vida.actual > 0.0 and not (_corriendo and d.length() > 0.05):
			var f := donde_esta_el_fijado() - global_position
			if Vector2(f.x, f.z).length() > 0.8:
				_mira = Vector2(f.x, f.z).normalized()
	if _mira != Vector2.ZERO:
		d = _mira
	if d.length() > 0.05 and katana.puede_girar():
		var rapidez := (GIRO_MIRANDO if _mira != Vector2.ZERO else giro) * (TORPE_COMIENDO if comiendo else 1.0)
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.y), 1.0 - exp(-rapidez * delta))
	_moverse(delta)
	var movida := _no_quedar_atrapada(delta)
	var suelo := patas.altura_del_suelo()
	if movida:
		pass  # recién la sacaron de donde estaba: lo que tenía abajo ya no es su piso
	elif en_aire:
		_revisar_llegada(delta, suelo)
	elif position.y - patas.suelo_debajo() > ESCALON:
		if not salto.quiere_saltar():
			salto.cortar()
		en_aire = true
		_borde = GRACIA_BORDE
		_hueco = Vector3(velocity.x, 0, velocity.z).normalized()
	else:
		position.y = lerpf(position.y, suelo + (salto.altura() if esquivando else 0.0), 1.0 - exp(-(40.0 if esquivando else 12.0) * delta))
	_bajo_la_tapa()  # la llegada al piso no la puede dejar parada arriba de la tapa
	if patas.en_aire and not en_aire and not esquivando:
		patas.aterrizar(0.35)
	patas.en_aire = en_aire or esquivando
	patas.pegada = pegada
	patas.pared = _pared
	patas.cola_alta = katana.cola()
	patas.cola_al_costado = katana.coletazo()
	patas.actualizar(delta, get_real_velocity(), katana.pose(), katana.torso())
	katana.despues_de_mover(patas.katana_en_mundo)
	moscas.despues_de_mover(patas.mano_en_mundo)


## Nunca queda arriba de la tapa del terrario ni encajada en el aire entre dos cosas (como entre la lámpara y el
## techo): si pasa, vuelve adentro o al lugar libre más cercano, y sigue cayendo.
func _no_quedar_atrapada(delta: float) -> bool:
	if _volver_adentro() or _bajo_la_tapa():
		return true
	if not en_aire or pegada or _enganchada:
		_quieta_en_aire = 0.0
		_lugar_en_aire = global_position
		return false
	if global_position.distance_to(_lugar_en_aire) > ENCAJADA_PASO:
		_quieta_en_aire = 0.0
		_lugar_en_aire = global_position
		return false
	_quieta_en_aire += delta
	if _quieta_en_aire < ENCAJADA_TIEMPO:
		return false
	_quieta_en_aire = 0.0
	var libre := _lugar_libre_cerca()
	_lugar_en_aire = global_position
	if not libre.is_finite():
		return false
	global_position = libre
	velocity = Vector3(0, minf(velocity.y, 0.0), 0)
	_lugar_en_aire = global_position
	return true


## Si algo la metió abajo del piso o del otro lado del vidrio, la vuelve al piso, en el lugar libre más cercano:
## de afuera no se puede salir sola. Devuelve si la movió.
func _volver_adentro() -> bool:
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	if not terrario:
		return false
	var zona := Terrario.INTERIOR
	var p := terrario.to_local(global_position)
	var hundida := p.y < zona.position.y - AFUERA
	if not hundida and p.x > zona.position.x - AFUERA and p.x < zona.end.x + AFUERA \
			and p.z > zona.position.z - AFUERA and p.z < zona.end.z + AFUERA:
		return false
	if hundida:
		p.y = zona.position.y
	p.y = minf(p.y, zona.end.y - ALTO - 0.1)
	soltarse()
	telarana.cortar()
	salto.cortar()
	_enganchada = false
	_saltando = false
	_envion = false
	global_position = _libre_alrededor(_lejos_del_vidrio(terrario.to_global(p)) + Vector3.UP * 0.1)
	velocity = Vector3.ZERO
	en_aire = true
	_lugar_en_aire = global_position
	return true


## El lugar más cercano a esa altura donde entra el cuerpo, sin pasarse del vidrio. Si no hay, el mismo.
func _libre_alrededor(lugar: Vector3) -> Vector3:
	var choque: CollisionShape3D = $Choque
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	var radio := 0.0
	while radio <= VOLVER_HASTA:
		for k in 1 if radio == 0.0 else 16:
			var otro := _lejos_del_vidrio(lugar + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 16.0) * radio)
			q.transform = Transform3D(global_basis, otro + global_basis * choque.position)
			if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return otro
		radio += 1.0
	return lugar


## Si algo que recién apareció la agarró adentro (la estatua del sapo), la corre al lugar libre más cercano.
func salir_de_adentro(cosa: CollisionObject3D) -> void:
	var choque: CollisionShape3D = $Choque
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.transform = choque.global_transform
	q.collision_mask = cosa.collision_layer
	q.exclude = [get_rid()]
	for r in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if r.collider == cosa:
			soltarse()
			var lugar := global_position
			lugar.y = minf(lugar.y, cosa.global_position.y + 0.1)
			colocar(_libre_alrededor(lugar))
			return


## Si quedó arriba de la tapa del terrario (o metida en ella), la vuelve adentro, cayendo. Devuelve si la movió.
func _bajo_la_tapa() -> bool:
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	if not terrario or pegada:
		return false
	var p := terrario.to_local(global_position)
	var techo := Terrario.INTERIOR.end.y
	if p.y <= techo - 0.3 or p.y > techo + 6.0 or not Terrario.INTERIOR.grow(2.0).has_point(Vector3(p.x, Terrario.INTERIOR.get_center().y, p.z)):
		return false
	p.y = techo - ALTO - 0.1
	global_position = _lejos_del_vidrio(terrario.to_global(p))
	velocity = Vector3(0, minf(velocity.y, 0.0), 0)
	en_aire = true
	patas.en_aire = true
	_lugar_en_aire = global_position
	return true


## El lugar libre más cercano para el cuerpo, primero hacia abajo y después alrededor. INF si no hay.
func _lugar_libre_cerca() -> Vector3:
	var choque: CollisionShape3D = $Choque
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	q.margin = 0.05
	var espacio := get_world_3d().direct_space_state
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	var adentro := Terrario.INTERIOR.grow(-RADIO)
	var centro := global_position + global_basis * choque.position
	for radio: float in [0.0, 1.0, 2.0, 3.0, 4.5]:
		var vueltas := 1 if radio == 0.0 else 12
		for bajada: float in [0.6, 1.5, 3.0, 0.0]:
			for k in vueltas:
				var a := TAU * k / vueltas
				var lugar := global_position + Vector3(cos(a) * radio, -bajada, sin(a) * radio)
				if terrario:  # nunca del otro lado del vidrio
					var p := terrario.to_local(lugar)
					if p.x < adentro.position.x or p.x > adentro.end.x or p.z < adentro.position.z or p.z > adentro.end.z:
						continue
				q.transform = Transform3D(global_basis, lugar + global_basis * choque.position)
				if not espacio.intersect_shape(q, 1).is_empty():
					continue
				# y que se llegue de donde está sin atravesar nada
				var r := PhysicsRayQueryParameters3D.create(centro, lugar + global_basis * choque.position, collision_mask)
				r.exclude = [get_rid()]
				if espacio.intersect_ray(r).is_empty():
					return lugar
	return Vector3.INF


## El mismo cilindro del choque, pero de 12 lados, para cuando está en el aire. Con el cilindro de Godot la araña
## se quedaba clavada contra el techo, y una pieza muy larga (la rama) la empujaba varios metros. En el piso
## sigue el de siempre: ahí anda bien y resbala parejo contra las cosas.
func _armar_choque_aire() -> void:
	_choque_piso = ($Choque as CollisionShape3D).shape
	var puntos := PackedVector3Array()
	for i in 12:
		var borde := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0) * _choque_piso.radius
		puntos.append(borde + Vector3.UP * _choque_piso.height / 2.0)
		puntos.append(borde + Vector3.DOWN * _choque_piso.height / 2.0)
	_choque_aire.points = puntos


## Rozando un farol, un cactus, un risco o al escorpión, a Godot a veces se le va la mano al separarla: por
## medio centímetro que se metió la corría hasta 1,7 m de golpe. Así sale igual, pero de a poco. Y parada en
## el piso, una roca que le queda encima no la puede hundir.
func _moverse(delta: float) -> void:
	var choque: CollisionShape3D = $Choque
	if en_aire:
		choque.shape = _choque_aire
	else:
		choque.shape = _choque_piso
	var antes := global_position
	var tope := (velocity.length() + SALIR_DE_ADENTRO) * delta
	move_and_slide()
	global_position = antes + (global_position - antes).limit_length(tope)
	if not en_aire:
		global_position.y = maxf(global_position.y, antes.y)
		for i in get_slide_collision_count():  # un cuerpo largo que le pasa por encima la corre para el costado, no la levanta
			var contra := get_slide_collision(i).get_collider()
			if contra and contra.has_method("resbala_para"):
				var lado: Vector3 = contra.resbala_para(global_position, Vector3.ZERO)
				global_position += lado.normalized() * (global_position.y - antes.y)
				global_position.y = antes.y
				break


## Cuánto puede cambiar la velocidad por segundo, caminando por el piso.
func _cambio(meta: Vector3) -> float:
	if moscas.comiendo():
		return FRENADO_EMPUJE * TORPE_COMIENDO
	if katana.atacando() or aturdida() or desvio.activo():
		return FRENADO_EMPUJE
	var va := Vector3(velocity.x, 0, velocity.z)
	var frena := meta.length() < va.length() - 0.1
	var dobla := va.length() > 0.5 and va.normalized().dot(meta.normalized()) < 0.7
	return FRENADO if frena or dobla else aceleracion


## Si en este paso corre, y gasta la estamina. Quieta, defendiendo, atacando o comiendo no corre.
## En el aire no gasta: saltando con el dash mantenido llega más lejos, como siempre, salvo que se haya quedado sin aire.
func _corre(delta: float, d: Vector2) -> bool:
	if not corriendo:
		_sin_aire = false
		return false
	if en_aire and not pegada:
		return not _sin_aire
	if _sin_aire or d.length() < 0.05 or katana.atacando() or desvio.activo() or moscas.comiendo():
		return false
	if not _corriendo and not estamina.alcanza(ESTAMINA_ARRANCAR):
		return false
	_sin_aire = not estamina.gastar(ESTAMINA_CORRER * delta)
	return not _sin_aire


## No pierde vida si está practicando en la casa o si se prendió Inmortal en Opciones (solo la que maneja el jugador).
func actualizar_inmortal() -> void:
	var elegido := controlada and Ajustes.valor("inmortal") > 0.0
	vida.inmortal = practica or elegido
	if _aviso_inmortal:
		_aviso_inmortal.visible = elegido


func _poner_barra() -> void:
	var capa := CanvasLayer.new()
	capa.name = "Pantalla"
	var barra := BarraEstamina.new()
	barra.agregar(seda, Color(0.52, 0.62, 0.70), SedaArana.TELARANA, BarraEstamina.Dibujo.OVILLO)
	barra.agregar(estamina, Color(0.70, 0.56, 0.28), EstaminaArana.DASH, BarraEstamina.Dibujo.RAYO)
	var quedan := MoscasPantalla.new()
	quedan.moscas = moscas
	var hoja := VidaPantalla.new()
	hoja.vida = vida
	for parte: Control in [quedan, barra, hoja]:
		capa.add_child(parte)
	var version := Label.new()
	version.text = Version.TEXTO
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.add_theme_font_size_override("font_size", 16)
	version.add_theme_color_override("font_color", Color(1, 0.97, 0.88, 0.85))
	version.add_theme_color_override("font_outline_color", Color(0.106, 0.071, 0.094))
	version.add_theme_constant_override("outline_size", 6)
	version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(version)
	_aviso_inmortal = Label.new()
	_aviso_inmortal.text = "INMORTAL"
	_aviso_inmortal.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	_aviso_inmortal.offset_top -= 24.0
	_aviso_inmortal.offset_bottom -= 24.0
	_aviso_inmortal.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_aviso_inmortal.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_aviso_inmortal.add_theme_font_size_override("font_size", 16)
	_aviso_inmortal.add_theme_color_override("font_color", Color(0.93, 0.76, 0.40))
	_aviso_inmortal.add_theme_color_override("font_outline_color", Color(0.106, 0.071, 0.094))
	_aviso_inmortal.add_theme_constant_override("outline_size", 6)
	_aviso_inmortal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_aviso_inmortal)
	if OS.has_feature("web"):  # en el navegador muestra también los cuadros por segundo, para saber cómo anda
		var reloj := Timer.new()
		reloj.wait_time = 0.5
		reloj.autostart = true
		reloj.timeout.connect(func() -> void: version.text = "%s  %d fps" % [Version.TEXTO, Engine.get_frames_per_second()])
		capa.add_child(reloj)
	add_child(capa)
	add_child(MenuPausa.new())


## Cuánto multiplica el corte en el aire: según desde qué altura sobre el piso viene cayendo.
func fuerza_de_caida() -> float:
	if not en_aire:
		return 1.0
	return clampf(1.0 + CAIDA_POR_METRO * (_cima - patas.suelo_debajo() - CAIDA_DESDE), 1.0, TOPE_CAIDA)


## Se pone o se saca el sombrero del escorpión. Con él, el ataque cargado se puede volver aguijón.
func llevar_sombrero(si: bool) -> void:
	if si == (sombrero != null):
		return
	_dejar_prenda()
	if si:
		sombrero = SombreroArana.poner(patas.esqueleto)
		katana.venenosa = true


## Se ata o se saca el tambor del sapo. Con él, el ataque cargado se puede volver coletazo.
func llevar_tambor(si: bool) -> void:
	if si == (tambor != null):
		return
	_dejar_prenda()
	if si:
		tambor = TamborArana.poner(patas.esqueleto)
		tambor.arana = self
		katana.con_tambor = true


## Se pone o se saca las garras fantasma de la mantis. Con ellas, el ataque cargado se puede volver ráfaga.
func llevar_garras(si: bool) -> void:
	if si == (garras != null):
		return
	_dejar_prenda()
	if si:
		garras = GarrasArana.poner(patas.esqueleto)
		garras.arana = self
		katana.con_garras = true


## Se cuelga o se saca el farol del gekko. Con él, el ataque cargado se puede volver farolazo.
func llevar_farol(si: bool) -> void:
	if si == (farol != null):
		return
	_dejar_prenda()
	if si:
		farol = FarolArana.poner(patas.esqueleto)
		farol.arana = self
		katana.con_farol = true


## Se enrolla o se saca el obi de Kiyohime. Con él, mantener el ataque cargado se lo ata a la katana.
func llevar_obi(si: bool) -> void:
	if si == (obi != null):
		return
	_dejar_prenda()
	if si:
		obi = ObiArana.poner(patas.esqueleto)
		obi.arana = self
		katana.con_obi = true


## Se ata o se saca el cinto de Kuroyama. Con él, seguir cargando vuelve la katana abanico, y suelta el Vendaval.
func llevar_abanico(si: bool) -> void:
	if si == (abanico != null):
		return
	_dejar_prenda()
	if si:
		abanico = AbanicoArana.poner(patas.esqueleto)
		abanico.arana = self
		katana.con_abanico = true


## Se saca lo que lleve puesto: va una sola prenda por vez.
func _dejar_prenda() -> void:
	for prenda: Node in [sombrero, tambor, garras, farol, obi, abanico]:
		if prenda:
			prenda.queue_free()
	sombrero = null
	tambor = null
	garras = null
	farol = null
	obi = null
	abanico = null
	katana.venenosa = false
	katana.con_tambor = false
	katana.con_garras = false
	katana.con_farol = false
	katana.con_obi = false
	katana.con_abanico = false


## Dónde queda en el mundo cada prenda puesta, la tenga o no.
func lugar_sombrero() -> Transform3D:
	return _lugar_puesto("cuerpo", SombreroArana.lugar())


func lugar_tambor() -> Transform3D:
	return _lugar_puesto("abdomen", TamborArana.lugar())


func lugar_garras() -> Transform3D:
	return _lugar_puesto("cuerpo", GarrasArana.lugar())


func lugar_farol() -> Transform3D:
	return _lugar_puesto("abdomen", FarolArana.lugar())


func lugar_obi() -> Transform3D:
	return _lugar_puesto("abdomen", ObiArana.lugar())


func lugar_abanico() -> Transform3D:
	return _lugar_puesto("abdomen", AbanicoArana.lugar())


## Lleva un lugar del modelo en descanso a donde está ahora ese hueso.
func _lugar_puesto(hueso: String, lugar: Transform3D) -> Transform3D:
	var sk := patas.esqueleto
	var h := sk.find_bone(hueso)
	return sk.global_transform * sk.get_bone_global_pose(h) * sk.get_bone_global_rest(h).affine_inverse() * lugar


func con_mando() -> bool:
	return _con_mando


func mirar_hacia(d: Vector2) -> void:
	_mira = d.normalized()
	_mirando = 0.3


func aturdida() -> bool:
	return _aturdida > 0.0


## Un golpe pasó, entero o frenado: la empuja para atrás. Entero, además la aturde.
func _al_golpear(golpe: Golpe) -> void:
	var frenado := golpe.resultado == Golpe.Resultado.GUARDIA
	if vida.actual <= 0.0:
		muerte.golpe = golpe
	var empuje := -global_basis.z
	if golpe.autor is Node3D:
		empuje = global_position - (golpe.autor as Node3D).global_position
	empuje.y = 0.0
	if frenado and pegada:  # con la katana levantada aguanta colgada
		return
	soltarse()
	velocity += empuje.normalized() * (3.0 if frenado else 6.0) * golpe.fuerza
	if frenado:
		return
	if vida.actual > 0.0:
		Sonidos.tocar(self, "herida")
	katana.cancelar()
	katana.cortar_seguidos()
	katana.perder_viento()
	moscas.cortar()
	desvio.perder(golpe)
	salto.cortar()
	_aturdida = ATURDIDA
	patas.cabecear(0.45)


## Pone a la araña en un lugar, parada y sin nada en curso.
func colocar(lugar: Vector3) -> void:
	remate.jefe = null
	rotation = Vector3(0, rotation.y, 0)
	_tela_hace = INF
	_dejar_de_atravesar()
	global_position = lugar
	velocity = Vector3.ZERO
	agarrada = false
	_lanzada = false
	en_aire = false
	_reiniciar_vuelo()
	pegada = false
	patas.en_aire = false
	patas.pegada = false
	salto.cortar()
	telarana.cortar()
	moscas.cortar()
	estamina.llenar()
	_sin_aire = false
	seda.llenar()
	patas.apoyar()


## Una escena la lleva caminando hasta ese lugar, sin chocar con nada (con su _physics_process apagado). rumbo es hacia
## dónde mira; ladeo y agache, cómo pone el cuerpo.
func caminar_a(delta: float, lugar: Vector3, rumbo: float, ladeo := 0.0, agache := 0.0) -> void:
	var paso := lugar - global_position
	velocity = Vector3(paso.x, 0, paso.z) / delta
	global_position = Vector3(lugar.x, global_position.y, lugar.z)
	rotation.y = lerp_angle(rotation.y, rumbo, 1.0 - exp(-giro * delta))
	position.y = lerpf(position.y, patas.altura_del_suelo(), 1.0 - exp(-12.0 * delta))
	patas.en_aire = false
	patas.pegada = false
	patas.perfilar(ladeo, 0.0, agache)
	katana.bloqueada = true
	katana.actualizar(delta)
	patas.cola_alta = katana.cola()
	patas.cola_al_costado = katana.coletazo()
	patas.actualizar(delta, velocity, katana.pose(), katana.torso())
	katana.despues_de_mover(patas.katana_en_mundo)
	moscas.despues_de_mover(patas.mano_en_mundo)


## Una escena la baja del techo (bajada.gd, con su _physics_process apagado): solo el dibujo, según patas.pared.
func descolgar(delta: float) -> void:
	velocity = Vector3.ZERO
	katana.bloqueada = true
	katana.actualizar(delta)
	patas.en_aire = false
	patas.pegada = false
	patas.cola_alta = katana.cola()
	patas.cola_al_costado = katana.coletazo()
	patas.actualizar(delta, Vector3.ZERO, katana.pose(), katana.torso())
	katana.despues_de_mover(patas.katana_en_mundo)
	moscas.despues_de_mover(patas.mano_en_mundo)


## Termina cualquier salto, telaraña o dash del aire, y le devuelve el dash.
func _reiniciar_vuelo() -> void:
	_enganchada = false
	_saltando = false
	_envion = false
	_dash_aire = true
	_en_dash_aire = false


## Sin vida: no responde más. Sigue con el envión del golpe, cae si estaba en el aire, y lo demás lo hace muerte.gd.
func _estar_muerta(delta: float) -> void:
	if not muerte.activa:
		soltarse()
		_dejar_de_atravesar()
		telarana.cortar()
		moscas.cortar()
		salto.cortar()
		desvio.bajar()
		katana.cancelar()
		_reiniciar_vuelo()
		direccion = Vector2.ZERO
		_corriendo = false
		muerte.empezar()
	if en_aire:
		var plano := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, 5.0 * delta)
		velocity = Vector3(plano.x, velocity.y - GRAVEDAD * delta, plano.z)
	else:
		velocity = Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, FRENADO_EMPUJE * delta)
	_moverse(delta)
	if not _no_quedar_atrapada(delta):
		if en_aire:
			_revisar_llegada(delta, patas.altura_del_suelo())
		elif position.y - patas.suelo_debajo() > ESCALON:
			en_aire = true
			_hueco = Vector3(velocity.x, 0, velocity.z).normalized()
		else:
			position.y = lerpf(position.y, patas.altura_del_suelo(), 1.0 - exp(-12.0 * delta))
	katana.bloqueada = true
	katana.actualizar(delta)  # para que se apague lo que estaba cargando
	muerte.actualizar(delta)


# ---- que la agarren

func agarrar() -> void:
	soltarse()
	_dejar_de_atravesar()
	telarana.cortar()
	agarrada = true
	en_aire = true
	_reiniciar_vuelo()
	_borde = 0.0
	velocity = Vector3.ZERO


## Quien la tiene la pone en su lugar en cada paso.
func llevar(lugar: Vector3) -> void:
	global_position = lugar


## La tira. "de" es quien la tenía: hasta que cae no choca con él, y si va a salvo, nadie le pega.
func lanzar(vuelo: Vector3, de: CharacterBody3D, a_salvo := true) -> void:
	agarrada = false
	_lanzada = a_salvo
	velocity = vuelo
	if de:
		_atraviesa = de
		add_collision_exception_with(de)
	_aturdida = ATURDIDA


## Termina en el piso, de pie, sin que la tiren.
func bajar(lugar: Vector3) -> void:
	agarrada = false
	global_position = lugar
	velocity = Vector3.ZERO
	en_aire = false
	_aturdida = 0.0
	_reiniciar_vuelo()
	patas.en_aire = false
	patas.apoyar()
	patas.aterrizar(0.9)


## El piso debajo de ese punto, si la araña entra ahí y no hay nada en el medio desde donde está; si no, INF.
## Con "igual", el lugar libre más cercano.
func lugar_para_caer(lugar: Vector3, igual := false) -> Vector3:
	var adentro := _lejos_del_vidrio(lugar)
	if not igual and adentro.distance_to(lugar) > 0.05:
		return Vector3.INF
	adentro.y = _piso_bajo(adentro + Vector3.UP) + 0.1
	var libre := _libre_alrededor(adentro)
	if igual:
		return libre
	if libre != adentro or not _rayo(global_position + Vector3.UP * 2.0, adentro + Vector3.UP * 2.0).is_empty():
		return Vector3.INF
	return adentro


func _estar_agarrada(delta: float) -> void:
	_aturdida = ATURDIDA
	estamina.actualizar(delta)
	seda.actualizar(delta)
	katana.bloqueada = true
	katana.actualizar(delta)
	patas.en_aire = true
	patas.pegada = false
	patas.cola_alta = katana.cola()
	patas.cola_al_costado = katana.coletazo()
	patas.actualizar(delta, Vector3.ZERO, katana.pose(), katana.torso())
	katana.despues_de_mover(patas.katana_en_mundo)
	moscas.despues_de_mover(patas.mano_en_mundo)


# ---- saltar y esquivar

func _saltar() -> void:
	Sonidos.tocar(self, "salto")
	katana.cancelar()
	desvio.bajar()
	en_aire = true
	_borde = 0.0
	_saltando = true
	if _enganchada:  # corta el viaje por la telaraña y sale volando con lo que traía
		telarana.soltar()
		_enganchada = false
		_pegable = false
		_arriba = Vector3.INF
		_contra = null
		_envion = true
		var plano := Vector3(velocity.x, 0, velocity.z) * ENVION_TELA
		velocity = Vector3(plano.x, minf(maxf(velocity.y, 0.0) * 0.5 + SaltoArana.IMPULSO, ALTO_TELA), plano.z)
		return
	velocity = Vector3(velocity.x * SaltoArana.AVANCE, SaltoArana.IMPULSO, velocity.z * SaltoArana.AVANCE)


## La trajo una telaraña: viene, sigue en el aire o recién cayó.
func por_tela() -> bool:
	return _tela_hace < CAYO_DE_TELA


## Va por la telaraña, o el hilo está por enganchar.
func viene_por_tela() -> bool:
	return _enganchada or telarana.tirando() or por_tela() and en_aire


## Saltó de la telaraña y todavía no tocó nada.
func en_envion() -> bool:
	return _envion


## Sigue mirando a quien tiene cerca, así cae lista para pegar.
func _esquivar() -> void:
	Sonidos.tocar(self, "dash")
	katana.cancelar()
	desvio.bajar()
	katana.apuntar()
	if en_aire and not pegada:
		_dash_aire = false
		_en_dash_aire = true
		_antes_del_dash = Vector3(velocity.x, 0, velocity.z)


## En el aire, sin telaraña ni pared, con el dash del aire sin usar y un dash pedido.
func _puede_dash_aire() -> bool:
	return en_aire and _dash_aire and not _enganchada and not pegada and salto.quiere_esquivar()


## Lo que traía y el dash no anula: lo de costado y lo que iba para el mismo lado (lo de para atrás lo corta).
func _base_dash_aire() -> Vector3:
	var lado := salto.lado()
	return _antes_del_dash - lado * minf(_antes_del_dash.dot(lado), 0.0)


func _terminar_dash_aire() -> void:
	_en_dash_aire = false
	if not en_aire:
		return
	var lado := salto.lado()
	var hacia := _antes_del_dash.dot(lado)
	var plano := _antes_del_dash - lado * hacia + lado * maxf(SALIDA_DASH_AIRE, hacia)
	velocity = Vector3(plano.x, 0, plano.z)


## Le queda el dash del aire.
func tiene_dash_aire() -> bool:
	return _dash_aire


func _defender(golpe: Golpe) -> Golpe.Resultado:
	if agarrada or _lanzada:
		return Golpe.Resultado.IGNORADO
	if salto.a_salvo() and golpe.desviable and not golpe.pasa_el_dash:
		return Golpe.Resultado.IGNORADO
	return desvio.defender(golpe)


# ---- telaraña: engancharse, volar y caer

func _enganchar(punto: Vector3, normal: Vector3, contra: Node3D) -> void:
	if contra is CharacterBody3D and normal.y > -0.5:
		var hacia_ella := (global_position - punto) * Vector3(1, 0, 1)
		var lejos := hacia_ella.length()
		var sube := punto.y - global_position.y
		if lejos < RADIO + HILO_AL_LADO and absf(sube) < ALTO:
			telarana.soltar()
			return
		if lejos < HILO_ARRIMA and sube > 0.0 and sube < ALTO:
			normal = hacia_ella / lejos
	_dejar_de_atravesar()
	pegada = false
	_arriba = Vector3.INF
	if absf(normal.y) <= 0.5 and not contra is CharacterBody3D:
		var cabe := _bajo_el_techo(punto, normal)
		punto = cabe[0]
		normal = cabe[1]
	if normal.y <= 0.5 and not contra is CharacterBody3D:
		punto = _fuera_del_rincon(punto, normal)
	if normal.y > 0.5:
		_meta_vuelo = punto
	elif normal.y < -0.5:
		_meta_vuelo = punto + Vector3.DOWN * ALTO
	else:
		_meta_vuelo = punto + normal * RADIO + Vector3.DOWN
		_arriba = _lugar_arriba(punto, normal)
		if _arriba.is_finite():
			_meta_vuelo = Vector3(punto.x, _arriba.y, punto.z) + Vector3(normal.x, 0, normal.z).normalized() * (RADIO + 0.1)
	_pegable = normal.y < 0.5 and not _arriba.is_finite() and not contra is CharacterBody3D \
			and punto.y - _piso_bajo(punto + normal * 0.3) >= ALTURA_PEGARSE
	if _pegable:
		_punto_pared = punto
		_normal_pared = normal.normalized()
		_cabeza_abajo = false
		_armar_pared(Vector3.UP if _normal_pared.y > -0.5 else global_basis.z)  # en la pared, la cabeza para arriba
	_contra = contra if contra is CharacterBody3D else null
	if _contra:
		_contra_desde = _contra.global_position
	salto.cortar()
	_reiniciar_vuelo()
	_enganchada = true
	en_aire = true
	_borde = 0.0
	_t_vuelo = 0.0
	_frenada = 0.0
	_cerca = INF
	_sin_avanzar = 0.0
	_toco = false
	_choco = false


## Pegando de costado casi contra el techo, arriba no entra el cuerpo: baja el punto por la misma pared
## hasta donde entra. Si ahí ya no hay pared (un caño, un borde finito), se cuelga de su cara de abajo.
func _bajo_el_techo(punto: Vector3, normal: Vector3) -> Array[Vector3]:
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	if not terrario:
		return [punto, normal]
	var tope := terrario.global_position.y + Terrario.INTERIOR.end.y - ALTO + 1.0 - 0.05
	if punto.y <= tope:
		return [punto, normal]
	var plano := Vector3(normal.x, 0, normal.z).normalized()
	var bajo := Vector3(punto.x, tope, punto.z)
	var pared := _rayo(bajo + plano * 0.5, bajo - plano * 0.5)
	if not pared.is_empty() and absf(pared.normal.y) <= 0.5:
		return [pared.position, pared.normal]
	var adentro := punto - plano * 0.1
	var cara := _rayo(Vector3(adentro.x, tope - 0.5, adentro.z), adentro)
	if not cara.is_empty() and cara.normal.y < -0.5:
		return [cara.position, cara.normal]
	return [punto, normal]


## Pegando en un rincón, el cuerpo no llega hasta ahí por la pared de al lado: corre el punto por la misma
## superficie hasta donde entra.
func _fuera_del_rincon(punto: Vector3, normal: Vector3) -> Vector3:
	var corre := _lejos_del_vidrio(punto) - punto
	corre -= normal * normal.dot(corre)
	if corre.length() < 0.01:
		return punto
	var r := _rayo(punto + corre + normal * 0.5, punto + corre - normal * 0.5)
	return r.position if not r.is_empty() and r.normal.dot(normal) > 0.9 else punto


## Altura del piso debajo de un punto.
func _piso_bajo(punto: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(punto, punto + Vector3.DOWN * 40.0, patas.capas_suelo)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else punto.y - 40.0


# ---- trepar paredes y caminar por el techo

func _armar_pared(frente: Vector3) -> void:
	var arriba := _normal_pared
	frente = frente - arriba * arriba.dot(frente)
	if frente.length() < 0.05:
		frente = Vector3.UP - arriba * arriba.y if absf(arriba.y) < 0.9 else Vector3.FORWARD
	frente = frente.normalized()
	_pared = Transform3D(Basis(arriba.cross(frente), arriba, frente), _punto_pared + arriba * 0.05)


## Dónde va el cuerpo (el choque) mientras está pegada: separado de la pared, o colgando del techo.
func _lugar_pegada() -> Vector3:
	if _normal_pared.y < -0.5:
		return _punto_pared + Vector3.DOWN * ALTO
	var plano := Vector3(_normal_pared.x, 0, _normal_pared.z).normalized()
	return _punto_pared + plano * RADIO + Vector3.DOWN


## Si el cuerpo entra en ese lugar sin meterse en otro personaje (pegada se mueve sin chocar).
func _cabe(lugar: Vector3) -> bool:
	var choque: CollisionShape3D = $Choque
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.transform = Transform3D(Basis.IDENTITY, lugar + choque.position)
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	for r in get_world_3d().direct_space_state.intersect_shape(q, 4):
		if r.collider is CharacterBody3D:
			return false
	return true


func _rayo(desde: Vector3, hasta: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(desde, hasta, patas.capas_suelo)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


## En el piso: si camina derecho contra una pared un ratito, se trepa.
func _probar_trepar(delta: float, d: Vector2) -> void:
	if d.length() < 0.5:
		_empuje = 0.0
		return
	var hacia := Vector3(d.x, 0, d.y).normalized()
	var desde := global_position + Vector3.UP * AGARRA
	var r := _rayo(desde, desde + hacia * (RADIO + 0.45))
	if r.is_empty():  # algo atravesado a la altura del lomo (un tronco): no pasa por abajo, así que también lo trepa
		desde = global_position + Vector3.UP * (ALTO - 0.05)
		r = _rayo(desde, desde + hacia * (RADIO + 0.45))
	if r.is_empty() or absf(r.normal.y) > 0.5 or r.collider is CharacterBody3D or hacia.dot(-r.normal) < DE_FRENTE:
		_empuje = 0.0
		return
	_empuje += delta
	if _empuje < EMPUJAR_PARED:
		return
	_empuje = 0.0
	_sigue_entrada = Vector2.ZERO
	_cabeza_abajo = false
	_punto_pared = r.position
	_normal_pared = r.normal.normalized()
	_armar_pared(Vector3.UP)
	katana.cancelar()
	desvio.bajar()
	salto.cortar()
	en_aire = true
	_reiniciar_vuelo()
	_pegarse()
	global_position = _lugar_pegada()


## Colgada: camina (más despacio si corta o tiene la katana levantada), o se desliza con el dash. Mientras pelea mira al
## enemigo.
func _moverse_colgada(delta: float, d: Vector2) -> void:
	if salto.esquivando():
		var v := salto.velocidad()
		_trepar(delta, Vector2(v.x, v.z).normalized(), v.length())
	elif katana.atacando():
		_trepar(delta, d * 0.2)
	else:
		_trepar(delta, d * (PASO_EN_GUARDIA if desvio.activo() else 1.0))
	if not pegada or _mirando_colgada <= 0.0:
		return
	if not katana.atacando() and not desvio.activo():
		_mirando_colgada -= delta
	if _mirando_colgada > 0.0:
		_armar_pared(_frente_colgada)


## Gira sobre la superficie hacia ese lado (en el mundo).
func mirar_colgada(hacia: Vector3) -> void:
	if not pegada:
		return
	var frente := hacia - _normal_pared * _normal_pared.dot(hacia)
	if frente.length() < 0.3:  # lo tiene justo enfrente de la panza: no hay para dónde girar
		frente = _pared.basis.z
	_frente_colgada = frente.normalized()
	_mirando_colgada = MIRA_COLGADA
	_armar_pared(_frente_colgada)
	patas.apurar_giro()
	if Vector2(hacia.x, hacia.z).length() > 0.3:  # así, al soltarse, ya cae mirando para ahí
		mirar_hacia(Vector2(hacia.x, hacia.z))


## Apretando esa dirección, hacia dónde va por la superficie donde está agarrada.
func sobre_la_pared(d: Vector2) -> Vector3:
	var n := _normal_pared
	if _sigue_igual(d):
		return _sigue_dir - n * n.dot(_sigue_dir)
	var d3 := Vector3(d.x, 0, d.y)
	if n.y < -0.5:
		return d3
	var plano := Vector3(n.x, 0, n.z).normalized()
	var costado := Vector3.UP.cross(plano)
	# hacia la pared es para donde trepaba: arriba, o abajo si entró bajando del techo
	return costado * d3.dot(costado) + _cabeza() * d3.dot(-plano)


## Pasó de una superficie a otra y sigue apretando lo mismo.
func _sigue_igual(d: Vector2) -> bool:
	return _sigue_entrada != Vector2.ZERO and d.normalized().dot(_sigue_entrada) > 0.8


## Pegada: camina por la superficie. Pasa de la pared al techo y del techo a la pared, da la vuelta a
## las esquinas de lo que trepa (un saliente, una roca) y arriba se para encima; al llegar abajo baja al
## piso, y si se acaba el techo se cae.
## Al pasar de una superficie a otra sigue para el mismo lado mientras no se cambie la dirección
## apretada: así subiendo por la pared llega al techo y sigue por el techo, en vez de volver.
## "rapidez": en vez de caminar o correr, va a esta velocidad (el dash).
func _trepar(delta: float, d: Vector2, rapidez := 0.0) -> void:
	_corriendo = rapidez <= 0.0 and _corre(delta, d)
	var d3 := Vector3(d.x, 0, d.y)
	if d3.length() < 0.1:
		_sigue_entrada = Vector2.ZERO
		return
	var n := _normal_pared
	if not _sigue_igual(d):
		_sigue_entrada = Vector2.ZERO
	var mov := sobre_la_pared(d)
	if mov.length() < 0.05:
		return
	if rapidez > 0.0:
		mov = mov.normalized() * rapidez * delta
	else:
		mov = mov.limit_length(1.0) * (velocidad_correr if _corriendo else velocidad) * TREPAR * (MOJADA if mojada else 1.0) * (PASO_COMIENDO if moscas.comiendo() else 1.0) * delta
	var hacia := mov.normalized()
	# adelante hay otra superficie (de la pared al techo, del techo a la pared): pasa a esa
	# con lugar para que el cuerpo no se meta en ella antes de pasar
	var falta := 1.0
	if n.y < -0.5:
		falta = RADIO + 0.05
	elif hacia.y > 0.5:
		falta = ALTO - 1.0 + 0.05
	var adelante := _rayo(_punto_pared + n * 0.6, _punto_pared + n * 0.6 + hacia * falta)
	if not adelante.is_empty() and adelante.normal.dot(n) < 0.5 and not adelante.collider is CharacterBody3D:
		_pasar_a(adelante.position, adelante.normal, n, d)
		return
	var nuevo := _punto_pared + mov
	var abajo := _rayo(nuevo + n * 0.6, nuevo - n * 0.8)
	if abajo.is_empty() or abajo.normal.dot(n) < 0.7:
		# se acabó la superficie: da la vuelta a la esquina
		var vuelta := _rayo(nuevo + hacia * 0.5 - n * 0.15, nuevo - hacia * 0.7 - n * 0.15)
		if not vuelta.is_empty() and not vuelta.collider is CharacterBody3D:
			if vuelta.normal.y > 0.7:  # arriba de algo: se para encima, un poco adentro del borde
				var adentro: Vector3 = vuelta.position - Vector3(n.x, 0, n.z).normalized() * ADENTRO
				adentro = _lejos_del_vidrio(adentro)
				var piso := _rayo(adentro + Vector3.UP * 1.0, adentro + Vector3.DOWN * 1.0)
				pegada = false
				_sigue_entrada = Vector2.ZERO
				en_aire = false
				global_position = (piso.position if not piso.is_empty() else vuelta.position) + Vector3.UP * 0.05
				patas.apoyar()
				return
			if vuelta.normal.y < -0.5 and vuelta.position.y - _piso_bajo(vuelta.position + Vector3.DOWN * 0.1) < ALTO:
				if not moscas.comiendo():  # abajo de eso no entra el cuerpo: baja al piso
					soltarse()
				return
			_pasar_a(vuelta.position, vuelta.normal, -n, d)
			return
		if not moscas.comiendo():
			soltarse()
		return
	nuevo = abajo.position
	var antes := _punto_pared
	if n.y > -0.5 and mov.y < 0.0 and nuevo.y - _piso_bajo(nuevo + n * 0.5) < SUELTA:
		if not moscas.comiendo():  # comiendo no se suelta: termina ahí
			soltarse()  # llegó abajo: baja al piso
		return
	_punto_pared = nuevo
	if not _cabe(_lugar_pegada()):  # ahí está el escorpión (u otro): no avanza
		_punto_pared = antes
		return
	_normal_pared = abajo.normal.normalized()
	_armar_pared(_pared.basis.z if rapidez > 0.0 else hacia)  # mira para donde camina; el dash no la da vuelta
	global_position = _lugar_pegada()


## El mismo punto, corrido lo justo para que el cuerpo no quede metido en una pared del terrario.
func _lejos_del_vidrio(punto: Vector3) -> Vector3:
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	if not terrario:
		return punto
	var zona := Terrario.INTERIOR
	var p := terrario.to_local(punto)
	p.x = clampf(p.x, zona.position.x + RADIO, zona.end.x - RADIO)
	p.z = clampf(p.z, zona.position.z + RADIO, zona.end.z - RADIO)
	return terrario.to_global(p)


## Si está trepada, el punto de la superficie donde está agarrada.
func lugar_trepada() -> Vector3:
	return _punto_pared


## La superficie donde está agarrada: Y sale de ella, Z es para donde mira.
func lugar_colgada() -> Transform3D:
	return _pared


func _cabeza() -> Vector3:
	return Vector3.DOWN if _cabeza_abajo else Vector3.UP


## Pasa a otra superficie y sigue para el lado "sigue" mientras se apriete lo mismo.
func _pasar_a(punto: Vector3, normal: Vector3, sigue: Vector3, d: Vector2) -> void:
	if normal.y < -0.5:
		punto = _fuera_del_rincon(punto, normal)
	elif absf(normal.y) <= 0.5:
		var cabe := _bajo_el_techo(punto, normal)
		punto = cabe[0]
		normal = cabe[1]
	_punto_pared = punto
	_normal_pared = normal.normalized()
	_sigue_dir = sigue.normalized()
	_sigue_entrada = d.normalized()
	if absf(_normal_pared.y) < 0.5 and absf(_sigue_dir.y) > 0.5:  # del techo o del piso a la pared
		_cabeza_abajo = _sigue_dir.y < 0.0
	_armar_pared(_sigue_dir)
	global_position = _lugar_pegada()


func _pegarse() -> void:
	pegada = true
	_mirando_colgada = 0.0
	velocity = Vector3.ZERO
	katana.cancelar()
	desvio.bajar()


## Se despega de la pared o del techo y cae.
func soltarse() -> void:
	if not pegada:
		return
	pegada = false
	_sigue_entrada = Vector2.ZERO
	velocity = _pared.basis.y * DESPEGUE


## Dónde queda parada encima de lo que tocó de costado, o INF si arriba no hay lugar.
func _lugar_arriba(punto: Vector3, normal: Vector3) -> Vector3:
	var lugar := punto - Vector3(normal.x, 0, normal.z).normalized() * ADENTRO
	var terrario := get_tree().get_first_node_in_group("terrario") as Node3D
	if terrario and not Terrario.INTERIOR.has_point(terrario.to_local(lugar)):
		return Vector3.INF
	var espacio := get_world_3d().direct_space_state
	var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(lugar + Vector3.UP * SUBIDA, lugar, patas.capas_suelo))
	if not r or r.normal.y < 0.7:
		return Vector3.INF
	lugar.y = r.position.y + 0.1
	if terrario and terrario.to_local(lugar).y + ALTO > Terrario.INTERIOR.end.y:
		return Vector3.INF
	var choque: CollisionShape3D = $Choque
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = choque.shape
	q.transform = Transform3D(Basis.IDENTITY, lugar + choque.position)
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	return lugar if espacio.intersect_shape(q, 1).is_empty() else Vector3.INF


## En el aire: ya hay alguien al alcance de la katana, o está por tocar el piso.
func _llega_el_corte() -> bool:
	if not katana.atacando():
		return false
	if velocity.y < 0.0 and global_position.y - patas.altura_del_suelo() < 0.5 - velocity.y * 0.08:
		return true
	var hoja := global_transform * HOJA_CAIDA + velocity * 0.07
	for zona: Node3D in get_tree().get_nodes_in_group("objetivos"):
		if not is_ancestor_of(zona) and zona.global_position.distance_to(hoja) < ALCANCE_CAIDA:
			return true
	return false


func _alguien_abajo() -> bool:
	for zona: Node3D in get_tree().get_nodes_in_group("objetivos"):
		if is_ancestor_of(zona):
			continue
		var d := zona.global_position - global_position
		if d.y < 0.5 and -d.y < ALTO_CLAVADA - velocity.y * 0.12 and Vector2(d.x, d.z).length() < ANCHO_CLAVADA:
			return true
	return false


func _volar(delta: float, meta: Vector3) -> void:
	_t_vuelo += delta
	if _enganchada:
		var falta := _meta_vuelo - global_position
		velocity = velocity.move_toward(falta.normalized() * VELOCIDAD_ENGANCHE, ACELERACION_ENGANCHE * delta)
		velocity = velocity.limit_length(falta.length() / delta)
	else:  # cayendo, con un poco de control
		if not katana.atacando():
			_ayuda_lista = false
		var plano := Vector3(velocity.x, 0, velocity.z)
		var blanco := _blanco_caida()
		if blanco:
			plano = plano.move_toward(_hacia_el_blanco(blanco, delta), AYUDA_ACELERACION * delta)
		elif _envion:  # sin apretar nada sigue de largo; apretando, dobla o frena sin perder rapidez
			var rapidez := maxf(plano.length(), meta.length() * SaltoArana.AVANCE)
			var hacia := meta.normalized() * rapidez if meta.length() > 0.1 else plano
			plano = plano.move_toward(hacia, (FRENO_ENVION if meta.dot(plano) < 0.0 else CONTROL_ENVION) * delta)
		else:
			plano = plano.move_toward(meta * (SaltoArana.AVANCE if _saltando else 1.0), FRENO_AIRE * delta)
		velocity = Vector3(plano.x, velocity.y - (SaltoArana.GRAVEDAD if _saltando else GRAVEDAD) * delta, plano.z)


## Encima de un bicho con varias partes puede quedar apretada entre dos, sin caer ni resbalar.
func _destrabar(contra: Object, delta: float) -> void:
	if not contra is CharacterBody3D or _atraviesa:
		return
	var real := get_real_velocity()
	if real.y < -0.5 or (_sacudidas > 0 and real.y > 1.0):
		_trabada = 0.0
	else:  # si todavía resbala para el costado, se le da más tiempo
		_trabada += delta * (1.0 if real.length() < 1.0 else 0.25)
	if _trabada > TRABADA and contra.has_method("resbala_para") and _sacudidas < SACUDIDAS:
		# un cuerpo largo se cruza a sí mismo y hace huecos: se la saca de encima, cada vez más fuerte
		_trabada = 0.0
		_sacudidas += 1
		var para: Vector3 = contra.saca_para(global_position)
		velocity = para * (SOLTARSE + 2.0 * _sacudidas) + Vector3.UP * 7.0
		return
	if _trabada > TRABADA:
		_atraviesa = contra
		add_collision_exception_with(_atraviesa)
		velocity.y = 0.0


func _dejar_de_atravesar() -> void:
	_trabada = 0.0
	_sacudidas = 0
	if is_instance_valid(_atraviesa):
		remove_collision_exception_with(_atraviesa)
	_atraviesa = null


## A quién se corre mientras ataca en el aire, o null.
func _blanco_caida() -> Node3D:
	if not ayuda_caida or _ayuda_lista or not katana.atacando():
		return null
	var mejor: Node3D = null
	var cerca := INF
	for zona: ZonaGolpeable in get_tree().get_nodes_in_group("objetivos"):
		if is_ancestor_of(zona) or not zona.vida or zona.vida.actual <= 0.0:
			continue
		var quien := zona.vida.get_parent() as Node3D
		if not quien or quien == mejor or quien.global_position.y > global_position.y:
			continue
		var d := quien.global_position - global_position
		d.y = 0.0
		var alcance := AYUDA_CAIDA_FIJADO if quien == fijado else AYUDA_CAIDA
		if d.length() > alcance or (direccion.length() > 0.3 and Vector2(d.x, d.z).dot(direccion) < -0.5 * d.length() * direccion.length()):
			continue
		var orden := -1.0 if quien == fijado else d.length()
		if orden < cerca:
			cerca = orden
			mejor = quien
	return mejor


## La velocidad de costado para que la hoja llegue a su centro justo al caer. De paso gira hacia él.
func _hacia_el_blanco(quien: Node3D, delta: float) -> Vector3:
	var d := quien.global_position - global_position
	var alto := maxf(-d.y - 1.0, 0.0)
	d.y = 0.0
	if d.length() > 0.8:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-giro * delta))
	var g := SaltoArana.GRAVEDAD if _saltando else GRAVEDAD
	var falta := maxf((velocity.y + sqrt(velocity.y * velocity.y + 2.0 * g * alto)) / g, 0.1)
	return ((d - global_basis.z * HOJA_CLAVADA) / falta).limit_length(AYUDA_VELOCIDAD)


## Enganchada a un bicho, la tela se suelta sola si ya lo tocó, si ya está cerca, o si él se movió:
## así no queda empujando contra él, temblando.
func _suelta_del_bicho() -> bool:
	if not _contra:
		return false
	if not is_instance_valid(_contra):
		return true
	if _contra.global_position.distance_to(_contra_desde) > 0.8 or global_position.distance_to(_meta_vuelo) < 1.3 or _t_vuelo > 1.2:
		return true
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() == _contra:
			return true
	return false


## Enganchada, algo que está en el medio no la deja avanzar.
func _hilo_trabado(delta: float) -> bool:
	var falta := global_position.distance_to(_meta_vuelo)
	if falta < _cerca - AVANCE_MINIMO:
		_cerca = falta
		_sin_avanzar = 0.0
		_toco = false
		_choco = false
	var hacia := (_meta_vuelo - global_position).normalized()
	for i in get_slide_collision_count():
		_toco = true
		_choco = _choco or get_slide_collision(i).get_normal().dot(hacia) < -0.15
	_sin_avanzar = _sin_avanzar + delta if _toco else 0.0
	return _sin_avanzar > (HILO_TRABADO if _choco else HILO_ROZANDO)


func _revisar_llegada(delta: float, suelo: float) -> void:
	if pegada:
		return
	if position.y < suelo:
		position.y = suelo
	if _enganchada:
		if _arriba.is_finite() and global_position.distance_to(_meta_vuelo) < 0.5:
			_meta_vuelo = _arriba
			_arriba = Vector3.INF
			_cerca = INF
			return
		# llega, o algo no la deja avanzar más
		_frenada = _frenada + delta if _t_vuelo > 0.1 and get_real_velocity().length() < 4.0 else 0.0
		if global_position.distance_to(_meta_vuelo) < 0.35 or _frenada > 0.06 or _t_vuelo > 2.0 or _hilo_trabado(delta) or _suelta_del_bicho():
			_enganchada = false
			telarana.soltar()
			if _pegable and global_position.distance_to(_meta_vuelo) < 1.0:
				_pegarse()
			else:
				velocity *= 0.25
				for i in get_slide_collision_count():
					if get_slide_collision(i).get_normal().y < -0.5:  # contra el techo no sigue subiendo: cae ya
						velocity.y = minf(velocity.y, 0.0)
		return
	if position.y <= suelo + 0.02 and velocity.y <= 0.0:
		en_aire = false
		_dejar_de_atravesar()
		_reiniciar_vuelo()
		patas.en_aire = false
		patas.aterrizar(clampf(-velocity.y / 14.0, 0.2, 1.0))
		velocity.y = 0.0
		return
	# si cae encima de alguien o de un borde, resbala para el costado
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		_ayuda_lista = true
		_destrabar(c.get_collider(), delta)
		if c.get_normal().y > 0.5:
			var contra := c.get_collider() as Node3D
			if not contra is CharacterBody3D and contra.get("collision_layer") & patas.capas_suelo:
				var hueco := patas.hacia_el_hueco()
				if hueco != Vector3.ZERO:
					_hueco = hueco
				velocity = _hueco * SOLTARSE
				return
			var lado := global_position - contra.global_position
			if contra.has_method("resbala_para"):  # uno largo: el costado depende de dónde le cayó
				lado = contra.resbala_para(global_position, velocity)
			lado.y = 0.0
			if lado.length() < 0.05:
				lado = -global_basis.z
			if Vector2(velocity.x, velocity.z).length() < SOLTARSE:
				velocity += lado.normalized() * 40.0 * delta


## Tira una telaraña a un punto del mundo y gira hacia ahí.
func tirar_telarana(destino: Vector3, capas := TelaranaArana.A_TODO) -> void:
	if mojada:
		return
	if katana.atacando() or aturdida() or moscas.comiendo() or not seda.alcanza(SedaArana.TELARANA) or not telarana.tirar(destino, capas):
		return
	seda.gastar(SedaArana.TELARANA)
	desvio.bajar()
	var d := destino - global_position
	if Vector2(d.x, d.z).length() > 0.5:
		mirar_hacia(Vector2(d.x, d.z))
	patas.cabecear()


## Tira a donde está la mira. Si ahí hay pared o techo, un jefe que quede en el medio no la ataja.
func tirar_a_la_mira() -> void:
	var a := _apuntado()
	tirar_telarana(a.position, _capas_de(a))


## Si una telaraña tirada ahora a la mira engancharía en algo.
func mira_engancha() -> bool:
	return _engancharia(_apuntado())


func _engancharia(a: Dictionary) -> bool:
	return telarana.llega(a.position, _capas_de(a))


func _capas_de(a: Dictionary) -> int:
	return TelaranaArana.A_TODO if Terrario.es_enemigo(a.collider) else TelaranaArana.AL_ESCENARIO


func _punto_apuntado() -> Vector3:
	return _apuntado().position


## A dónde va la telaraña ("position") y qué hay ahí ("collider"). Con la cámara que sigue a la araña, hacia la
## mira del centro de la pantalla, con el mouse o con el mando (la palanca derecha mueve la cámara). Si justo ahí
## no engancharía, prueba un poco alrededor de la mira y se queda con lo más cercano que sí.
func _apuntado() -> Dictionary:
	var terrario := get_tree().get_first_node_in_group("terrario") as Terrario
	var cam := get_viewport().get_camera_3d()
	if not terrario or not cam:
		return {"position": global_position + global_basis * Vector3(0, 6, 8), "collider": null}
	var sigue := cam is CamaraArana and (cam as CamaraArana).siguiendo
	if not sigue and not _con_mando:  # vista del terrario entero: donde está la flecha
		var flecha := get_viewport().get_mouse_position()
		return terrario.apuntado(cam.project_ray_origin(flecha), cam.project_ray_normal(flecha))
	var pantalla := get_viewport().get_visible_rect().size
	var mira := pantalla * CamaraArana.MIRA
	var ahi := terrario.apuntado(cam.project_ray_origin(mira), cam.project_ray_normal(mira))
	if _engancharia(ahi):
		return ahi
	for radio: float in AYUDA_MIRA:
		for i in 8:
			var otro := mira + Vector2.from_angle(TAU * i / 8.0) * radio * pantalla.y
			var a := terrario.apuntado(cam.project_ray_origin(otro), cam.project_ray_normal(otro))
			if ahi.collider and _capas_de(a) != _capas_de(ahi):
				continue  # la ayuda no cambia la pared por el jefe, ni al revés
			if _engancharia(a):
				return a
	return ahi


func _input(evento: InputEvent) -> void:
	if evento is InputEventJoypadButton or (evento is InputEventJoypadMotion and absf(evento.axis_value) > 0.3):
		_con_mando = true
	elif evento is InputEventMouse or evento is InputEventKey:
		_con_mando = false


func _impulsar() -> void:
	velocity += global_basis.z * KatanaArana.GOLPES[katana.golpe].impulso


## Cada ataque sale para donde mira la cámara, pero solo de costado: la araña gira de golpe hacia ese
## lado y pega derecho para adelante, nunca para arriba ni para abajo. Así, pegando, se puede revolear
## la cámara y el próximo golpe sale al instante para el nuevo lado. Si está en medio de un corte, gira
## apenas termina. Con un enemigo fijado pega hacia él. Colgada apunta la katana (_apuntar_colgada).
func _apuntar_ataque(cam: Camera3D) -> void:
	if not cam or pegada or is_instance_valid(fijado):
		return
	var frente := frente_camara(cam)
	_giro_ataque = atan2(frente.x, frente.y)
	_giro_ataque_vence = 0.5


## Para dónde mira la cámara, en el plano.
func frente_camara(cam: Camera3D) -> Vector2:
	var frente := -cam.global_basis.z
	if Vector2(frente.x, frente.z).length() < 0.1:
		frente = cam.global_basis.y  # mirando derecho para abajo: lo de arriba de la pantalla es adelante
	return Vector2(frente.x, frente.z).normalized()


## Atacar. Trepada a una pared o al techo corta sin soltarse; para caer pegando hay que soltarse primero (Espacio) y atacar
## en el aire: cuanto más alto, más fuerte. Con un jefe descubierto a tiro, sale el remate, que no gasta.
func pedir_ataque() -> void:
	if not moscas.comiendo() and remate.probar():
		_giro_ataque = INF
		return
	if pegada and moscas.comiendo():
		return
	katana.atacar()


func _leer_controles() -> void:
	var e := Input.get_vector("mover_izquierda", "mover_derecha", "mover_adelante", "mover_atras")
	var cam := get_viewport().get_camera_3d()
	if Input.is_action_just_pressed("atacar"):
		_apuntar_ataque(cam)
		pedir_ataque()
	katana.apretado = Input.is_action_pressed("atacar")
	if Input.is_action_just_pressed("saltar"):
		if pegada:
			if not moscas.comiendo():
				soltarse()
		else:
			salto.pedir()
	var mantiene := _boton_dash(e, cam)
	if Input.is_action_just_pressed("comer"):
		moscas.pedir()
	if Input.is_action_just_pressed("desviar"):
		desvio.pedir()
	if Input.is_action_just_pressed("telarana"):
		tirar_a_la_mira()
	corriendo = mantiene or Input.is_action_pressed("correr")
	direccion = e.rotated(-_frente(cam)) if cam else e


## El botón del dash, como en los Souls: al soltarlo rápido hace el dash; mantenido corre (devuelve
## true mientras corre). Pegada a una pared o al techo se desliza por la superficie.
## En el aire no se puede correr, así que ahí el dash sale apenas se aprieta, aunque se lo mantenga.
func _boton_dash(e: Vector2, cam: Camera3D) -> bool:
	if Input.is_action_just_pressed("dash"):
		_dash_lleva = 0.0
		_dash_ya = en_aire and not pegada  # en el aire no se corre: sale al apretar, aunque lo mantenga
		if _dash_ya:
			salto.pedir(_lado_del_dash(e, cam))
	if _dash_lleva < 0.0:
		return false
	var lleva := _dash_lleva
	if Input.is_action_pressed("dash"):
		_dash_lleva += get_physics_process_delta_time()
		return lleva >= TOQUE_DASH
	_dash_lleva = -1.0
	if lleva < TOQUE_DASH and not _dash_ya:
		salto.pedir(_lado_del_dash(e, cam))
	return false


## El dash va para el lado de la pantalla que se aprieta (adelante, atrás, los costados o en diagonal).
## Sin dirección se tira para atrás, alejándose de lo que tiene adelante.
func _lado_del_dash(e: Vector2, cam: Camera3D) -> Vector3:
	if e.length() < 0.5:
		e = Vector2(0, 1)
	var hacia := e.rotated(-_frente(cam)) if cam else e
	return Vector3(hacia.x, 0, hacia.y)


## Dónde está parado el fijado. Uno que se pasea sin mover su nodo (Kiyohime suelta) lo dice con donde_esta().
func donde_esta_el_fijado() -> Vector3:
	return fijado.donde_esta() if fijado.has_method("donde_esta") else fijado.global_position


## Para qué lado es "adelante" al mover: el de la cámara. Con un enemigo fijado, hacia él,
## así caminando de costado da la vuelta sin irse alejando.
func _frente(cam: Camera3D) -> float:
	if is_instance_valid(fijado):
		var f := donde_esta_el_fijado() - global_position
		if Vector2(f.x, f.z).length() > 2.0:
			return atan2(-f.x, -f.z)
	return cam.global_rotation.y
