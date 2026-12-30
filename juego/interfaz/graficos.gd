class_name Graficos
## Los ajustes gráficos: qué se puede elegir, cómo se aplica y cómo se guarda (en la sección "graficos" del
## mismo archivo que Ajustes). De entrada todo queda como viene el juego (project.godot); lo aplica Pantalla
## al arrancar y la página Gráficos (menu_graficos.gd) cada vez que se cambia algo.

const SECCION := "graficos"
## clave: [nombre, [[valor, lo que se lee], ...]], en el orden de la pantalla.
const OPCIONES := {
	"resolucion": ["Resolución 3D", [[50, "50%"], [67, "67%"], [80, "80%"], [100, "100%"], [125, "125%"], [150, "150%"]]],
	"suavizado": ["Suavizado de bordes", [[0, "No"], [1, "2x"], [2, "4x"], [3, "8x"]]],
	"sombras": ["Sombras", [[0, "No"], [1, "Bajas"], [2, "Medias"], [3, "Altas"]]],
	"texturas": ["Texturas", [[0, "Bajas"], [1, "Medias"], [2, "Altas"], [3, "Ultra"]]],
	"limite": ["Límite de cuadros", [[0, "Sin límite"], [30, "30"], [60, "60"], [120, "120"], [144, "144"]]],
	"vsync": ["Sincronía vertical", [[0, "No"], [1, "Sí"]]],
	"completa": ["Pantalla completa", [[0, "No"], [1, "Sí"]]],
	"contador": ["Mostrar cuadros por segundo", [[0, "No"], [1, "Sí"]]],
}
## En el navegador de esto se encarga el navegador.
const SOLO_PC := ["vsync", "completa"]
## "Calidad" elige estas cuatro de una vez. "Alta" es como viene el juego en la PC.
const CALIDADES := [
	["Baja", {"resolucion": 67, "suavizado": 0, "sombras": 1, "texturas": 0}],
	["Media", {"resolucion": 100, "suavizado": 0, "sombras": 2, "texturas": 1}],
	["Alta", {"resolucion": 100, "suavizado": 1, "sombras": 3, "texturas": 2}],
	["Ultra", {"resolucion": 150, "suavizado": 2, "sombras": 3, "texturas": 3}],
]
## Lado del mapa de sombras del sol y de las luces sueltas, por nivel de sombras (el 0 las apaga).
const SOMBRA_SOL := [256, 2048, 4096, 8192]
const SOMBRA_LUCES := [256, 1024, 2048, 2048]
## Por nivel de texturas: cuánto se corre hacia la versión chica de cada pintura, y el filtro de las que se ven de costado.
const MIPMAP := [1.5, 0.5, 0.0, 0.0]
const FILTRO := [Viewport.ANISOTROPY_DISABLED, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X]

static var _valores := {}


static func valor(clave: String) -> int:
	_cargar()
	return _valores[clave]


static func poner(clave: String, cuanto: int) -> void:
	_cargar()
	_valores[clave] = cuanto
	aplicar()


## El número de calidad que coincide con lo elegido, o -1 si es una mezcla.
static func calidad() -> int:
	_cargar()
	for i in CALIDADES.size():
		var de_esta: Dictionary = CALIDADES[i][1]
		if de_esta.keys().all(func(k: String) -> bool: return _valores[k] == de_esta[k]):
			return i
	return -1


static func poner_calidad(cual: int) -> void:
	_cargar()
	_valores.merge(CALIDADES[cual][1], true)
	aplicar()


## Cómo viene el juego (en el navegador project.godot lo trae más liviano).
static func de_siempre() -> Dictionary:
	var sol: int = ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size")
	var escala: float = ProjectSettings.get_setting_with_override("rendering/scaling_3d/scale")
	return {
		"resolucion": roundi(escala * 100.0),
		"suavizado": int(ProjectSettings.get_setting_with_override("rendering/anti_aliasing/quality/msaa_3d")),
		"sombras": 1 if sol <= 2048 else (2 if sol <= 4096 else 3),
		"texturas": 2, "limite": 0, "vsync": 1, "completa": 0, "contador": 0,
	}


static func restaurar() -> void:
	_valores = de_siempre()
	aplicar()


static func guardar() -> void:
	_cargar()
	var cfg := ConfigFile.new()
	cfg.load(Ajustes.ARCHIVO)  # para no borrar lo que ya estaba
	for clave: String in _valores:
		cfg.set_value(SECCION, clave, _valores[clave])
	cfg.save(Ajustes.ARCHIVO)


static func _cargar() -> void:
	if not _valores.is_empty():
		return
	_valores = de_siempre()
	var cfg := ConfigFile.new()
	if cfg.load(Ajustes.ARCHIVO) == OK:
		for clave: String in _valores:
			_valores[clave] = int(cfg.get_value(SECCION, clave, _valores[clave]))


static func aplicar() -> void:
	_cargar()
	var arbol := Engine.get_main_loop() as SceneTree
	var vista := arbol.root
	var escala := _valores["resolucion"] / 100.0 as float
	# achicada, FSR la agranda sin que se vea tan borrosa (solo lo tiene el dibujado de la PC)
	var fsr := escala < 1.0 and RenderingServer.get_current_rendering_method() == "forward_plus"
	vista.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if fsr else Viewport.SCALING_3D_MODE_BILINEAR
	vista.scaling_3d_scale = escala
	vista.msaa_3d = _valores["suavizado"] as Viewport.MSAA
	var sombras: int = _valores["sombras"]
	RenderingServer.directional_shadow_atlas_set_size(SOMBRA_SOL[sombras], true)
	vista.positional_shadow_atlas_size = SOMBRA_LUCES[sombras]
	for luz: Node in vista.find_children("*", "Light3D", true, false):
		sombra_de(luz)
	vista.texture_mipmap_bias = MIPMAP[_valores["texturas"]]
	vista.anisotropic_filtering_level = FILTRO[_valores["texturas"]]
	Engine.max_fps = _valores["limite"]
	_ventana()
	Precarga.olvidar()  # con otro suavizado o sombras los dibujos se arman de nuevo


## Sin sombras se apaga la de cada luz, y se anota para devolvérsela después.
static func sombra_de(luz: Light3D) -> void:
	if valor("sombras") == 0:
		if luz.shadow_enabled:
			luz.set_meta("tenia_sombra", true)
			luz.shadow_enabled = false
	elif luz.has_meta("tenia_sombra"):
		luz.remove_meta("tenia_sombra")
		luz.shadow_enabled = true


static func _ventana() -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var vsync := DisplayServer.VSYNC_ENABLED if _valores["vsync"] else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)
	var modo := DisplayServer.window_get_mode()
	var completa := modo == DisplayServer.WINDOW_MODE_FULLSCREEN or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if completa != bool(_valores["completa"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if _valores["completa"] else DisplayServer.WINDOW_MODE_MAXIMIZED)


## F11 cambia la pantalla completa por su cuenta: se anota para que Gráficos diga lo mismo.
static func anotar_completa(si: bool) -> void:
	_cargar()
	_valores["completa"] = int(si)
	guardar()
