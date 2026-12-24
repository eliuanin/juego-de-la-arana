extends Colgado
## La lengua del sapo, doblada sobre el travesaño de su torii, atrás del tambor. Es la misma que lanza
## (jefes/sapo/lengua.glb), con el mismo dibujo; terrario/fuentes/trofeos/percha.py la deja doblada.

const MODELO := preload("res://trofeos/lengua_colgada.glb")

static var _carne: Shader


func _jefe() -> String:
	return "sapo"


func _modelo() -> Node3D:
	if not _carne:
		# el dibujo distingue la cara de arriba por la normal; doblada, ese dato viene en el segundo UV
		_carne = Shader.new()
		_carne.code = LenguaSapo.CARNE.code.replace("arriba = NORMAL.y;", "arriba = UV2.x;")
		assert("UV2.x" in _carne.code, "Cambió lengua.gdshader: revisar cómo sabe cuál es la cara de arriba")
	var modelo: Node3D = MODELO.instantiate()
	var m := ShaderMaterial.new()
	m.shader = _carne
	var borde := ShaderMaterial.new()
	borde.shader = LenguaSapo.BORDE
	borde.set_shader_parameter("distancia_ref", 10.0)
	m.next_pass = borde
	(modelo.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override = m
	return modelo
