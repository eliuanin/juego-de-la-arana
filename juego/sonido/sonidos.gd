class_name Sonidos
## Todos los sonidos del juego pasan por acá: Sonidos.tocar(self, "corte").
## Cada nombre tiene varias versiones (corte_1.wav, corte_2.wav...): elige una al azar, nunca la misma dos
## veces seguidas, y le cambia apenas el tono y el volumen. Así un golpe repetido no suena a máquina.
## Los .wav los hace generar.py. Para sumar una versión alcanza con dejar el archivo con el número que sigue.

const CARPETAS := ["arana", "combate", "escorpion", "sapo", "juego", "ambiente", "gekko", "serpiente", "kuroyama"]
## La mezcla, en decibeles: cuánto se sube o se baja cada uno. Lo que no está, va en DE_SIEMPRE.
const DE_SIEMPRE := -5.0
const NIVEL := {
	"paso_tierra": -6.0, "paso_arena": -6.0, "paso_pared": -6.0, "salto": -8.0, "dash": -6.0, "aterriza": -7.0,
	"tela_tira": -5.0, "tela_pega": -5.0, "comer": -5.0, "curar": -8.0, "herida": -7.0,
	"corte": -7.0, "corte_fuerte": -5.0, "corte_cargado": -2.0, "cargada": -4.0, "carga": -12.0, "chispazo": -13.0,
	"desvio": -2.0, "guardia": -4.0, "golpe_arana": -4.0,
	"escorpion_paso": -12.0, "escorpion_amenaza": -6.0, "escorpion_pua": -2.0, "escorpion_chillido": -1.0,
	"escorpion_muerte": -2.0, "escorpion_chasquido": -11.0, "escorpion_pinza": -4.0, "escorpion_tenaza": -3.0, "escorpion_cola": -4.0,
	"escorpion_veneno": -4.0, "escorpion_veneno_cae": -5.0, "escorpion_agarra": -3.0, "escorpion_cruza": -4.0, "cria": -9.0, "cria_muere": -6.0,
	"tambor": -4.0, "tambor_doble": -3.0, "sapo_cae": -2.0,
	"sapo_tambor": -4.0, "sapo_tambor_doble": -3.0, "sapo_croa": -5.0, "sapo_aplasta": -1.0, "sapo_furia": 0.0, "sapo_muerte": -2.0,
	"sapo_seco": -1.0, "sapo_grave": 0.0, "sapo_piedra": -2.0,
	"gekko_lengua": -1.0, "gekko_camufla": -7.0,
	"serpiente_sisea": -6.0, "serpiente_muerde": -2.0, "serpiente_campana": -1.0, "serpiente_escamas": -9.0,
	"zumbido": -10.0, "aletazo": -2.0,
	"sapo_rebota": -4.0, "estomago": -6.0, "boton": -8.0, "portal": -7.0, "victoria": -5.0, "derrota": -5.0,
	"desierto": -11.0, "estanque": -8.0, "casa": -9.0, "rafaga": -13.0, "gota": -13.0, "bambu": -13.0, "madera_cruje": -16.0,
}
const TONO_AZAR := 0.05
const VOLUMEN_AZAR := 1.2
## El mismo sonido no vuelve a arrancar antes de esto, en milisegundos: dos pegados solo suenan más fuerte.
const ENTRE := 30
## Lo que pasa lejos de la araña se oye un poco menos: decibeles por metro, y como mucho.
const POR_METRO := 0.25
const LEJOS := 9.0

## Cómo suena el piso de este terrario. Lo pone ambiente.gd.
static var pasos := "paso_tierra"

static var _versiones := {}
static var _anterior := {}
static var _cuando := {}
## Mientras se prepara una pelea (estilo/precarga.gd) no suena nada.
static var mudo := false
static var _todos_cargados := false


## Carga todos de una: así ninguno se busca en el disco en medio de una pelea.
static func cargar_todos() -> void:
	if _todos_cargados:
		return
	_todos_cargados = true
	for carpeta: String in CARPETAS:
		for archivo: String in ResourceLoader.list_directory("res://sonido/" + carpeta):
			if archivo.ends_with("_1.wav"):
				versiones(archivo.trim_suffix("_1.wav"))


## Suena una vez. "en" es quién lo hace: si está lejos de la araña se oye más bajo. Sigue sonando aunque
## ese nodo desaparezca. No llamarla desde un _ready.
static func tocar(en: Node, nombre: String, db := 0.0, tono := 1.0) -> AudioStreamPlayer:
	if mudo or not en.is_inside_tree() or versiones(nombre).is_empty():
		return null
	var ahora := Time.get_ticks_msec()
	if ahora - _cuando.get(nombre, -ENTRE) < ENTRE:
		return null
	_cuando[nombre] = ahora
	var p := AudioStreamPlayer.new()
	p.stream = _elegir(nombre)
	p.volume_db = _nivel(nombre) + db - _lejania(en) + randf_range(-VOLUMEN_AZAR, VOLUMEN_AZAR)
	p.pitch_scale = maxf(tono * randf_range(1.0 - TONO_AZAR, 1.0 + TONO_AZAR), 0.05)
	p.bus = _bus(nombre)
	if nombre == "boton":  # los del menú suenan con el juego en pausa
		p.process_mode = Node.PROCESS_MODE_ALWAYS
	en.get_tree().root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## Prepara un sonido que se repite sin corte, colgado de "en". Arranca con play().
static func repetido(en: Node, nombre: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	# una copia: si no, el mismo sonido pedido con tocar() tampoco se corta nunca
	var s := versiones(nombre)[0].duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = roundi(s.get_length() * s.mix_rate)
	p.stream = s
	p.volume_db = _nivel(nombre)
	p.bus = _bus(nombre)
	en.add_child(p)
	return p


static func versiones(nombre: String) -> Array:
	if not _versiones.has(nombre):
		var lista := []
		for carpeta: String in CARPETAS:
			while ResourceLoader.exists("res://sonido/%s/%s_%d.wav" % [carpeta, nombre, lista.size() + 1]):
				lista.append(load("res://sonido/%s/%s_%d.wav" % [carpeta, nombre, lista.size() + 1]))
			if lista:
				break
		if lista.is_empty():
			push_error("No existe el sonido " + nombre)
		_versiones[nombre] = lista
	return _versiones[nombre]


static func _elegir(nombre: String) -> AudioStream:
	var lista := versiones(nombre)
	var i := randi() % lista.size()
	if lista.size() > 1 and i == _anterior.get(nombre, -1):
		i = (i + 1 + randi() % (lista.size() - 1)) % lista.size()
	_anterior[nombre] = i
	return lista[i]


static func _nivel(nombre: String) -> float:
	return NIVEL.get(nombre, DE_SIEMPRE)


static func _bus(nombre: String) -> StringName:
	var s: AudioStream = versiones(nombre)[0]
	return &"Ambiente" if s.resource_path.contains("/ambiente/") else &"Efectos"


static func _lejania(en: Node) -> float:
	var arana := en.get_tree().get_first_node_in_group("aranas") as Node3D
	if not arana or not en is Node3D:
		return 0.0
	return minf(arana.global_position.distance_to((en as Node3D).global_position) * POR_METRO, LEJOS)
