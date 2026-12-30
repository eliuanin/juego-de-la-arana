class_name Ajustes
## Lo que el jugador elige en Opciones: los volúmenes, la cámara (vista y sensibilidad), los controles y el modo inmortal. Se guarda en
## user://ajustes.cfg (en el navegador queda guardado en el navegador) y se carga la primera vez que
## alguien lo pide.

const ARCHIVO := "user://ajustes.cfg"
## Volumen de 0 a 1 para cada bus de sonido. "Ambiente" es el sonido de fondo y la música.
const BUSES := {"volumen_general": &"Master", "volumen_musica": &"Ambiente", "volumen_efectos": &"Efectos"}
const DE_SIEMPRE := {
	"volumen_general": 1.0, "volumen_musica": 1.0, "volumen_efectos": 1.0,
	"sensibilidad_mouse": 1.0, "sensibilidad_mando": 1.0,
	"vista_camara": 0.0,  # 0: la normal; 1: la misma que queda al fijar a un enemigo
	"inmortal": 0.0,  # para probar el juego: con 1 los golpes se sienten, pero no sacan vida
	"laminas_historia": 0.0,  # la intro y la leyenda de cada jefe; vienen apagadas
}

## Las acciones que se pueden cambiar en Controles, en el orden en que se muestran. Las de moverse
## cambian solo la tecla (las flechas y la palanca quedan); el mando se mueve siempre con la palanca.
const CONTROLES := [
	["mover_adelante", "Adelante"], ["mover_atras", "Atrás"],
	["mover_izquierda", "Izquierda"], ["mover_derecha", "Derecha"],
	["saltar", "Saltar / soltarse"], ["dash", "Dash (mantener: correr)"],
	["atacar", "Atacar"], ["desviar", "Desviar"], ["telarana", "Telaraña"],
	["comer", "Comer una mosca"], ["usar", "Usar (mesita, estatua)"], ["fijar", "Fijar enemigo"], ["cambiar_camara", "Cambiar cámara"],
	["pausa", "Pausa"],
]
const SOLO_TECLA := ["mover_adelante", "mover_atras", "mover_izquierda", "mover_derecha"]

static var _valores := {}
static var _controles_cargados := false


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
	cfg.load(ARCHIVO)  # para no borrar lo que ya estaba
	for clave: String in _valores:
		cfg.set_value("ajustes", clave, _valores[clave])
	if cfg.has_section("controles"):
		cfg.erase_section("controles")
	for c: Array in CONTROLES:
		if _cambiada(c[0]):
			cfg.set_value("controles", c[0], InputMap.action_get_events(c[0]).map(_guardar_evento))
	cfg.save(ARCHIVO)


static func _cargar() -> void:
	if not _valores.is_empty():
		return
	var cfg := ConfigFile.new()
	var hay := cfg.load(ARCHIVO) == OK
	for clave: String in DE_SIEMPRE:
		_valores[clave] = float(cfg.get_value("ajustes", clave, DE_SIEMPRE[clave])) if hay else DE_SIEMPRE[clave]
		_aplicar(clave)
	if hay and not _controles_cargados and cfg.has_section("controles"):
		for accion: String in cfg.get_section_keys("controles"):
			if not InputMap.has_action(accion):
				continue
			var eventos := []
			for d: Variant in cfg.get_value("controles", accion, []):
				var ev := _leer_evento(d)
				if ev:
					eventos.append(ev)
			if not eventos.is_empty():
				InputMap.action_erase_events(accion)
				for ev: InputEvent in eventos:
					InputMap.action_add_event(accion, ev)
	_controles_cargados = true


## Controles: el primer evento de teclado (tecla o mouse) o de mando (botón o gatillo) de una acción.
static func control(accion: String, de_mando: bool) -> InputEvent:
	_cargar()
	for ev: InputEvent in InputMap.action_get_events(accion):
		if es_de_mando(ev) == de_mando:
			return ev
	return null


static func es_de_mando(ev: InputEvent) -> bool:
	return ev is InputEventJoypadButton or ev is InputEventJoypadMotion


## Pone "nuevo" en lugar del control de ese tipo de la acción. Si otra acción de la lista ya lo usaba,
## esa se queda con el que tenía esta: se intercambian. Devuelve el nombre de la otra, o "".
static func cambiar_control(accion: String, nuevo: InputEvent) -> String:
	_cargar()
	var de_mando := es_de_mando(nuevo)
	var viejo := control(accion, de_mando)
	var otra := ""
	for c: Array in CONTROLES:
		if c[0] == accion:
			continue
		for ev: InputEvent in InputMap.action_get_events(c[0]):
			if _mismo(ev, nuevo):
				InputMap.action_erase_event(c[0], ev)
				if viejo:
					InputMap.action_add_event(c[0], viejo)
				otra = c[1]
	if viejo:
		InputMap.action_erase_event(accion, viejo)
	InputMap.action_add_event(accion, nuevo)
	return otra


static func restaurar_controles() -> void:
	InputMap.load_from_project_settings()
	guardar()


static func nombre_control(ev: InputEvent) -> String:
	if ev == null:
		return "—"
	if ev is InputEventKey:
		var k: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
		return TECLAS.get(k, OS.get_keycode_string(k))
	if ev is InputEventMouseButton:
		return MOUSE.get(ev.button_index, "Mouse %d" % ev.button_index)
	if ev is InputEventJoypadButton:
		return BOTONES.get(ev.button_index, "Botón %d" % ev.button_index)
	if ev is InputEventJoypadMotion:
		return EJES.get(ev.axis, "Eje %d" % ev.axis)
	return "?"


const TECLAS := {KEY_SPACE: "Espacio", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_ESCAPE: "Esc",
	KEY_TAB: "Tab", KEY_ENTER: "Enter", KEY_BACKSPACE: "Borrar", KEY_UP: "Flecha arriba", KEY_DOWN: "Flecha abajo",
	KEY_LEFT: "Flecha izq.", KEY_RIGHT: "Flecha der.", KEY_CAPSLOCK: "Bloq Mayús"}
const MOUSE := {MOUSE_BUTTON_LEFT: "Clic izq.", MOUSE_BUTTON_RIGHT: "Clic der.", MOUSE_BUTTON_MIDDLE: "Rueda (clic)",
	MOUSE_BUTTON_XBUTTON1: "Mouse atrás", MOUSE_BUTTON_XBUTTON2: "Mouse adelante"}
const BOTONES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "Vista",
	JOY_BUTTON_GUIDE: "Xbox", JOY_BUTTON_START: "Menú", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_DPAD_UP: "Cruceta arriba",
	JOY_BUTTON_DPAD_DOWN: "Cruceta abajo", JOY_BUTTON_DPAD_LEFT: "Cruceta izq.", JOY_BUTTON_DPAD_RIGHT: "Cruceta der."}
const EJES := {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}


static func _mismo(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return a.physical_keycode == b.physical_keycode and a.keycode == b.keycode
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return a.button_index == b.button_index
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return a.button_index == b.button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		return a.axis == b.axis and signf(a.axis_value) == signf(b.axis_value)
	return false


## Si la acción quedó distinta de como viene el juego.
static func _cambiada(accion: String) -> bool:
	var de_fabrica: Array = ProjectSettings.get_setting("input/" + accion, {}).get("events", [])
	var ahora := InputMap.action_get_events(accion)
	if de_fabrica.size() != ahora.size():
		return true
	for ev: InputEvent in ahora:
		if not de_fabrica.any(func(f: InputEvent) -> bool: return _mismo(f, ev)):
			return true
	return false


static func _guardar_evento(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		return {"tipo": "tecla", "fisica": ev.physical_keycode, "codigo": ev.keycode}
	if ev is InputEventMouseButton:
		return {"tipo": "mouse", "boton": ev.button_index}
	if ev is InputEventJoypadButton:
		return {"tipo": "boton", "boton": ev.button_index}
	if ev is InputEventJoypadMotion:
		return {"tipo": "eje", "eje": ev.axis, "valor": ev.axis_value}
	return {}


static func _leer_evento(d: Variant) -> InputEvent:
	if not d is Dictionary:
		return null
	match d.get("tipo", ""):
		"tecla":
			var k := InputEventKey.new()
			k.physical_keycode = int(d.get("fisica", 0)) as Key
			k.keycode = int(d.get("codigo", 0)) as Key
			return k
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = int(d.get("boton", 1)) as MouseButton
			return m
		"boton":
			var b := InputEventJoypadButton.new()
			b.button_index = int(d.get("boton", 0)) as JoyButton
			return b
		"eje":
			var e := InputEventJoypadMotion.new()
			e.axis = int(d.get("eje", 0)) as JoyAxis
			e.axis_value = float(d.get("valor", 1.0))
			return e
	return null


static func _aplicar(clave: String) -> void:
	if not BUSES.has(clave):
		return
	var bus := AudioServer.get_bus_index(BUSES[clave])
	if bus < 0:
		return
	var v: float = _valores[clave]
	AudioServer.set_bus_mute(bus, v <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.001)))
