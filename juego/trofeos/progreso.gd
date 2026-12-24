class_name Progreso
## Lo que el jugador ya ganó y lo que lleva puesto. Se guarda en user://progreso.cfg (en el navegador,
## queda en el navegador) y se carga la primera vez que alguien lo pide.

## Las pruebas (--script) usan otro archivo, para no tocar lo que ganó el jugador.
static var archivo := "user://progreso_pruebas.cfg" if OS.get_cmdline_args().has("--script") else "user://progreso.cfg"

static var _cfg: ConfigFile


## Si ya venció a ese jefe ("escorpion").
static func vencido(jefe: String) -> bool:
	return _leer().get_value("vencidos", jefe, false)


## Anota la victoria. Devuelve si es la primera vez.
static func vencer(jefe: String) -> bool:
	if vencido(jefe):
		return false
	_leer().set_value("vencidos", jefe, true)
	_leer().save(archivo)
	return true


static func sombrero_puesto() -> bool:
	return vencido("escorpion") and _leer().get_value("puesto", "sombrero", false)


static func poner_sombrero(si: bool) -> void:
	_leer().set_value("puesto", "sombrero", si)
	if si:
		_leer().set_value("puesto", "tambor", false)
	_leer().save(archivo)


## El tambor del sapo. Ponérselo saca el sombrero, y al revés: se elige uno.
static func tambor_puesto() -> bool:
	return vencido("sapo") and _leer().get_value("puesto", "tambor", false)


static func poner_tambor(si: bool) -> void:
	_leer().set_value("puesto", "tambor", si)
	if si:
		_leer().set_value("puesto", "sombrero", false)
	_leer().save(archivo)


## Vuelve a leer el archivo la próxima vez.
static func olvidar() -> void:
	_cfg = null


static func _leer() -> ConfigFile:
	if not _cfg:
		_cfg = ConfigFile.new()
		_cfg.load(archivo)
	return _cfg
