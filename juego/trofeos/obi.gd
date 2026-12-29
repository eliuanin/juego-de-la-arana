class_name ObiArana
extends BoneAttachment3D
## El obi de Kiyohime, enrollado en el abdomen de la araña, con el moño arriba y dos puntas sueltas. Al desatarlo (golpe DESATA
## de arana/katana.gd) se va del cuerpo dándole una vuelta alrededor y se enrosca en la katana; lo que sobra cuelga de la punta
## y en cada corte sale como un látigo. A medida que se le acaba el tiempo la punta se acorta, y al final vuelve al cuerpo.
## Es solo dibujo: el alcance es OBI_ALCANCE en katana.gd, y las marcas, combate/marcas_obi.gd.
## El moño sale de terrario/fuentes/trofeos/serpiente.py, que también pinta la tela.

const MODELO := preload("res://trofeos/obi.glb")
const PINTURA := preload("res://trofeos/obi_tela.png")
## Dónde va el moño, con los ejes de la araña. Está también en serpiente.py.
const NUDO := Vector3(0, 1.30, -0.66)
## Cuánto se echa para atrás el moño, para quedar recostado en el lomo.
const RECUESTA := 0.75
## Las vueltas en la cintura, por encima de la faja roja: cuántas, desde dónde hasta dónde, y cuánto monta cada una sobre la otra.
const VUELTAS := 2.0
const DESDE := -1.06
const HASTA := -0.66
const MONTA := 0.03
## Cuánto mide ahí de costado y de alto, según z. Va ajustado: algún pelo tiene que asomar.
const CINTURA := [[-1.25, 0.61, 0.58], [-1.10, 0.60, 0.57], [-0.95, 0.56, 0.54], [-0.80, 0.51, 0.48], [-0.64, 0.475, 0.42], [-0.50, 0.40, 0.36]]
## El abdomen como un huevo, para que las puntas del moño se apoyen: el medio y los radios.
const LOMO := Vector3(0, 0.77, -1.12)
const LOMO_RADIOS := Vector3(0.62, 0.58, 0.74)
const TINTA := Color(0.106, 0.071, 0.094)
const BORDE := 0.022
## La tela: cuántos tramos, la mitad de su ancho en el cuerpo, en el aire, en la hoja y en la punta suelta, y el largo de un dibujo.
const TRAMOS := 84
const TRAMOS_PUESTO := 44   # quieta en el cuerpo le alcanza con menos
const ANCHO_CUERPO := 0.125
const ANCHO_AIRE := 0.25
const ANCHO_HOJA := 0.075
const ANCHO_PUNTA := 0.17
const DIBUJO := 0.50
## Qué parte de los tramos queda enroscada en la hoja, con cuántas vueltas, y entre qué lugares.
const EN_LA_HOJA := 0.52
const VUELTAS_HOJA := 7.0
const HOJA := Vector2(0.16, 2.02)
const GRUESO_HOJA := 0.075
## La punta suelta: cuánto mide entera y cuando ya se acaba, y qué tan rápido sale en un corte.
const PUNTA := 1.9
const PUNTA_CORTA := 0.8
const LATIGO := 34.0
## La tela suelta, la de la katana y la del moño: cuánto pesa, cuánto la tira para atrás el aire al andar, cuánto se frena sola (si no,
## queda hamacándose), lo más que se mueve por paso, y cuánto la hamaca la brisa.
const PESO := 46.0
const AIRE := 1.6
const FRENO := 10.0
const TOPE := 0.10
const BRISA := 3.0
## No se pliega del todo: lo más cerca que quedan dos puntos salteados, en tramos.
const DURA := 1.75
## La vuelta que le da por el aire: de qué radio, a qué altura, y cuántas veces gira.
const RUEDA := 2.05
const RUEDA_ALTO := Vector2(0.45, 1.9)
const RUEDA_GIRA := 1.6
## Cuánto tarda en volver, y cuánto se atrasa el final de la tela con respecto al principio.
const VUELVE := 0.6
const ATRASO := 0.40
## Las dos puntas del moño: de cuántos tramos, de qué largo, y la mitad del ancho.
const CINTA := 8
const CINTA_TRAMO := 0.13
const CINTA_ANCHO := 0.10
## Descansan sobre el lomo, abiertas hacia atrás: cuánto se separan al final, y cuánto tiran a volver ahí (por segundo). Sin esto
## resbalan y quedan abajo de la panza.
const CINTA_ABRE := 0.34
const CINTA_VUELVE := 5.0

var arana: Arana
## De 0, en el cuerpo, a 1, en la katana.
var pasa := 0.0
var _mono: Node3D
var _t := 0.0
var _malla := ArrayMesh.new()
var _punta := PackedVector3Array()      # la parte suelta, de la hoja al final
var _punta_antes := PackedVector3Array()
var _cintas := [PackedVector3Array(), PackedVector3Array()]
var _cintas_antes := [PackedVector3Array(), PackedVector3Array()]
var _latiga := 0.0
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _tinta := PackedVector3Array()


static func lugar() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -RECUESTA), NUDO)


static func pintura() -> ShaderMaterial:
	return EstiloComic.pintura(PINTURA, Color(0.84, 0.84, 0.86))  # un jade más hondo que el de la pintura


## El moño solo o, para el mueble, con el resto del obi doblado sobre la vara. El origen es el nudo.
static func suelto(entero := true) -> Node3D:
	var modelo: Node3D = MODELO.instantiate()
	for malla: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		malla.set_surface_override_material(0, pintura())
		EstiloComic.agregar_tinta(malla, 0, 1.8, 9.0)
		malla.visible = entero or malla.name == "mono"
	return modelo


## Se lo enrolla a la araña de este esqueleto.
static func poner(esqueleto: Skeleton3D) -> ObiArana:
	var o := ObiArana.new()
	o.name = "Obi"
	o.bone_name = "abdomen"
	esqueleto.add_child(o)
	o._mono = suelto(false)
	o._mono.transform = esqueleto.get_bone_global_rest(esqueleto.find_bone("abdomen")).affine_inverse() * lugar()
	o.add_child(o._mono)
	return o


func _ready() -> void:
	var tela := MeshInstance3D.new()
	tela.mesh = _malla
	tela.top_level = true
	tela.custom_aabb = AABB(Vector3(-80, -50, -80), Vector3(160, 100, 160))
	add_child(tela)
	tela.global_transform = Transform3D.IDENTITY
	mono_rojo(get_parent(), false)


func _exit_tree() -> void:
	if is_instance_valid(arana) and not arana.obi and not arana.abanico:  # al revivir se la saca y se la pone en el mismo cuadro
		mono_rojo(get_parent(), true)


func _process(delta: float) -> void:
	if not is_instance_valid(arana) or not arana.katana or delta <= 0.0:
		return
	_t += delta
	_pasar(delta)
	var cuerpo := arana.lugar_obi() * lugar().affine_inverse()
	_mono.scale = Vector3.ONE * maxf(1.0 - smoothstep(0.0, 0.22, pasa), 0.001)
	_mono.visible = pasa < 0.22
	if pasa > 0.0:
		_mover_punta(delta)
	elif _punta:
		_punta.clear()
	_v.clear()
	_n.clear()
	_uv.clear()
	_tinta.clear()
	_armar_tela(cuerpo)
	for k in 2:
		_mover_cinta(k, delta, cuerpo)
	_cerrar()


## En qué anda, según la katana.
func _pasar(delta: float) -> void:
	var k := arana.katana
	var viva := arana.vida.actual > 0.0
	if viva and k.golpe == KatanaArana.DESATA and not k.obi_activo():
		var g: Dictionary = KatanaArana.GOLPES[KatanaArana.DESATA]
		pasa = maxf(pasa, clampf((k.momento() - g.prep * 0.5) / (g.corte + g.prep * 0.5), 0.0, 1.0))
	elif viva and k.obi_activo():
		pasa = move_toward(pasa, 1.0, delta * 6.0)
	else:
		pasa = move_toward(pasa, 0.0, delta / VUELVE)


# ---- por dónde pasa la tela

## Un lugar de la hoja, en metros desde la mano.
func _en_la_hoja(lejos: float) -> Vector3:
	return arana.patas.katana_en_mundo * (KatanaArana.MANO + KatanaArana.HOJA.normalized() * lejos)


func _armar_tela(cuerpo: Transform3D) -> void:
	var puntos := PackedVector3Array()
	var anchos := PackedVector3Array()
	var eje := (_en_la_hoja(HOJA.y) - _en_la_hoja(HOJA.x)).normalized()
	var x := eje.cross(Vector3.UP if absf(eje.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := eje.cross(x)
	var centro := arana.global_position
	var tramos := TRAMOS if pasa > 0.0 else TRAMOS_PUESTO
	for i in tramos + 1:
		var s := float(i) / tramos          # 0 es la punta que sale primero
		var u := clampf(pasa * (1.0 + ATRASO) - s * ATRASO, 0.0, 1.0)
		var p := Vector3.ZERO
		var a := Vector3.ZERO
		if u < 1.0:
			var giro := s * VUELTAS * TAU
			var z := lerpf(DESDE, HASTA, s)
			var adelante := _en_la_cintura(giro, z + ANCHO_CUERPO, s)  # el ancho sigue la forma del cuerpo
			var atras := _en_la_cintura(giro, z - ANCHO_CUERPO, s)
			p = cuerpo * ((adelante + atras) * 0.5)
			a = cuerpo.basis * (adelante - atras) * 0.5
		if u > 0.0:
			var final := Vector3.ZERO
			var final_ancho := Vector3.ZERO
			if s > 1.0 - EN_LA_HOJA:
				var q := (1.0 - s) / EN_LA_HOJA  # de la mano a la punta de la hoja
				var giro := q * VUELTAS_HOJA * TAU
				final = _en_la_hoja(lerpf(HOJA.x, HOJA.y, q)) + (x * cos(giro) + y * sin(giro)) * GRUESO_HOJA
				final_ancho = eje * ANCHO_HOJA
			else:
				var q := (1.0 - s / (1.0 - EN_LA_HOJA)) * (_punta.size() - 1)
				var j := mini(int(q), _punta.size() - 2)
				final = _punta[j].lerp(_punta[j + 1], q - j)
				var va := (_punta[j + 1] - _punta[j]).normalized()
				var costado := (x + y * 0.5).slide(va).normalized()
				final_ancho = costado.rotated(va, 0.18 * sin(_t * 2.4 + q * 0.3)) * lerpf(ANCHO_HOJA, ANCHO_PUNTA, minf(q / 6.0, 1.0))
			if u >= 1.0:
				p = final
				a = final_ancho
			else:
				var giro := s * TAU * 1.15 - pasa * RUEDA_GIRA * TAU
				var hacia := Vector3(sin(giro), 0, cos(giro))
				var rueda := centro + hacia * RUEDA * (0.85 + 0.15 * sin(giro * 2.0)) + Vector3.UP * (lerpf(RUEDA_ALTO.x, RUEDA_ALTO.y, pasa) + 0.22 * sin(giro * 3.0))
				var ancho := Vector3(0, ANCHO_AIRE, 0) + hacia * 0.05
				if u < 0.5:
					var q := smoothstep(0.0, 1.0, u * 2.0)
					p = p.lerp(rueda, q)
					a = a.lerp(ancho, q)
				else:
					var q := smoothstep(0.0, 1.0, u * 2.0 - 1.0)
					p = rueda.lerp(final, q)
					a = ancho.lerp(final_ancho, q)
		puntos.append(p)
		anchos.append(a)
	_tira(puntos, anchos)


## Un punto de la cintura, con los ejes de la araña: a ese giro (0 es arriba) y a esa altura del cuerpo.
func _en_la_cintura(giro: float, z: float, s: float) -> Vector3:
	var mide := Vector2(CINTURA[-1][1], CINTURA[-1][2])
	for i in CINTURA.size() - 1:
		if z <= CINTURA[i + 1][0]:
			var q: float = clampf(inverse_lerp(CINTURA[i][0], CINTURA[i + 1][0], z), 0.0, 1.0)
			mide = Vector2(lerpf(CINTURA[i][1], CINTURA[i + 1][1], q), lerpf(CINTURA[i][2], CINTURA[i + 1][2], q))
			break
	mide += Vector2.ONE * MONTA * s
	return Vector3(sin(giro) * mide.x, LOMO.y + cos(giro) * mide.y, z)


## Un paso de un punto suelto. Se frena contra ella y no contra el aire quieto: andando, la tela la acompaña.
func _caer(p: Vector3, antes: Vector3, dt: float) -> Vector3:
	var lleva := arana.get_real_velocity() * dt
	var va := lleva + (p - antes - lleva).limit_length(TOPE) * exp(-FRENO * dt)
	return p + va * exp(-AIRE * dt) + Vector3.DOWN * PESO * dt * dt


## Lo que cuelga de la punta de la hoja. En un corte sale derecho para adelante, y la punta llega tarde.
func _mover_punta(delta: float) -> void:
	var nace := _en_la_hoja(HOJA.y)
	var eje := (nace - _en_la_hoja(HOJA.x)).normalized()
	const CUANTOS := 18
	if _punta.is_empty() or _punta[0].distance_to(nace) > 6.0:
		_punta.clear()
		for i in CUANTOS + 1:
			_punta.append(nace + eje * i * 0.05)
		_punta_antes = _punta.duplicate()
	var k := arana.katana
	var largo := lerpf(PUNTA_CORTA, PUNTA, sqrt(clampf(k.obi_queda / KatanaArana.OBI_DURA, 0.0, 1.0))) if k.obi_activo() else PUNTA
	var tramo := largo / CUANTOS
	var corta := k.obi_activo() and k.en_corte()
	_latiga = move_toward(_latiga, 1.0 if corta else 0.0, delta * (18.0 if corta else 5.0))
	var piso := arana.global_position.y + 0.05 if not arana.pegada else -INF
	var pasos := maxi(ceili(delta * 120.0), 1)
	var dt := delta / pasos
	for vez in pasos:
		_punta[0] = nace
		for i in range(1, CUANTOS + 1):
			var p := _punta[i]
			var va := _caer(p, _punta_antes[i], dt)
			_punta_antes[i] = p
			p = va + Vector3(sin(_t * 1.9 + i * 0.25), 0, cos(_t * 1.5 + i * 0.2)) * BRISA * dt * dt * float(i) / CUANTOS
			var derecha := nace + eje * tramo * i
			_punta[i] = p.lerp(derecha, _latiga * (1.0 - exp(-LATIGO * dt * lerpf(2.0, 0.7, float(i) / CUANTOS))))
		for vuelta in 4:
			for i in range(1, CUANTOS + 1):
				var d := _punta[i] - _punta[i - 1]
				var sobra := d * (1.0 - tramo / maxf(d.length(), 0.001))
				if i == 1 or vuelta == 3:
					_punta[i] -= sobra
				else:
					_punta[i] -= sobra * 0.5
					_punta[i - 1] += sobra * 0.5
					d = _punta[i] - _punta[i - 2]
					if d.length() < tramo * DURA:
						_punta[i] += d.normalized() * (tramo * DURA - d.length()) * 0.5
				_punta[i].y = maxf(_punta[i].y, piso)


## Dónde descansa ese punto de una punta del moño, en los ejes del huevo del lomo: sale del nudo y cae para atrás y al costado.
func _descansa(i: int, lado: float) -> Vector3:
	var s := float(i) / CINTA
	var p := Vector3(lado * lerpf(0.05, CINTA_ABRE, s), 0.0, NUDO.z - s * CINTA * CINTA_TRAMO * 0.85)
	var x := p.x / LOMO_RADIOS.x
	var z := (p.z - LOMO.z) / LOMO_RADIOS.z
	return Vector3(x, sqrt(maxf(1.0 - x * x - z * z, 0.0)), z).normalized() * 1.02


## Las dos puntas que cuelgan del moño, una para cada lado.
func _mover_cinta(k: int, delta: float, cuerpo: Transform3D) -> void:
	var achica := 1.0 - smoothstep(0.0, 0.22, pasa)
	if achica <= 0.0:
		_cintas[k] = PackedVector3Array()
		return
	var lado := 1.0 - 2.0 * k
	var nace := cuerpo * (NUDO + Vector3(0.05 * lado, 0.0, -0.05))
	var p: PackedVector3Array = _cintas[k]
	var antes: PackedVector3Array = _cintas_antes[k]
	if p.is_empty() or p[0].distance_to(nace) > 4.0:
		p = PackedVector3Array()
		for i in CINTA + 1:
			p.append(nace + cuerpo.basis * Vector3(lado * 0.4, 0.0, -0.9).normalized() * CINTA_TRAMO * i)
		antes = p.duplicate()
	var huevo := cuerpo * Transform3D(Basis.from_scale(LOMO_RADIOS), LOMO)
	var al_huevo := huevo.affine_inverse()
	var pasos := maxi(ceili(delta * 120.0), 1)
	var dt := delta / pasos
	for vez in pasos:
		for i in range(1, CINTA + 1):
			var va := _caer(p[i], antes[i], dt)
			antes[i] = p[i]
			p[i] = va.lerp(huevo * _descansa(i, lado), 1.0 - exp(-CINTA_VUELVE * dt))
		for vuelta in 3:
			p[0] = nace
			for i in range(1, CINTA + 1):
				p[i] = p[i - 1] + (p[i] - p[i - 1]).normalized() * CINTA_TRAMO
				var d := al_huevo * p[i]  # apoyadas en el lomo, no adentro
				if d.length() < 1.0:
					p[i] = huevo * d.normalized()
	_cintas[k] = p
	_cintas_antes[k] = antes
	var anchos := PackedVector3Array()
	for i in p.size():
		var va := (p[mini(i + 1, CINTA)] - p[maxi(i - 1, 0)]).normalized()
		var afuera := (p[i] - huevo.origin).slide(va).normalized()
		anchos.append(va.cross(afuera) * CINTA_ANCHO * achica * lerpf(0.5, 1.0, minf(i / 3.0, 1.0)))
	_tira(p, anchos)


# ---- dibujar

## Una tira por esos puntos, con ese medio ancho en cada uno. Va de los dos lados, y con el borde de tinta.
func _tira(p: PackedVector3Array, a: PackedVector3Array) -> void:
	var largo := 0.0
	for i in p.size() - 1:
		var d := p[i + 1] - p[i]
		var sigue := largo + d.length()
		var n0 := d.cross(a[i]).normalized()
		var n1 := d.cross(a[i + 1]).normalized()
		var u0 := largo / DIBUJO
		var u1 := sigue / DIBUJO
		for cara: float in [1.0, -1.0]:
			var c := [p[i] + a[i] * cara, p[i + 1] + a[i + 1] * cara, p[i] - a[i] * cara, p[i + 1] - a[i + 1] * cara]
			var uv := [Vector2(u0, 0.5 - 0.5 * cara), Vector2(u1, 0.5 - 0.5 * cara), Vector2(u0, 0.5 + 0.5 * cara), Vector2(u1, 0.5 + 0.5 * cara)]
			for q: int in [0, 1, 2, 1, 3, 2]:
				_v.append(c[q] + n0 * cara * 0.004)
				_n.append((n0 if q % 2 == 0 else n1) * cara)
				_uv.append(uv[q])
			var b0: Vector3 = a[i] * cara + a[i].normalized() * cara * BORDE
			var b1: Vector3 = a[i + 1] * cara + a[i + 1].normalized() * cara * BORDE
			_tinta.append_array([p[i] + b0, p[i + 1] + b1, p[i] + a[i] * cara, p[i + 1] + b1, p[i + 1] + a[i + 1] * cara, p[i] + a[i] * cara])
		largo = sigue
	for punta: int in [0, p.size() - 1]:  # la tinta de las dos puntas
		var otro := 1 if punta == 0 else punta - 1
		var sale := (p[punta] - p[otro]).normalized() * BORDE
		_tinta.append_array([p[punta] + a[punta], p[punta] - a[punta], p[punta] + a[punta] + sale, p[punta] - a[punta], p[punta] - a[punta] + sale, p[punta] + a[punta] + sale])


func _cerrar() -> void:
	_malla.clear_surfaces()
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = _v
	datos[Mesh.ARRAY_NORMAL] = _n
	datos[Mesh.ARRAY_TEX_UV] = _uv
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	datos = []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = _tinta
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	_malla.surface_set_material(0, _tela_material())
	_malla.surface_set_material(1, _tinta_material())


static var _materiales: Array[Material] = []


static func _tela_material() -> Material:
	if _materiales.is_empty():
		_materiales.append(pintura())
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = TINTA
		_materiales.append(m)
	return _materiales[0]


static func _tinta_material() -> Material:
	_tela_material()
	return _materiales[1]


# ---- el moño rojo de la araña

## La tela roja entera, y sin el moño: el del obi va en su lugar. La faja roja queda, abajo.
static var _roja: Mesh
static var _roja_sin_mono: ArrayMesh
## Lo que se saca: lo que va atado al abdomen, de esta altura para arriba y hasta este x (más allá es la atadura de la vaina).
const ROJO_ALTO := 1.14
const ROJO_LADO := 0.29


## Lo usa también el cinto de Kuroyama (trofeos/abanico.gd), que lleva su propio moño.
static func mono_rojo(esqueleto: Node, si: bool) -> void:
	var tela: MeshInstance3D = esqueleto.get_node("tela")
	if not _roja:
		_roja = tela.mesh
		_roja_sin_mono = _sin_mono(tela)
	for malla: String in ["tela", "tela_tinta"]:
		(esqueleto.get_node(malla) as MeshInstance3D).mesh = _roja if si else _roja_sin_mono


static func _sin_mono(tela: MeshInstance3D) -> ArrayMesh:
	var datos := tela.mesh.surface_get_arrays(0)
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var huesos: PackedInt32Array = datos[Mesh.ARRAY_BONES]
	var por_punto := huesos.size() / puntos.size()
	var quedan := PackedInt32Array()
	var indices: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
	for t in range(0, indices.size(), 3):
		var saca := true
		for k in 3:
			var i := indices[t + k]
			var p := puntos[i]
			saca = saca and tela.skin.get_bind_name(huesos[i * por_punto]) == &"abdomen" and p.y > ROJO_ALTO and p.x < ROJO_LADO
		if not saca:
			quedan.append_array([indices[t], indices[t + 1], indices[t + 2]])
	datos[Mesh.ARRAY_INDEX] = quedan
	var nueva := ArrayMesh.new()
	nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	nueva.surface_set_material(0, tela.mesh.surface_get_material(0))
	return nueva
