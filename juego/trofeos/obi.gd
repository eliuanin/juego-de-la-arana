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
const NUDO := Vector3(0, 1.40, -1.22)
## Las vueltas en el abdomen (cadena_lomo.gd dice cuánto mide): cuántas, desde dónde hasta dónde, y cuánto se despega del pelo.
const VUELTAS := 2.5
const DESDE := -1.56
const HASTA := -1.00
const DESPEGA := 0.07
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
## La punta suelta: cuánto mide entera y cuando ya se acaba, cuánto pesa, cuánto la frena el aire, y qué tan rápido sale en un corte.
const PUNTA := 2.5
const PUNTA_CORTA := 0.9
const PESO := 16.0
const FRENO := 2.6
const LATIGO := 34.0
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
	return Transform3D(Basis.IDENTITY, NUDO)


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
			var mide := _abdomen(z)
			p = cuerpo * Vector3(sin(giro) * mide.x, CadenaLomo.MEDIO + cos(giro) * mide.y, z)
			a = cuerpo.basis.z.normalized() * ANCHO_CUERPO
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
				final_ancho = costado.rotated(va, 0.5 * sin(_t * 5.0 + q * 0.35)) * lerpf(ANCHO_HOJA, ANCHO_PUNTA, minf(q / 6.0, 1.0))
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


## Medio ancho y medio alto de las vueltas a esa altura del abdomen.
func _abdomen(z: float) -> Vector2:
	var m := CadenaLomo.ABDOMEN
	for i in m.size() - 1:
		if z <= m[i + 1][0]:
			var s: float = inverse_lerp(m[i][0], m[i + 1][0], z)
			return Vector2(lerpf(m[i][1], m[i + 1][1], s), lerpf(m[i][2], m[i + 1][2], s)) + Vector2.ONE * DESPEGA
	return Vector2(m[-1][1], m[-1][2]) + Vector2.ONE * DESPEGA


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
			var va := (p - _punta_antes[i]).limit_length(0.5) * exp(-FRENO * dt)
			_punta_antes[i] = p
			p += va + Vector3.DOWN * PESO * dt * dt
			p += Vector3(sin(_t * 4.0 + i * 0.6), 0, cos(_t * 3.3 + i * 0.5)) * 0.25 * dt * float(i) / CUANTOS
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
				_punta[i].y = maxf(_punta[i].y, piso)


## Las dos puntas que cuelgan del moño, una para cada lado.
func _mover_cinta(k: int, delta: float, cuerpo: Transform3D) -> void:
	var achica := 1.0 - smoothstep(0.0, 0.22, pasa)
	if achica <= 0.0:
		_cintas[k] = PackedVector3Array()
		return
	var lado := 1.0 - 2.0 * k
	var nace := cuerpo * (NUDO + Vector3(0.05 * lado, 0.0, -0.06))
	var p: PackedVector3Array = _cintas[k]
	var antes: PackedVector3Array = _cintas_antes[k]
	if p.is_empty() or p[0].distance_to(nace) > 4.0:
		p = PackedVector3Array()
		for i in CINTA + 1:
			p.append(nace + cuerpo.basis * Vector3(lado * 0.7, 0.1, -0.7).normalized() * CINTA_TRAMO * i)
		antes = p.duplicate()
	var medio := cuerpo * Vector3(0, CadenaLomo.MEDIO, -1.25)
	var pasos := maxi(ceili(delta * 120.0), 1)
	var dt := delta / pasos
	for vez in pasos:
		for i in range(1, CINTA + 1):
			var va := (p[i] - antes[i]).limit_length(0.3) * exp(-4.0 * dt)
			antes[i] = p[i]
			p[i] += va + Vector3.DOWN * PESO * dt * dt
		for vuelta in 3:
			p[0] = nace
			for i in range(1, CINTA + 1):
				p[i] = p[i - 1] + (p[i] - p[i - 1]).normalized() * CINTA_TRAMO
				var d := p[i] - medio  # apoyadas en el abdomen, no adentro
				if d.length() < 0.74:
					p[i] = medio + d.normalized() * 0.74
				# cada una para su lado
				var x := cuerpo.basis.x.normalized() * lado
				p[i] += x * maxf(0.10 * minf(i, 3) - (p[i] - medio).dot(x), 0.0) * 0.5
	_cintas[k] = p
	_cintas_antes[k] = antes
	var anchos := PackedVector3Array()
	for i in p.size():
		var va := (p[mini(i + 1, CINTA)] - p[maxi(i - 1, 0)]).normalized()
		var afuera := (p[i] - medio).slide(va).normalized()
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
