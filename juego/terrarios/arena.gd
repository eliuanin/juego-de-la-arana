class_name Arena
extends Terrario
## Escenario de pelea hecho con formas básicas. Las paredes, rocas y salientes son las de la escena:
## se mueven y se agrandan desde el editor. Si cambia el tamaño, cambiar también "interior".
##
## Para subir: telaraña a la pared, por encima de un saliente, y la araña cae parada arriba.
## Las cajas son los choques. Si una tiene un modelo colgado, la caja no se dibuja (layers = 0) y se ve el modelo.
## Los salientes, la rama y la cueva están solo en la capa 1: frenan a la araña y no al escorpión.

## Desde cuánto por debajo de un saliente la araña cuenta como parada arriba.
const TOLERANCIA := 0.6
## Lo que se mete entre la cámara y la araña se esconde antes de llegar a taparla. Cada par es cuánto se
## agranda la pieza y a qué distancia de la araña se deja de mirar: el margen es grande junto a la cámara y se
## afina al llegar a la araña, así lo que ella tiene adelante (el saliente al que va a subir) no desaparece.
const MARGENES: Array[Vector2] = [Vector2(4.0, 5.6), Vector2(2.0, 3.0), Vector2(0.6, 1.0), Vector2(0.0, 0.0)]
## Lo que está parado en el piso (rocas, postes, faroles, plantas) se esconde con menos margen: si no,
## desaparecería con solo pasarle al lado.
const MARGENES_PISO: Array[Vector2] = [Vector2(2.0, 3.0), Vector2(0.6, 1.0), Vector2(0.0, 0.0)]
## Una pieza ya escondida usa márgenes un poco mayores, para no titilar en el borde.
const AGUANTE := 1.15
## Cuánto antes de atravesar una pared se esconde la pared.
const ANTES_PARED := 0.6
## A esta distancia de una pieza la cámara cuenta como metida adentro.
const PEGADA_CAMARA := 0.5
## Más bajo que esto no tapa nada (charcos, piedritas).
const ALTO_MINIMO := 1.0

## Lo que cuelga en lo alto y puede tapar la vista: se esconde y deja la sombra.
@export var altas: Array[StringName] = [&"Rama", &"BarraLampara", &"Lampara"]

## Lo macizo que llega al piso y se trepa: se esconde solo si tapa a la araña, nunca porque tape al jefe
## fijado. Si no, desaparecería justo cuando la araña se cubre detrás.
@export var macizas: Array[StringName] = []

## La capa que frena solo al escorpión: ver "LimiteJefe" en la escena. Lo que mide menos que ALTO_JEFE lo pisa.
const CAPA_JEFE := 32
const ALTO_JEFE := 2.0

## Una cosa del escenario que se esconde entera.
class Pieza:
	var nodo: Node3D
	var mallas: Array[GeometryInstance3D] = []
	var sombras: Array[int] = []
	var capas: Array[int] = []
	var velos: Array[MeshInstance3D] = []  # las copias translúcidas; se arman la primera vez
	var caja: AABB          # todo lo que se ve, en los ejes de la pieza
	var techo: AABB         # donde se puede parar la araña
	var lado := ""          # la pared de la que sale, si es un saliente
	var del_piso := false
	var tapa_al_jefe := false
	var choca := false      # tiene choque propio
	var grande := false     # ocupa media pecera: se esconde solo si de verdad la tapa, no por estar cerca
	var escondida := false
	var velada := false     # se están viendo sus copias translúcidas
	var _fuerza := 0.0
	var _alcance: AABB      # la caja en el mundo, con el margen más grande
	var _donde: Transform3D

	## Si esa línea pasa cerca. Es una cuenta rápida que descarta casi todas las piezas antes de mirar de verdad.
	func cerca(desde: Vector3, hasta: Vector3) -> bool:
		if _donde != nodo.global_transform or not _alcance.has_volume():
			_donde = nodo.global_transform
			_alcance = _donde * caja.grow(MARGENES[0].x * AGUANTE + 0.1)
		return _alcance.intersects_segment(desde, hasta) != null

	## La saca de la vista de la cámara. En su lugar se ven las copias translúcidas: ver velar().
	func esconder(si: bool) -> void:
		if si == escondida:
			return
		escondida = si
		for i in mallas.size():
			if sombras[i] == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				mallas[i].layers = 0 if si else capas[i]
			else:  # deja la sombra
				mallas[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if si else sombras[i]

	## Si la cámara está metida adentro, o tan pegada que se la mete.
	func con_camara(camara: Vector3) -> bool:
		return caja.grow(PEGADA_CAMARA).has_point(nodo.to_local(camara))

	## Muestra las copias translúcidas mientras la pieza está escondida, y las lleva de a poco a esa fuerza.
	func velar(fuerza: float, paso: float, camara: Vector3, arena: Terrario) -> void:
		if velos.is_empty() and escondida:
			for i in mallas.size():
				if mallas[i] is MeshInstance3D and capas[i] != 0:
					velos.append(arena._velo_de(mallas[i]))
		if escondida and not velada:
			_fuerza = VELO_ENTRA
		_fuerza = lerpf(_fuerza, fuerza, paso)
		var adentro := float(con_camara(camara))
		for velo in velos:
			if velada != escondida:
				velo.visible = escondida
			if escondida:
				velo.set_instance_shader_parameter("fuerza", _fuerza)
				velo.set_instance_shader_parameter("adentro", adentro)
		velada = escondida

## Con la cámara afuera, que no se esconda la pared que tiene adelante.
var con_paredes := false
var _piezas: Array[Pieza] = []
var _mapa: Image            # la pintura del piso del jardín del sapo


func _ready() -> void:
	add_to_group("terrario")
	for parte: String in ["Modelo", "Decorado", "Afuera"]:
		if has_node(parte):
			EstiloMundo.vestir(get_node(parte))
	if has_node("Afuera"):
		for malla: MeshInstance3D in $Afuera.find_children("*", "MeshInstance3D", true, false):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_poner_capas()
	_poner_luces()
	_juntar_piezas.call_deferred()  # las formas CSG recién tienen tamaño después de armarse
	if OS.has_feature("web"):
		_aliviar()


## Los choques que trae un modelo salen en la capa 1 (la araña). Si la pieza dice otra cosa en su dato "capa", va esa:
## 9 = además tapa los ataques del sapo, 17 = además lo frena.
func _poner_capas() -> void:
	for pieza in modelo.find_children("*", "Node3D"):
		if pieza.has_meta("capa"):
			for cuerpo: StaticBody3D in pieza.find_children("*", "StaticBody3D", true, false):
				if not cuerpo.has_meta("capa"):
					cuerpo.collision_layer = pieza.get_meta("capa")


## Los faroles alumbran pintados: le dicen a cada material dónde están. La arena de los médanos es la del piso.
func _poner_luces() -> void:
	var focos := PackedVector4Array()
	for f: Node3D in modelo.find_children("Farol*", "", false):
		var p := f.position + Vector3.UP * 2.1
		focos.append(Vector4(p.x, p.y, p.z, 4.6))
	if has_node("Decorado/Lomas"):
		_vestir_jardin()
	if focos.is_empty() or not has_node("Decorado/Medanos"):
		EstiloMundo.poner_focos(PackedVector4Array())  # los materiales se comparten: que no queden los de otra arena
		return
	EstiloMundo.poner_focos(focos)
	focos.resize(4)
	var arena := ($Modelo/Piso as CSGBox3D).material as ShaderMaterial
	arena.set_shader_parameter("focos", focos)
	for malla: MeshInstance3D in $Decorado/Medanos.find_children("*", "MeshInstance3D", true, false):
		malla.material_override = arena


## El jardín del sapo: las lomas llevan la misma pintura que el piso, que ya sabe dónde está cada farol.
func _vestir_jardin() -> void:
	var piso := ($Modelo/Piso as CSGBox3D).material as ShaderMaterial
	var faroles := PackedVector3Array()
	for f: Node3D in $Modelo/Faroles.get_children():
		faroles.append(Vector3(f.position.x, f.position.z, 4.4))
	faroles.resize(8)
	piso.set_shader_parameter("faroles", faroles)
	for malla: MeshInstance3D in $Decorado/Lomas.find_children("*", "MeshInstance3D", true, false):
		malla.material_override = piso


## En el navegador cada luz vuelve a dibujar todo lo que alumbra: la de la lámpara es decorado y se
## apaga, y la sombra del sol se calcula una sola vez y cubre solo la zona de la pelea.
func _aliviar() -> void:
	var lampara := get_node_or_null("LuzLampara") as Light3D
	if lampara:
		lampara.visible = false
	var sol := get_node_or_null("Sol") as DirectionalLight3D
	if sol:  # una sola pasada de sombra (las divisiones dibujan todo otra vez) y solo cerca de la pelea
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sol.directional_shadow_max_distance = 35.0
	if has_node("Decorado/Medanos") or has_node("Decorado/Lomas"):  # los adornos ya tienen su sombra pintada en la arena
		for malla: MeshInstance3D in $Decorado.find_children("*", "MeshInstance3D", true, false):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Todo lo que puede tapar: lo que hay en el modelo y en el decorado, menos piso, paredes y tapa.
## Una pieza nueva en la escena entra sola.
func _juntar_piezas() -> void:
	for nodo: Node3D in modelo.get_children():
		var nombre := String(nodo.name)
		if nombre == "Piso" or nombre == "Tapa" or nombre.begins_with("Pared"):
			continue
		if nombre.begins_with("Salientes"):
			for s: Node3D in nodo.get_children():
				_sumar_pieza(s, nombre.trim_prefix("Salientes"), false, true)
		elif nodo is GeometryInstance3D or nodo.scene_file_path or nodo.name in altas:
			var alta := nodo.name in altas
			_sumar_pieza(nodo, "", not alta, alta)
		else:  # un grupo, como los faroles
			for n: Node3D in nodo.get_children():
				_sumar_pieza(n, "", true, false)
	if not has_node("Decorado"):
		return
	for nodo: Node3D in $Decorado.get_children():
		if nodo is GeometryInstance3D or nodo.scene_file_path:
			_sumar_pieza(nodo, "", true, false)
		else:
			for n: Node3D in nodo.get_children():
				_sumar_pieza(n, "", true, false)


## Con el dato "fija" la pieza nunca se esconde (los juncos y piedras del estanque, que son una sola malla ancha y baja).
## Con el dato "grande" se esconde aunque ocupe media pecera (el tronco del ring de Kuroyama, con la araña atrás).
## Con el dato "sin_sombra" no hace sombra (los troncos colgantes: caía partida en pedazos en el medio de la pelea).
func _sumar_pieza(nodo: Node3D, lado: String, del_piso: bool, tapa_al_jefe: bool) -> void:
	if nodo.has_meta("fija"):
		return
	var p := Pieza.new()
	p.nodo = nodo
	p.lado = lado
	p.del_piso = del_piso
	p.tapa_al_jefe = tapa_al_jefe
	p.grande = nodo.has_meta("grande")
	var cuerpos := nodo.find_children("*", "StaticBody3D", true, false)
	p.choca = (nodo is CSGShape3D and (nodo as CSGShape3D).use_collision) or not cuerpos.is_empty()
	var candidatas := nodo.find_children("*", "GeometryInstance3D", true, false)
	candidatas.push_front(nodo)
	for malla in candidatas:
		if not malla is GeometryInstance3D or (malla is CSGShape3D and not malla.is_root_shape()):
			continue
		var caja: AABB = nodo.global_transform.affine_inverse() * malla.global_transform * malla.get_aabb()
		p.caja = p.caja.merge(caja) if p.mallas else caja
		if nodo is CSGShape3D and nodo.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			malla.cast_shadow = nodo.cast_shadow  # el modelo colgado hace la sombra que diga su caja
		if nodo.has_meta("sin_sombra"):
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.mallas.append(malla)
		p.sombras.append(malla.cast_shadow)
		p.capas.append(malla.layers)
	if not p.mallas:
		return
	p.techo = (nodo as CSGShape3D).get_aabb() if nodo is CSGShape3D else p.caja
	var tamano := (nodo.global_transform * p.caja).size
	if del_piso and has_node("LimiteJefe") and tamano.y > ALTO_JEFE and tamano.x < INTERIOR.size.x * 0.5:
		for cuerpo: StaticBody3D in cuerpos:
			cuerpo.collision_layer |= CAPA_JEFE
	# los detalles del piso son una sola malla del tamaño del terrario: no tapan
	if tamano.y >= ALTO_MINIMO or not del_piso:
		if not del_piso or tamano.x < INTERIOR.size.x * 0.5 or p.grande:
			_piezas.append(p)


## En el jardín del sapo lo dice el mismo mapa con que se pinta el piso (ver sapo/piso_jardin.gdshader).
func suelo_en(punto: Vector3) -> StringName:
	if not has_node("Decorado/Lomas"):
		return &"arena" if has_node("Decorado/Medanos") else &"tierra"
	if not _mapa:
		var pintura := (($Modelo/Piso as CSGBox3D).material as ShaderMaterial).get_shader_parameter("mapa") as Texture2D
		_mapa = pintura.get_image() if pintura else null
		if not _mapa:
			return &"musgo"
	var p := to_local(punto)
	var u := (Vector2(p.x, p.z) / (Vector2(interior.size.x, interior.size.z)) + Vector2(0.5, 0.5)).clampf(0.0, 0.999)
	var c := _mapa.get_pixelv(Vector2i(u * Vector2(_mapa.get_size())))
	return &"agua" if c.r < 0.5 else (&"grava" if c.g < 0.5 else &"musgo")


## La altura donde se para la araña arriba de un saliente.
func techo_de(saliente: Node3D) -> float:
	for p in _piezas:
		if p.nodo == saliente:
			return (saliente.global_transform * p.techo).end.y
	return saliente.global_position.y


## Si esa pieza del escenario está escondida porque tapaba. El choque sigue estando.
func escondida(nodo: Node) -> bool:
	for p in _piezas:
		if p.escondida and (p.nodo == nodo or p.nodo.is_ancestor_of(nodo)):
			return true
	return false


## Esconde lo que queda entre la cámara y la pelea. El choque sigue estando.
## También en la vista de lejos (C): acá las paredes son macizas.
func despejar_vista(camara: Vector3, _activo := true) -> void:
	var p := camara - global_position
	var ocultas := {
		"Fondo": p.z < INTERIOR.position.z + ANTES_PARED,
		"Frente": p.z > INTERIOR.end.z - ANTES_PARED,
		"Izquierda": p.x < INTERIOR.position.x + ANTES_PARED,
		"Derecha": p.x > INTERIOR.end.x - ANTES_PARED,
	}
	for lado: String in ocultas:
		(modelo.get_node("Pared" + lado) as Node3D).visible = con_paredes or not ocultas[lado]
	var tapa := modelo.get_node_or_null("Tapa") as Node3D
	if tapa:  # mirando desde arriba del terrario, el tejido no molesta
		tapa.visible = p.y < INTERIOR.end.y
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	var agarre := _agarre(arana)
	var paso := 1.0 - exp(-VELO_RAPIDEZ * get_process_delta_time())
	for pieza in _piezas:
		pieza.esconder(_molesta(pieza, camara, arana, ocultas.get(pieza.lado, false)))
		if pieza.escondida or pieza.velada:
			# aquella de la que está agarrada se ve más, así no parece flotar
			var suya: bool = (agarre != null and (pieza.nodo == agarre or pieza.nodo.is_ancestor_of(agarre))) or _parada_en(pieza, arana)
			pieza.velar(VELO_AGARRE if suya else VELO, paso, camara, self)
	_despejar_postes(camara, arana)


## El choque del que está agarrada la araña, si está trepada a algo.
func _agarre(arana: Node3D) -> Node:
	if not arana or not arana.get("pegada"):
		return null
	var punto: Vector3 = arana.get("_punto_pared")
	var normal: Vector3 = arana.get("_normal_pared")
	var q := PhysicsRayQueryParameters3D.create(punto + normal * 0.5, punto - normal * 0.5, 1 | 8 | 16)
	return get_world_3d().direct_space_state.intersect_ray(q).get("collider")


## Si la araña está parada arriba de esa pieza.
func _parada_en(pieza: Pieza, arana: Node3D) -> bool:
	if not arana:
		return false
	var pies := pieza.nodo.to_local(arana.global_position)
	var techo := pieza.techo.end.y
	return pies.y > techo - TOLERANCIA and pieza.techo.grow(Arana.RADIO).has_point(Vector3(pies.x, techo, pies.z))


func _donde_fijado() -> Vector3:
	return fijado.donde_esta() if fijado.has_method("donde_esta") else fijado.global_position


func _molesta(pieza: Pieza, camara: Vector3, arana: Node3D, sin_pared: bool) -> bool:
	if not arana:
		return sin_pared
	var mira_al_jefe := pieza.tapa_al_jefe and is_instance_valid(fijado)
	if not sin_pared and not pieza.cerca(camara, arana.global_position + Vector3.UP) \
			and not (mira_al_jefe and pieza.cerca(camara, _donde_fijado() + Vector3.UP)):
		return false
	var pies := pieza.nodo.to_local(arana.global_position)
	var arriba := pies.y > pieza.techo.end.y - TOLERANCIA
	var parada := _parada_en(pieza, arana)
	if pieza.con_camara(camara):
		return true  # la cámara se metió adentro: entera taparía toda la pantalla
	if sin_pared and not arriba:
		return true
	var desde := pieza.nodo.to_local(camara)
	var cuerpo := pieza.nodo.to_local(arana.global_position + Vector3.UP)
	var tapa: bool
	if pieza.choca and (pieza.grande or pieza.caja.has_point(cuerpo)):  # al lado de una forma que no es una caja: mide de verdad
		tapa = _choca_en_el_medio(pieza, camara, arana.global_position + Vector3.UP)
	else:
		# trepada o parada en la pieza se tiene que ver: ahí cuenta solo si de verdad la tapa
		var trepada: bool = parada or arana.get("pegada") and pieza.caja.grow(Arana.RADIO + 0.3).has_point(cuerpo)
		tapa = pieza.caja.intersects_segment(desde, cuerpo) != null if trepada else _tapa_a(pieza, desde, cuerpo)
	if tapa:
		return true
	return not parada and mira_al_jefe \
		and pieza.caja.intersects_segment(desde, pieza.nodo.to_local(_donde_fijado() + Vector3.UP)) != null


func _tapa_a(pieza: Pieza, desde: Vector3, cuerpo: Vector3) -> bool:
	var largo := desde.distance_to(cuerpo)
	for m in MARGENES_PISO if pieza.del_piso else MARGENES:
		var hasta := cuerpo.move_toward(desde, minf(m.y, largo))
		if pieza.caja.grow(m.x * (AGUANTE if pieza.escondida else 1.0)).intersects_segment(desde, hasta) != null:
			return true
	return false


func _choca_en_el_medio(pieza: Pieza, camara: Vector3, cuerpo: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(camara, cuerpo, 1 | 8 | 16)
	var saltear: Array[RID] = []
	for i in 8:
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if not r:
			return false
		if r.collider == pieza.nodo or pieza.nodo.is_ancestor_of(r.collider):
			return true
		saltear.append(r.rid)
		q.exclude = saltear
	return false


## Los postes de las esquinas del marco, con la cámara afuera del terrario.
func _marcos() -> Array[Node]:
	return $Afuera.find_children("Marco", "", false) + $Afuera.find_children("Poste*", "", false) if has_node("Afuera") else []
