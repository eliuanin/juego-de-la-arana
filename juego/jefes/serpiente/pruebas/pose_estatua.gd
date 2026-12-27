extends SceneTree
## Guarda cómo queda cada hueso de Kiyohime enroscada en su campana, para su estatua: la usa terrario/fuentes/cueva/estatuas.py.
## Hace falta porque su cuerpo no tiene animaciones: lo calcula cuerpo_serpiente.gd.
## godot --headless --path juego --script res://jefes/serpiente/pruebas/pose_estatua.gd

const SALIDA := "res://../terrario/fuentes/cueva/pose_serpiente.json"
## Dónde tiene la cabeza, hacia dónde mira y cuánto abre la boca.
const CABEZA := Vector3(-0.5, 10.6, 5.2)
const MIRA := Vector3(0.28, -0.30, 1.0)
## Hacia qué ángulo está enroscada: con este el cuello sale justo de atrás, y de frente el moño se ve entero.
const FRENTE := PI / 2.0 - 1.0
const BOCA := 0.0


func _initialize() -> void:
	var ella: ModeloKiyohime = load("res://jefes/serpiente/kiyohime.tscn").instantiate()
	root.add_child(ella)
	await process_frame
	ella.enroscada(Vector2.ZERO, FRENTE)
	ella.lleva = CABEZA
	ella.lleva_mira = MIRA
	ella.quietud = 1.0
	ella.boca = BOCA
	for i in 600:  # hasta que el cuello y las cintas se quedan quietos
		ella.posar(1.0 / 60.0)
	var huesos: Skeleton3D = ella.find_children("*", "Skeleton3D", true, false)[0]
	var pose := {}
	for i in huesos.get_bone_count():
		var x := huesos.get_bone_global_pose(i) * huesos.get_bone_global_rest(i).affine_inverse()
		pose[huesos.get_bone_name(i)] = [x.basis.x, x.basis.y, x.basis.z, x.origin].map(func(v: Vector3) -> Array: return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)])
	FileAccess.open(SALIDA, FileAccess.WRITE).store_string(JSON.stringify(pose))
	print("cabeza en ", ella.cuerpo.cabeza.origin, "  base ", ella.cuerpo.vertebras[CuerpoSerpiente.AIRE].origin, "  mono ", ella.cuerpo.vertebras[2].basis.z, ella.cuerpo.vertebras[2].basis.x, "  huesos ", pose.size())
	quit()
