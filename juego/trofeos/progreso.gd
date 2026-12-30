class_name Progreso
## Lo que el jugador ya ganó y lo que lleva puesto. Se guarda en user://progreso.cfg (en el navegador,
## queda en el navegador) y se carga la primera vez que alguien lo pide.

## Las pruebas (--script) usan otro archivo, para no tocar lo que ganó el jugador.
static var archivo := "user://progreso_pruebas.cfg" if OS.get_cmdline_args().has("--script") else "user://progreso.cfg"

## En qué orden se pelea con los jefes. Un jefe nuevo va en su lugar de esta lista.
const ORDEN: Array[String] = ["escorpion", "sapo", "mantis", "gekko", "serpiente", "kuroyama"]

static var _cfg: ConfigFile


## Si ya venció a ese jefe ("escorpion").
static func vencido(jefe: String) -> bool:
	return _leer().get_value("vencidos", jefe, false)


## A cuál le toca ahora: el primero del orden al que todavía no le ganó. "" si ya les ganó a todos.
static func toca() -> String:
	for jefe in ORDEN:
		if not vencido(jefe):
			return jefe
	return ""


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
	_poner("sombrero", si)


## El tambor del sapo.
static func tambor_puesto() -> bool:
	return vencido("sapo") and _leer().get_value("puesto", "tambor", false)


static func poner_tambor(si: bool) -> void:
	_poner("tambor", si)


## Las garras fantasma de la mantis.
static func garras_puestas() -> bool:
	return vencido("mantis") and _leer().get_value("puesto", "garras", false)


static func poner_garras(si: bool) -> void:
	_poner("garras", si)


## El farol del gekko.
static func farol_puesto() -> bool:
	return vencido("gekko") and _leer().get_value("puesto", "farol", false)


static func poner_farol(si: bool) -> void:
	_poner("farol", si)


## El obi de Kiyohime.
static func obi_puesto() -> bool:
	return vencido("serpiente") and _leer().get_value("puesto", "obi", false)


static func poner_obi(si: bool) -> void:
	_poner("obi", si)


## El abanico y el cinto de Kuroyama.
static func abanico_puesto() -> bool:
	return vencido("kuroyama") and _leer().get_value("puesto", "abanico", false)


static func poner_abanico(si: bool) -> void:
	_poner("abanico", si)


## Se lleva una prenda por vez: ponerse una saca las otras.
static func _poner(prenda: String, si: bool) -> void:
	if si:
		for otra: String in ["sombrero", "tambor", "garras", "farol", "obi", "abanico"]:
			_leer().set_value("puesto", otra, false)
	_leer().set_value("puesto", prenda, si)
	_leer().save(archivo)


## Vuelve a leer el archivo la próxima vez.
static func olvidar() -> void:
	_cfg = null


static func _leer() -> ConfigFile:
	if not _cfg:
		_cfg = ConfigFile.new()
		_cfg.load(archivo)
		if _cfg.get_value("vencidos", "gecko", false):  # así se guardaba el gekko hasta la v1.66
			_cfg.set_value("vencidos", "gekko", true)
			_cfg.erase_section_key("vencidos", "gecko")
	return _cfg
