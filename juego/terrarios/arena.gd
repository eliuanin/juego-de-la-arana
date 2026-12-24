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
	var escondida := false
	var velada := false     # escondida, pero se ve translúcida

	func esconder(si: bool) -> void:
		if si == escondida:
			return
		escondida = si
		for i in mallas.size():
			if sombras[i] == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				mallas[i].layers = 0 if si else capas[i]
			else:  # deja la sombra
				mallas[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if si else sombras[i]

	func velar(si: bool, arena: Arena) -> void:
		if si == velada:
			return
		velada = si
		if velos.is_empty():
			for malla in mallas:
				if malla is MeshInstance3D and capas[mallas.find(malla)] != 0:
					velos.append(arena._velo_de(malla))
		for velo in velos:
			velo.visible = si

## Cuánto se ve la pieza de la que está agarrada la araña cuando se mete en el medio (0 = nada, 1 = entera).
const VELO := 0.38

var _piezas: Array[Pieza] = []
var _velados := {}  # cada material y su versión translúcida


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
func _sumar_pieza(nodo: Node3D, lado: String, del_piso: bool, tapa_al_jefe: bool) -> void:
	if nodo.has_meta("fija"):
		return
	var p := Pieza.new()
	p.nodo = nodo
	p.lado = lado
	p.del_piso = del_piso
	p.tapa_al_jefe = tapa_al_jefe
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
		if not del_piso or tamano.x < INTERIOR.size.x * 0.5:
			_piezas.append(p)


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
		(modelo.get_node("Pared" + lado) as Node3D).visible = not ocultas[lado]
	var tapa := modelo.get_node_or_null("Tapa") as Node3D
	if tapa:  # mirando desde arriba del terrario, el tejido no molesta
		tapa.visible = p.y < INTERIOR.end.y
	var arana := get_tree().get_first_node_in_group("aranas") as Node3D
	var agarre := _agarre(arana)
	for pieza in _piezas:
		pieza.esconder(_molesta(pieza, camara, arana, ocultas.get(pieza.lado, false)))
		# aquella de la que está agarrada no se borra: queda translúcida, así no parece flotar
		pieza.velar(pieza.escondida and agarre != null and (pieza.nodo == agarre or pieza.nodo.is_ancestor_of(agarre)), self)
		if pieza.velada:
			for m: Material in _velados.values():
				_centrar_velo(m, arana.global_position + Vector3.UP)
	_despejar_postes(camara, arana)


## El choque del que está agarrada la araña, si está trepada a algo.
func _agarre(arana: Node3D) -> Node:
	if not arana or not arana.get("pegada"):
		return null
	var punto: Vector3 = arana.get("_punto_pared")
	var normal: Vector3 = arana.get("_normal_pared")
	var q := PhysicsRayQueryParameters3D.create(punto + normal * 0.5, punto - normal * 0.5, 1 | 8 | 16)
	return get_world_3d().direct_space_state.intersect_ray(q).get("collider")


## Una copia translúcida de esa malla. La sombra la sigue haciendo la original.
func _velo_de(malla: MeshInstance3D) -> MeshInstance3D:
	var velo := MeshInstance3D.new()
	velo.name = "Velo"
	velo.mesh = malla.mesh
	velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in malla.mesh.get_surface_count():
		velo.set_surface_override_material(i, _velar_material(malla.get_active_material(i)))
	malla.add_child(velo)
	return velo


func _velar_material(original: Material) -> Material:
	if not _velados.has(original):
		_velados[original] = _hacer_velado(original)
	return _velados[original]


func _centrar_velo(m: Material, cuerpo: Vector3) -> void:
	if m is ShaderMaterial:
		m.set_shader_parameter("arana", cuerpo)
	if m.next_pass:
		_centrar_velo(m.next_pass, cuerpo)


func _hacer_velado(original: Material) -> Material:
	var m: Material = original.duplicate() if original else StandardMaterial3D.new()
	if m is BaseMaterial3D:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = VELO
	elif m is ShaderMaterial:
		m.shader = EstiloMundo.translucido(m.shader)
		m.set_shader_parameter("velo", VELO)
	if m.next_pass:  # la tinta va después: queda solo el contorno, no se ve por adentro
		m.next_pass = _hacer_velado(m.next_pass)
		m.next_pass.render_priority = m.render_priority + 1
	return m


func _molesta(pieza: Pieza, camara: Vector3, arana: Node3D, sin_pared: bool) -> bool:
	if not arana:
		return sin_pared
	var pies := pieza.nodo.to_local(arana.global_position)
	var arriba := pies.y > pieza.techo.end.y - TOLERANCIA
	if arriba and pieza.techo.grow(Arana.RADIO).has_point(Vector3(pies.x, pieza.techo.end.y, pies.z)):
		return false  # nunca queda parada en el aire
	if sin_pared and not arriba:
		return true
	var desde := pieza.nodo.to_local(camara)
	var cuerpo := pieza.nodo.to_local(arana.global_position + Vector3.UP)
	var tapa: bool
	if pieza.caja.has_point(cuerpo) and pieza.choca:  # al lado de una forma que no es una caja: mide de verdad
		tapa = _choca_en_el_medio(pieza, camara, arana.global_position + Vector3.UP)
	else:
		# trepada a la pieza se tiene que ver: ahí cuenta solo si de verdad la tapa
		var trepada: bool = arana.get("pegada") and pieza.caja.grow(Arana.RADIO + 0.3).has_point(cuerpo)
		tapa = pieza.caja.intersects_segment(desde, cuerpo) != null if trepada else _tapa_a(pieza, desde, cuerpo)
	if tapa:
		return true
	return pieza.tapa_al_jefe and is_instance_valid(fijado) \
		and pieza.caja.intersects_segment(desde, pieza.nodo.to_local(fijado.global_position + Vector3.UP)) != null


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
