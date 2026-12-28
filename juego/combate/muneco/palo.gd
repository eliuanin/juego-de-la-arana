class_name PaloMuneco
extends Node3D
## El ataque del muñeco: gira sobre sí mismo y pega con una caña. Casi siempre de a uno, para aprender el desvío;
## cada tanto encadena de 2 a 4 golpes, para practicar desviarlos al hilo. Mientras ella carga un ataque la espera con la caña
## baja: un golpe le cortaría la carga, y acá se viene a probarlos.
## Avisa echándose para atrás y con un destello en la punta, justo antes de largar el golpe.

## Segundos de cada parte. El ciclo de un golpe suelto dura 2 s.
const AVISO := 0.80
const GIRO := 0.20
const VUELTA := 0.45
const PAUSA := 0.55
## Cuánto antes de largar el golpe brilla la punta.
const DESTELLO := 0.18
## Cuánto más queda descubierto si se lo desvían.
const DESCUBIERTO := 0.30

## Los combos: cuántos golpes traen, y cuántos golpes sueltos hay entre uno y otro (mínimo y máximo).
const COMBO := Vector2i(2, 4)
const SUELTOS := Vector2i(2, 3)
## El aviso de los golpes que siguen dentro del combo. Con el giro da un golpe cada 0,75 s más o menos: más que el respiro
## de la araña (desvio.gd), así cada uno cuenta y se puede desviar.
const AVISO_SEGUIDO := 0.50
## Cuánto empujan los golpes que no cierran el combo: poco, si no el que falla uno queda lejos y se pierde el resto.
const EMPUJE_SEGUIDO := 0.35

const DANO := 15.0
## Solo pega si la araña está a esta distancia o menos.
const ALCANCE := 3.6
## Ángulos de la caña respecto de la araña: descanso, echada para atrás y final del golpe.
const EN_DESCANSO := 1.35
const EN_AVISO := 2.35
const EN_FINAL := -0.95
## Hasta dónde sale despedida cuando se la desvían.
const EN_REBOTE := 2.0
const ALTO := 1.40
const LARGO := 2.55

enum Parte { PAUSA, AVISO, GIRO, VUELTA }

@export var activo := true

var parte := Parte.PAUSA
var angulo := EN_DESCANSO
var _t := 0.0
var _desde := EN_DESCANSO
var _hacia := 0.0          # dónde está la araña, en ejes del muñeco
var _despedida := false    # se la desviaron
var _quedan := 1           # golpes que faltan de esta tanda, contando el que está dando
var _sueltos := SUELTOS.y  # cuántos golpes sueltos faltan para el próximo combo
var _aviso := AVISO        # cuánto dura el aviso de este golpe
var _lado := 1.0           # 1: barre como siempre. -1: de vuelta, para el otro lado
var _filo := Filo.new()
var _brillo := MeshInstance3D.new()

@onready var muneco: Node3D = get_parent()


func _ready() -> void:
	add_child(_filo)
	_filo.impacto.connect(func(_z: ZonaGolpeable, g: Golpe) -> void: Impacto.mostrar(muneco.get_parent(), g))
	_armar_brillo()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("muneco_pega"):
		activo = not activo


## Cuánto tiene que girar el cuerpo del muñeco para que la caña quede en su ángulo.
func giro_del_cuerpo() -> float:
	return _hacia + angulo - PI / 2


## La caña rebota. Si era el último golpe, el muñeco queda descubierto un rato más; si no, sigue el combo.
func rebotar() -> void:
	_filo.terminar()
	_desde = angulo
	_despedida = true
	if not _seguir():
		_pasar(Parte.VUELTA)


## Prepara la tanda que viene: un golpe suelto o, cada tanto, un combo.
func _elegir() -> void:
	_lado = 1.0
	_aviso = AVISO
	_desde = EN_DESCANSO
	_sueltos -= 1
	if _sueltos >= 0:
		_quedan = 1
	else:
		_quedan = randi_range(COMBO.x, COMBO.y)
		_sueltos = randi_range(SUELTOS.x, SUELTOS.y)


## Pasa al golpe siguiente del combo, si queda alguno y la araña no se fue. Vuelve barriendo desde donde
## terminó la caña, o repite el mismo lado si se la hicieron rebotar.
func _seguir() -> bool:
	_quedan -= 1
	if _quedan <= 0 or not activo or not _arana_cerca():
		return false
	if not _despedida:
		_lado = -_lado
	_aviso = AVISO_SEGUIDO
	_pasar(Parte.AVISO)
	return true


func actualizar(delta: float) -> void:
	_t += delta
	var arana := _arana_cerca()
	if arana and parte != Parte.GIRO:  # una vez que largó el golpe, ya no corrige
		var d := muneco.to_local(arana.global_position)
		_hacia = lerp_angle(_hacia, atan2(d.x, d.z), 1.0 - exp(-7.0 * delta))
	var espera := arana != null and _esta_cargando(arana.katana)
	if espera and parte in [Parte.AVISO, Parte.GIRO]:
		_filo.terminar()
		_desde = angulo
		_despedida = false
		_pasar(Parte.VUELTA)
	match parte:
		Parte.PAUSA:
			angulo = EN_DESCANSO
			if _t >= PAUSA and arana and activo and not espera:
				_elegir()
				_pasar(Parte.AVISO)
		Parte.AVISO:
			angulo = lerpf(_desde, EN_AVISO * _lado, ease(minf(_t / (_aviso * 0.7), 1.0), 0.4))
			if _t >= _aviso:
				_despedida = false
				_filo.empezar(Golpe.new(DANO, EMPUJE_SEGUIDO if _quedan > 1 else 1.0, muneco))
				Sonidos.tocar(muneco, "corte", 0.0, 0.75)
				_pasar(Parte.GIRO)
		Parte.GIRO:
			angulo = lerpf(EN_AVISO * _lado, EN_FINAL * _lado, ease(minf(_t / GIRO, 1.0), 1.4))
			if _t >= GIRO:
				_desde = angulo
				_filo.terminar()
				if not _seguir():
					_pasar(Parte.VUELTA)
		Parte.VUELTA:
			_filo.terminar()
			var s := _t / (VUELTA + (DESCUBIERTO if _despedida else 0.0))
			var desde := _desde
			if _despedida:  # sale para atrás de golpe y recién después vuelve
				desde = lerpf(_desde, EN_REBOTE * _lado, ease(minf(_t / 0.16, 1.0), 0.35))
			angulo = lerpf(desde, EN_DESCANSO, smoothstep(0.5 if _despedida else 0.2, 1.0, s))
			if s >= 1.0:
				_pasar(Parte.PAUSA)
	_mostrar_brillo()


## Se llama con el cuerpo ya acomodado.
func despues_de_mover(cuerpo: Transform3D) -> void:
	_filo.mover(cuerpo * Vector3(0.75, ALTO, 0), cuerpo * Vector3(LARGO, ALTO, 0))
	_brillo.global_position = cuerpo * Vector3(LARGO, ALTO, 0)


func _pasar(a: Parte) -> void:
	parte = a
	_t = 0.0


## Un clic común también empieza cargando, así que recién cuenta cuando ya es un cargado.
func _esta_cargando(katana: KatanaArana) -> bool:
	return katana.cargando and katana.carga() >= KatanaArana.CARGA_MINIMA or katana.golpe == KatanaArana.DESATA


func _arana_cerca() -> Arana:
	for a: Node in get_tree().get_nodes_in_group("aranas"):
		if a is Arana and (a as Arana).global_position.distance_to(muneco.global_position) <= ALCANCE:
			return a
	return null


# ---- el destello de la punta

func _armar_brillo() -> void:
	var v := PackedVector3Array()
	var borde := PackedVector3Array()
	for i in 8:
		borde.append(Vector3(cos(TAU * i / 8), sin(TAU * i / 8), 0) * (0.55 if i % 2 == 0 else 0.10))
	for i in 8:
		v.append_array([Vector3.ZERO, borde[(i + 1) % 8], borde[i]])
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = v
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("fffbe0")
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = 9
	_brillo.mesh = malla
	_brillo.material_override = m
	_brillo.top_level = true
	_brillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brillo.hide()
	add_child(_brillo)


func _mostrar_brillo() -> void:
	var s := (_t - (_aviso - DESTELLO)) / DESTELLO if parte == Parte.AVISO else -1.0
	_brillo.visible = s >= 0.0
	if _brillo.visible:
		_brillo.scale = Vector3.ONE * maxf(sin(s * PI), 0.05)
