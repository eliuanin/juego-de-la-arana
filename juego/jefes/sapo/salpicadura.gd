class_name Salpicadura
extends Node3D
## Agua que revienta y desaparece sola. Es solo dibujo: no le pega a nadie.
## - corona: la explosión de cuando el sapo golpea el tambor o cae del salto, con el charco que se abre en el piso.
## - ola: una onda que llegó, se chocó o le pegó a la araña, y se deshace.

const CORONA_DURA := 0.50
const OLA_DURA := 0.24
const CHARCO_ABRE := 1.9

var _dura := CORONA_DURA
var _t := 0.0
var _corona: MeshInstance3D
var _charco: MeshInstance3D
var _ola: MeshInstance3D
var _alto := 1.0


## "tamano" es el radio de donde sale el agua (llega como al triple) y "alto", cuánto sube.
static func corona(padre: Node, lugar: Vector3, tamano: float, alto: float, ambar := false) -> void:
	var s := Salpicadura.new()
	padre.add_child(s)
	s.global_position = lugar
	s._corona = AguaTambor.pieza("corona", ambar)
	s._corona.rotation.y = randf() * TAU
	s._corona.scale = Vector3.ONE * tamano
	s._alto = alto
	s._charco = AguaTambor.pieza("charco", ambar)
	s._charco.position.y = 0.10
	s._charco.scale = Vector3(tamano, 1.0, tamano)
	s.add_child(s._corona)
	s.add_child(s._charco)
	s._soltar_gotas(tamano, ambar)
	s._dibujar()


static func ola(padre: Node, donde: Transform3D, ambar := false) -> void:
	var s := Salpicadura.new()
	padre.add_child(s)
	s._dura = OLA_DURA
	s.global_transform = donde.orthonormalized()
	s._ola = AguaTambor.pieza("ola", ambar)
	s._ola.scale = donde.basis.get_scale()
	s._alto = s._ola.scale.y
	s.add_child(s._ola)
	s._soltar_gotas(0.5 * s._ola.scale.x, ambar)
	s._dibujar()


func _soltar_gotas(tamano: float, ambar: bool) -> void:
	var g := AguaTambor.gotas(ambar)
	g.position = Vector3(0, 0.6, 0)
	g.one_shot = true
	g.explosiveness = 0.95
	g.amount = 26
	g.lifetime = 0.6
	g.emission_box_extents = Vector3(tamano * 0.5, 0.2, tamano * 0.5)
	g.direction = Vector3.UP
	g.spread = 55.0
	g.initial_velocity_min = 4.0 + tamano
	g.initial_velocity_max = 8.0 + tamano * 1.6
	g.scale_amount_min = 0.06 + 0.02 * tamano
	g.scale_amount_max = 0.14 + 0.03 * tamano
	add_child(g)
	g.emitting = true


func _process(delta: float) -> void:
	_t += delta
	if _t > _dura + 0.4:  # espera a las últimas gotas
		queue_free()
		return
	_dibujar()


func _dibujar() -> void:
	var s := clampf(_t / _dura, 0.0, 1.0)
	if _ola:
		_ola.visible = s < 1.0
		AguaTambor.forma(_ola, 0.0, smoothstep(0.0, 0.6, s))
		_ola.scale.y = _alto * maxf(1.0 - smoothstep(0.35, 1.0, s), 0.02)
		return
	_corona.visible = s < 1.0
	_corona.scale.y = _alto * maxf(1.0 - smoothstep(0.72, 1.0, s), 0.02)
	AguaTambor.forma(_corona, 1.0 - smoothstep(0.0, 0.28, s), smoothstep(0.35, 1.0, s))
	var abre := _corona.scale.x * lerpf(1.0, CHARCO_ABRE, 1.0 - pow(1.0 - s, 3.0))
	_charco.visible = s < 1.0
	_charco.scale = Vector3(abre, 1.0, abre)
	AguaTambor.aclarar(_charco, 0.9 * (1.0 - s * s))
