class_name DesvioArana
extends Node
## El desvío: un toque levanta la katana. Si el golpe llega enseguida, lo desvía;
## si llega un poco después, lo frena a medias y gasta estamina (estamina.gd). Los números son para ajustar jugando.

signal desvio(golpe: Golpe)

## Segundos desde el toque en los que desvía. Si se aprieta sin parar, se achica.
const VENTANAS := [0.20, 0.13, 0.07]
## Hasta cuándo queda la katana levantada. Después de la ventana, solo frena.
const DURACION := 0.45
## Desde cuándo se puede volver a apretar, o soltar la guardia para atacar.
const REPETIR := 0.30
## Un toque antes de este tiempo cuenta como apretar sin parar.
const SEGUIDO := 0.60
## Un toque hecho un poco antes de tiempo igual cuenta.
const MEMORIA := 0.15
## Se defiende de cualquier lado. Si el golpe viene de más allá de este ángulo de su frente (de costado o de atrás),
## además se da vuelta de golpe hacia el que le pegó, así la katana queda del lado del golpe.
const FRENTE := 75.0
## Después de un golpe de lleno, no la pueden volver a golpear por este tiempo. Lo que no se puede desviar
## igual entra si viene de otro: la mordida de una cría no salva de la tenaza.
const RESPIRO := 0.6

## El gesto. Solo cambia lo que se ve: cuándo desvía lo deciden los números de arriba.
## Al apretar se pone de perfil con la katana cruzada; si acierta, barre el golpe hacia afuera.
## "cuerpo": giro (hacia su derecha), inclinación hacia atrás y cuánto se agacha.
## "mano" va con los ejes del cuerpo ya girado; "hoja" y "filo", con el frente: +Z el enemigo, +X su izquierda.
const GUARDIA := {"cuerpo": Vector3(-1.20, 0.24, 0.14), "mano": Vector3(0.52, 1.24, 0.90),
	"hoja": Vector3(0.70, 0.75, 0.10), "filo": Vector3(0.0, 0.1, 1.0)}
const BARRIDO := {"cuerpo": Vector3(-1.50, 0.34, 0.05), "mano": Vector3(0.40, 1.45, 0.80),
	"hoja": Vector3(-0.75, 0.60, 0.30), "filo": Vector3(-0.6, 0.0, 0.8)}
## Cuánto dura el barrido después de acertar. Atacar lo corta.
const BARRER := 0.32
## Dos desvíos al hilo (el segundo antes de este tiempo) van uno para cada lado: el segundo es el mismo gesto
## espejado, así la katana se cruza. Pasado este tiempo vuelve a empezar por la derecha.
const AL_HILO := 1.1

var _t := INF              # desde el último toque que valió
var _pedido := 0.0
var _nivel := 0            # qué ventana toca
var _acertado := false     # ya desvió con este toque: queda libre
var _respiro := 0.0
var _la_golpeo := 0       # de quién fue ese golpe
var _barrido := 0.0       # cuánto le queda al gesto de haber acertado
## 1: el gesto hacia la derecha, como siempre. -1: espejado, hacia la izquierda.
var lado := 1.0

@onready var arana: Arana = get_parent()


func pedir() -> void:
	_pedido = MEMORIA


## Tiene la katana levantada.
func activo() -> bool:
	return _t < DURACION


## Todavía no puede hacer otra cosa.
func ocupado() -> bool:
	return _t < REPETIR and not _acertado


func ventana() -> float:
	return VENTANAS[_nivel]


## Baja la katana antes de tiempo. No borra la cuenta de toques seguidos.
func bajar() -> void:
	_barrido = 0.0
	_t = maxf(_t, DURACION)


## La golpearon de lleno.
func perder(golpe: Golpe) -> void:
	bajar()
	_la_golpeo = _quien(golpe)
	_pedido = 0.0
	_respiro = RESPIRO


func actualizar(delta: float, puede: bool) -> void:
	_t += delta
	_pedido -= delta
	_respiro -= delta
	_barrido -= delta
	if _pedido > 0.0 and puede and not ocupado() and not arana.katana.en_corte():
		_levantar()
	if _barrido > 0.0:
		_posar(BARRIDO)
	elif activo():
		_posar(GUARDIA)


func _posar(gesto: Dictionary) -> void:
	var c: Vector3 = gesto.cuerpo
	arana.patas.perfilar(c.x * lado, c.y, c.z)
	var al_frente := Basis(Vector3.UP, -arana.patas.giro_de_perfil())
	var espejo := Vector3(lado, 1.0, 1.0)  # la X es su izquierda: espejar es darla vuelta
	arana.katana.sostener(gesto.mano * espejo, al_frente * (gesto.hoja * espejo), al_frente * (gesto.filo * espejo))


func _levantar() -> void:
	lado = -lado if _t < AL_HILO else 1.0
	_nivel = mini(_nivel + 1, VENTANAS.size() - 1) if _t < SEGUIDO and not _acertado else 0
	if _nivel > 0 and not arana.estamina.gastar(EstaminaArana.DESVIO_SIN_PARAR):
		arana.estamina.esperar()  # sin nada también sale, pero no recupera
	_t = 0.0
	_pedido = 0.0
	_acertado = false
	_barrido = 0.0
	arana.katana.cancelar()
	arana.katana.apuntar()


## Lo que pregunta la vida antes de restar.
func defender(golpe: Golpe) -> Golpe.Resultado:
	if _respiro > 0.0 and not golpe.remata and (golpe.desviable or _quien(golpe) == _la_golpeo):
		return Golpe.Resultado.IGNORADO
	if not golpe.desviable or not activo():
		return Golpe.Resultado.RECIBIDO
	if _t > ventana() and not arana.estamina.aguantar(golpe.dano):
		return Golpe.Resultado.RECIBIDO
	golpe.punto = arana.katana.medio_de_la_hoja()
	_encarar(golpe)
	if _t > ventana():
		return Golpe.Resultado.GUARDIA
	_acertado = true
	_nivel = 0
	_barrido = BARRER
	desvio.emit(golpe)
	return Golpe.Resultado.DESVIADO


func _quien(golpe: Golpe) -> int:
	return golpe.autor.get_instance_id() if golpe.autor else 0


## Se da vuelta hacia el que le pegó, si no lo tenía de frente. Las chispas giran con ella: salen en la katana.
func _encarar(golpe: Golpe) -> void:
	var autor := golpe.autor as Node3D
	if not autor:
		return
	var d := autor.global_position - arana.global_position
	if arana.pegada:
		arana.mirar_colgada(d)
		return
	d.y = 0.0
	if d.length() < 0.05 or arana.global_basis.z.angle_to(d) <= deg_to_rad(FRENTE):
		return
	var giro := angle_difference(arana.rotation.y, atan2(d.x, d.z))
	arana.rotation.y += giro
	arana.mirar_hacia(Vector2(d.x, d.z))
	golpe.punto = arana.global_position + (golpe.punto - arana.global_position).rotated(Vector3.UP, giro)
