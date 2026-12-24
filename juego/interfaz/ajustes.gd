class_name Ajustes
## Lo que el jugador elige en Opciones: los volúmenes y la sensibilidad de la cámara. Se guarda en
## user://ajustes.cfg (en el navegador queda guardado en el navegador) y se carga la primera vez que
## alguien lo pide.

const ARCHIVO := "user://ajustes.cfg"
## Volumen de 0 a 1 para cada bus de sonido. "Ambiente" es el sonido de fondo y la música.
const BUSES := {"volumen_general": &"Master", "volumen_musica": &"Ambiente", "volumen_efectos": &"Efectos"}
const DE_SIEMPRE := {
	"volumen_general": 1.0, "volumen_musica": 1.0, "volumen_efectos": 1.0,
	"sensibilidad_mouse": 1.0, "sensibilidad_mando": 1.0,
}

static var _valores := {}


static func valor(clave: String) -> float:
	_cargar()
	return _valores[clave]


static func poner(clave: String, cuanto: float) -> void:
	_cargar()
	_valores[clave] = cuanto
	_aplicar(clave)


## Guarda todo en el archivo; se llama al salir de Opciones, no en cada movida del deslizador.
static func guardar() -> void:
	_cargar()
	var cfg := ConfigFile.new()
	for clave: String in _valores:
		cfg.set_value("ajustes", clave, _valores[clave])
	cfg.save(ARCHIVO)


static func _cargar() -> void:
	if not _valores.is_empty():
		return
	var cfg := ConfigFile.new()
	var hay := cfg.load(ARCHIVO) == OK
	for clave: String in DE_SIEMPRE:
		_valores[clave] = float(cfg.get_value("ajustes", clave, DE_SIEMPRE[clave])) if hay else DE_SIEMPRE[clave]
		_aplicar(clave)


static func _aplicar(clave: String) -> void:
	if not BUSES.has(clave):
		return
	var bus := AudioServer.get_bus_index(BUSES[clave])
	if bus < 0:
		return
	var v: float = _valores[clave]
	AudioServer.set_bus_mute(bus, v <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.001)))
